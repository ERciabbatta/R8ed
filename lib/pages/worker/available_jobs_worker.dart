import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:r8ed/pages/worker/job_detail_worker.dart';
import 'package:r8ed/services/job_service.dart';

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

  final List<Map<String, dynamic>> _jobs = [];
  List<Map<String, dynamic>> _cards = [];
  Position? _workerPosition;
  QueryDocumentSnapshot<Map<String, dynamic>>? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> reload() async {
    if (_loading) return;
    setState(() {
      _jobs.clear();
      _cards = [];
      _workerPosition = null;
      _cursor = null;
      _hasMore = true;
      _error = null;
    });
    await _loadMore();
  }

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

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() {
        _hasMore = false;
        _error = 'Utente non autenticato.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _workerPosition ??= await _getCurrentPosition();
      if (!mounted) return;
      if (_cards.isEmpty) _cards = await JobService.fetchActiveServiceCards(uid);
      if (!mounted) return;

      if (_cards.isEmpty) {
        setState(() {
          _hasMore = false;
          _loading = false;
        });
        return;
      }

      final page = await JobService.fetchCompatibleJobCandidates(
        startAfter: _cursor,
      );
      _cursor = page.lastDocument;
      _hasMore = page.hasMore;

      final results = <Map<String, dynamic>>[];
      for (final document in page.documents) {
        final job = document.data();
        if (!JobService.jobHasAvailableSlots(job)) continue;

        final position = _coordinates(job);
        if (position == null) continue;
        final distance = _distanceKm(_workerPosition!, position);
        if (distance > _maxDistanceKm) continue;

        final match = JobService.compatibilityMatchFromCards(job, _cards);
        if (match == null) continue;
        results.add({
          ...job,
          'id': document.id,
          'match': match,
          'distance_km': distance,
        });
      }

      setState(() {
        _jobs.addAll(results);
        _jobs.sort((a, b) {
          final matchOrder = ((b['match'] as num?) ?? 0)
              .compareTo((a['match'] as num?) ?? 0);
          return matchOrder != 0
              ? matchOrder
              : _millis(b).compareTo(_millis(a));
        });
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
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
    final shown = widget.limit == null
        ? _jobs
        : _jobs.take(widget.limit!).toList();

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
          _header(_jobs.length),
          if (_loading && shown.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && shown.isEmpty)
            _message(_error!)
          else if (shown.isEmpty)
            _message(
              _hasMore
                  ? 'Nessun risultato in questa pagina. Puoi cercare altri lavori.'
                  : 'Nessun lavoro compatibile entro 120 km dalla tua posizione.',
            )
          else
            ...shown.map(_row),
          if (_loading && shown.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: CircularProgressIndicator(),
            ),
          if (!_loading && _error == null && _hasMore)
            TextButton.icon(
              onPressed: _loadMore,
              icon: const Icon(Icons.expand_more_rounded),
              label: const Text('Carica altri lavori'),
              style: TextButton.styleFrom(foregroundColor: _navy),
            ),
          if (!_loading && _error != null)
            TextButton.icon(
              onPressed: _loadMore,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Riprova'),
              style: TextButton.styleFrom(foregroundColor: _navy),
            ),
        ],
      ),
    );
  }
}
