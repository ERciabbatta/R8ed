import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:r8ed/pages/worker/job_detail_worker.dart';
import 'package:r8ed/widgets/job_status.dart';

const _navy = Color(0xFF0B1A3A);
const _goldSoft = Color(0xFFFBEFD0);
const _grey = Color(0xFF7A8499);
const _border = Color(0xFF9AA0B5);

const _months = [
  'GEN', 'FEB', 'MAR', 'APR', 'MAG', 'GIU',
  'LUG', 'AGO', 'SET', 'OTT', 'NOV', 'DIC',
];

class AvailableJobsCard extends StatefulWidget {
  final int? limit;
  final VoidCallback? onSeeAll;

  const AvailableJobsCard({super.key, this.limit, this.onSeeAll});

  @override
  State<AvailableJobsCard> createState() => AvailableJobsCardState();
}

class AvailableJobsCardState extends State<AvailableJobsCard> {
  static const double _maxDistanceKm = 120;

  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<void> reload() async {
    final f = _load();
    setState(() => _future = f);
    await f;
  }

  String _norm(dynamic v) =>
      v?.toString().trim().toLowerCase() ?? '';

  DateTime? _date(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  int _millis(Map<String, dynamic> j) {
    for (final k in ['created_at', 'createdAt']) {
      final v = j[k];
      if (v is Timestamp) return v.millisecondsSinceEpoch;
      if (v is DateTime) return v.millisecondsSinceEpoch;
    }
    return _date(j['date'])?.millisecondsSinceEpoch ?? 0;
  }

  // Recupera la posizione attuale del lavoratore.
  Future<Position> _getCurrentPosition() async {
    final serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw Exception(
        'Attiva la localizzazione GPS per visualizzare i lavori vicini.',
      );
    }

    LocationPermission permission =
    await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception(
        'Devi autorizzare la posizione per cercare i lavori entro 120 km.',
      );
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Permesso posizione negato. Abilitalo dalle impostazioni dell’app.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  // Converte le coordinate del lavoro in una coppia latitudine/longitudine.
  // Supporta GeoPoint, Map e campi separati.
  Map<String, double>? _coordinates(Map<String, dynamic> job) {
    dynamic latitude;
    dynamic longitude;

    for (final key in [
      'location_data',
      'location',
      'coordinates',
      'geo',
      'position',
    ]) {
      final value = job[key];

      if (value is GeoPoint) {
        latitude = value.latitude;
        longitude = value.longitude;
        break;
      }

      if (value is Map) {
        latitude = value['latitude'] ?? value['lat'];
        longitude = value['longitude'] ??
            value['lng'] ??
            value['lon'];
        break;
      }
    }

    latitude ??= job['latitude'] ?? job['lat'];
    longitude ??=
        job['longitude'] ?? job['lng'] ?? job['lon'];

    final lat = double.tryParse(latitude?.toString() ?? '');
    final lon = double.tryParse(longitude?.toString() ?? '');

    if (lat == null || lon == null) return null;

    if (lat < -90 || lat > 90 || lon < -180 || lon > 180) {
      return null;
    }

    return {
      'latitude': lat,
      'longitude': lon,
    };
  }

  double _distanceKm(
      Position workerPosition,
      Map<String, double> jobPosition,
      ) {
    return Geolocator.distanceBetween(
      workerPosition.latitude,
      workerPosition.longitude,
      jobPosition['latitude']!,
      jobPosition['longitude']!,
    ) / 1000;
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];

    // Posizione GPS attuale.
    final workerPosition = await _getCurrentPosition();

    final db = FirebaseFirestore.instance;

    final cardsSnap = await db
        .collection('service_cards')
        .where('worker_id', isEqualTo: uid)
        .get();

    final cards = cardsSnap.docs
        .map((d) => d.data())
        .where((c) => c['active'] != false)
        .toList();

    final jobsSnap = await db
        .collection('jobs')
        .limit(200)
        .get();

    final result = <Map<String, dynamic>>[];

    for (final d in jobsSnap.docs) {
      final job = d.data();

      if (!jobHasAvailableSlots(job)) continue;

      // Recupera le coordinate della sede del lavoro.
      final jobPosition = _coordinates(job);

      // Senza coordinate non possiamo calcolare la distanza.
      if (jobPosition == null) continue;

      final distance = _distanceKm(
        workerPosition,
        jobPosition,
      );

      // Esclude i lavori oltre 120 km.
      if (distance > _maxDistanceKm) continue;

      final rawRoles = job['requested_roles'];

      final roles = rawRoles is List
          ? rawRoles
          .map(_norm)
          .where((role) => role.isNotEmpty)
          .toSet()
          : <String>{};

      if (roles.isEmpty) {
        final fallbackRole = _norm(job['role'] ?? job['title']);
        if (fallbackRole.isNotEmpty) {
          roles.add(fallbackRole);
        }
      }

      int? match;

      if (roles.isNotEmpty) {
        final matching = cards
            .where((c) => roles.contains(_norm(c['name'])))
            .toList();

        if (matching.isNotEmpty) {
          final jobLevel = _norm(job['level']);

          final sameLevel = jobLevel.isEmpty ||
              matching.any(
                    (c) => _norm(c['level']) == jobLevel,
              );

          if (!sameLevel) continue;

          match = 100;
        }
      }

      if (match == null) continue;

      result.add({
        ...job,
        'id': d.id,
        'match': match,
        'distance_km': distance,
      });
    }

    result.sort((a, b) {
      final ma = (a['match'] as int?) ?? 0;
      final mb = (b['match'] as int?) ?? 0;

      if (ma != mb) return mb.compareTo(ma);

      return _millis(b).compareTo(_millis(a));
    });

    return result;
  }

  String _money(num v) => v.round().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
  );

  String _price(Map<String, dynamic> j) {
    final type = (j['pay_type'] ?? '').toString();
    final amount = j['amount'] is num ? j['amount'] as num : null;
    final budget = j['budget'] is num ? j['budget'] as num : null;

    switch (type) {
      case 'hourly':
        return amount == null ? '' : '€ ${_money(amount)}/h';
      case 'performance':
        return amount == null
            ? ''
            : '€ ${_money(amount)} a prestazione';
      default:
        final v = budget ?? amount;
        return v == null ? '' : '€ ${_money(v)}';
    }
  }

  String _title(Map<String, dynamic> job) {
    for (final k in ['title', 'role']) {
      final v = job[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return 'Job';
  }

  String _subtitle(Map<String, dynamic> job) {
    final place = [job['company'], job['city']]
        .where((e) => e != null && e.toString().isNotEmpty)
        .join(' · ');

    final distance = job['distance_km'] as double?;
    final distanceText = distance == null
        ? ''
        : '${distance.round()} km';

    final d = _date(job['date']);
    final start = job['start']?.toString() ?? '';
    final end = job['end']?.toString() ?? '';

    final details = <String>[
      if (place.isNotEmpty) place,
      if (distanceText.isNotEmpty) distanceText,
    ];

    if (details.isEmpty) {
      if (d != null) {
        details.add('${d.day} ${_months[d.month - 1]} ${d.year}');
      }
      if (start.isNotEmpty || end.isNotEmpty) {
        details.add('$start - $end');
      }
    }

    return details.join(' · ');
  }

  Widget _row(Map<String, dynamic> job) {
    final match = (job['match'] as num?)?.toInt();
    final subtitle = _subtitle(job);
    final price = _price(job);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => JobDetailWorker(
            jobId: job['id'].toString(),
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border, width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: Color(0xFFDCEBFF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.work_rounded,
                color: Color(0xFF4A86D8),
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title(job),
                    style: GoogleFonts.montserrat(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.montserrat(
                        fontSize: 13.5,
                        height: 1.35,
                        color: _navy,
                      ),
                    ),
                  ],
                  if (price.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      price,
                      style: GoogleFonts.montserrat(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (match != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _goldSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$match%',
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: _navy,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(int count) {
    return Row(
      children: [
        const Icon(
          Icons.work_outline_rounded,
          color: _navy,
          size: 30,
        ),
        const SizedBox(width: 10),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            'Job disponibili',
            style: GoogleFonts.montserrat(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
        ),
        if (widget.onSeeAll != null)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onSeeAll,
            child: Row(
              children: [
                Text(
                  'Vedi tutti',
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _navy,
                  size: 18,
                ),
              ],
            ),
          )
        else
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFE3E6EE),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$count',
              style: GoogleFonts.montserrat(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: _grey,
              ),
            ),
          ),
      ],
    );
  }

  Widget _message(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.montserrat(
            fontSize: 12,
            color: _grey,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snap) {
        final all = snap.data ?? [];
        final shown = widget.limit == null
            ? all
            : all.take(widget.limit!).toList();

        final loading =
            snap.connectionState == ConnectionState.waiting;

        String? errorMessage;

        if (snap.hasError) {
          errorMessage = snap.error.toString()
              .replaceFirst('Exception: ', '');
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _border, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x140B1A3A),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              _header(all.length),
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snap.hasError)
                _message(errorMessage ?? 'Impossibile caricare i job')
              else if (shown.isEmpty)
                  _message(
                    'Nessun job disponibile entro 120 km dalla tua posizione.',
                  )
                else
                  ...shown.map(_row),
            ],
          ),
        );
      },
    );
  }
}