import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/services/job_service.dart';
import 'package:r8ed/pages/profile_viewer.dart';
import 'package:r8ed/widgets/job_status.dart';

const _bg = Color(0xFFEFF2F9);
const _navy = Color(0xFF0B1A3A);
const _gold = Color(0xFFFFB800);
const _goldSoft = Color(0xFFF6E3A8);
const _goldText = Color(0xFF7A5C00);
const _grey = Color(0xFF6B7385);
const _muted = Color(0xFFB4BED3);
const _border = Color(0xFF9AA0B5);
const _chip = Color(0xFFE3E6EE);
const _green = Color(0xFF2E9E6B);
const _greenSoft = Color(0xFFD8F0E2);
const _red = Color(0xFFD64545);
const _redSoft = Color(0xFFFBE0E0);

const _days = ['Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom'];

const _months = [
  'gen', 'feb', 'mar', 'apr', 'mag', 'giu',
  'lug', 'ago', 'set', 'ott', 'nov', 'dic',
];

class JobDetailWorker extends StatefulWidget {
  final String jobId;

  const JobDetailWorker({super.key, required this.jobId});

  @override
  State<JobDetailWorker> createState() => _JobDetailWorkerState();
}

class _JobDetailWorkerState extends State<JobDetailWorker> {
  late final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';

  late final DocumentReference<Map<String, dynamic>> _jobRef =
  FirebaseFirestore.instance.collection('jobs').doc(widget.jobId);

  late final DocumentReference<Map<String, dynamic>> _propRef =
  FirebaseFirestore.instance
      .collection('proposals')
      .doc('${widget.jobId}_$_uid');

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _jobStream =
  _jobRef.snapshots();

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _propStream =
  _propRef.snapshots();

  Future<Map<String, dynamic>>? _employerFuture;

  Map<String, dynamic> _currentJob = {};

  bool _busy = false;

  String _norm(dynamic v) => v?.toString().trim().toLowerCase() ?? '';

  String _text(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  int _toInt(dynamic v) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString().trim() ?? '') ?? 0;
  }

  List<({String name, int count})> _roles(Map<String, dynamic> job) {
    final raw = job['requested_roles'];
    final counts = <String, int>{};

    void add(String name, int count) {
      final n = name.trim();
      if (n.isEmpty) return;
      counts[n] = (counts[n] ?? 0) + (count < 1 ? 1 : count);
    }

    if (raw is List) {
      for (final e in raw) {
        if (e is Map) {
          final name = _text(
            Map<String, dynamic>.from(e),
            ['role', 'name', 'title', 'figure'],
          );
          var count = 0;
          for (final k in [
            'count',
            'quantity',
            'qty',
            'needed',
            'required',
            'slots',
            'people',
            'number',
          ]) {
            count = _toInt(e[k]);
            if (count > 0) break;
          }
          add(name, count);
        } else {
          add(e.toString(), 1);
        }
      }
    } else if (raw is Map) {
      raw.forEach((k, v) => add(k.toString(), _toInt(v)));
    }

    if (counts.isEmpty) return [];

    final extra = job['roles_count'] ?? job['role_counts'] ?? job['roles_needed'];
    if (extra is Map) {
      for (final k in counts.keys.toList()) {
        final c = _toInt(extra[k]);
        if (c > 0) counts[k] = c;
      }
    }

    return counts.entries
        .map((e) => (name: e.key, count: e.value))
        .toList();
  }

  String _jobState(Map<String, dynamic> j) {
    final state = jobStatus(j);
    return state == 'cancelled'
        ? 'cancelled'
        : state == 'open' || state == 'matched'
        ? 'open'
        : 'closed';
  }

  String _propState(Map<String, dynamic>? p) {
    if (p == null) return 'none';
    final s = _norm(p['status']);
    if (s == 'accepted' || s == 'accettata' || s == 'assegnato') {
      return 'accepted';
    }
    if (s == 'rejected' || s == 'rifiutata' || s == 'cancelled') {
      return 'rejected';
    }
    return 'pending';
  }

  DateTime? _date(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  String _money(num v) => v.round().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
  );

  String _locationText(Map<String, dynamic> job) {
    final location = job['location'];
    if (location is Map) {
      final address = location['formatted_address'] ??
          location['address'] ??
          location['street'];
      if (address != null && address.toString().trim().isNotEmpty) {
        return address.toString().trim();
      }
    }
    if (location is String && location.trim().isNotEmpty) {
      return location.trim();
    }
    return _text(job, [
      'formatted_address',
      'address',
      'work_location',
      'city',
    ]);
  }

  num? _payAmount(Map<String, dynamic> job) {
    for (final key in ['pay', 'salary', 'rate', 'amount', 'budget']) {
      final value = job[key];
      if (value is num) return value;
      if (value is String) {
        final parsed = num.tryParse(
          value.replaceAll(',', '.').replaceAll('€', '').trim(),
        );
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  String _payType(Map<String, dynamic> job) {
    final type = _norm(
      job['pay_type'] ??
          job['payment_type'] ??
          job['payment_mode'] ??
          job['salary_type'],
    );

    const types = {
      'hourly': 'Pagamento orario',
      'hour': 'Pagamento orario',
      'oraria': 'Pagamento orario',
      'orario': 'Pagamento orario',
      'daily': 'Pagamento giornaliero',
      'giornaliera': 'Pagamento giornaliero',
      'giornaliero': 'Pagamento giornaliero',
      'shift': 'Pagamento a turno',
      'turno': 'Pagamento a turno',
      'fixed': 'Pagamento fisso',
      'fisso': 'Pagamento fisso',
      'fissa': 'Pagamento fisso',
      'weekly': 'Pagamento settimanale',
      'settimanale': 'Pagamento settimanale',
      'monthly': 'Pagamento mensile',
      'mensile': 'Pagamento mensile',
    };

    return types[type] ?? (type.isEmpty ? '' : type);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _accept(Map<String, dynamic> job) async {
    if (_uid.isEmpty) return;

    final employerId = _text(job, ['employer_id']);

    if (employerId.isEmpty) {
      _snack('Datore di lavoro non disponibile');
      return;
    }

    setState(() => _busy = true);

    try {
      final existing = await _propRef.get();

      if (!existing.exists) {
        final db = FirebaseFirestore.instance;

        final employerSnap =
        await db.collection('employers').doc(employerId).get();

        final workerSnap = await db.collection('users').doc(_uid).get();

        final employer = employerSnap.data() ?? <String, dynamic>{};
        final worker = workerSnap.data() ?? <String, dynamic>{};

        final company = _text(
          employer,
          ['company_name', 'business_name', 'company', 'name'],
        );

        final workerName = [
          _text(worker, ['first_name']),
          _text(worker, ['last_name']),
        ].where((part) => part.isNotEmpty).join(' ');

        final jobTitle = _text(job, ['title', 'role']);

        final conversationRef =
        db.collection('conversations').doc('${employerId}_$_uid');

        final batch = db.batch();

        final match = await JobService.getCompatibilityMatch(_uid, job);

        batch.set(_propRef, {
          'job_id': widget.jobId,
          'worker_id': _uid,
          'employer_id': employerId,
          'status': 'pending',
          'created_at': FieldValue.serverTimestamp(),
          'match': match ?? 0,
        });

        batch.set(
          conversationRef,
          {
            'participants': [employerId, _uid],
            'employer_id': employerId,
            'worker_id': _uid,
            'employer_name': company.isEmpty ? 'Datore di lavoro' : company,
            'worker_name': workerName.isEmpty ? 'Worker' : workerName,
            'job_id': widget.jobId,
            'last_message':
            'Mi sono candidato al lavoro${jobTitle.isEmpty ? '' : ': $jobTitle'}.',
            'last_message_at': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        final messageRef = conversationRef.collection('messages').doc();

        batch.set(messageRef, {
          'sender_id': _uid,
          'text':
          'Mi sono candidato al lavoro${jobTitle.isEmpty ? '' : ': $jobTitle'}.',
          'created_at': FieldValue.serverTimestamp(),
        });

        batch.set(db.collection('notifications').doc(), {
          'user_id': employerId,
          'type': 'new_application',
          'title': 'Nuova candidatura',
          'body': workerName.isEmpty
              ? 'Un worker si è candidato${jobTitle.isEmpty ? '' : ' per $jobTitle'}.'
              : '$workerName si è candidato${jobTitle.isEmpty ? '' : ' per $jobTitle'}.',
          'read': false,
          'job_id': widget.jobId,
          'worker_id': _uid,
          'created_at': FieldValue.serverTimestamp(),
        });

        await batch.commit();
      }

      _snack('Candidatura inviata');
    } catch (e) {
      _snack('Errore: $e');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 38,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      height: 1,
    );
    return RichText(
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'R'),
          TextSpan(text: '8', style: base.copyWith(color: _gold)),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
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
      child: child,
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.montserrat(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: _navy,
      ),
    );
  }

  Widget _pill(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.montserrat(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _statusPill(String jobState, String prop, bool assignedToMe) {
    if (assignedToMe || prop == 'accepted') {
      return _pill('Assegnato a te', _greenSoft, _green);
    }
    if (prop == 'pending') {
      return _pill('Candidatura inviata', _goldSoft, _goldText);
    }
    if (prop == 'rejected') {
      return _pill('Non accolta', _chip, _grey);
    }
    if (jobState == 'cancelled') {
      return _pill('Annullato', _redSoft, _red);
    }
    if (jobState == 'closed') {
      return _pill('Non disponibile', _chip, _grey);
    }
    return _pill('Nuova proposta', _goldSoft, _goldText);
  }

  Widget _image(Map<String, dynamic> job) {
    final url = _text(job, ['image', 'image_url', 'photo', 'photo_url']);

    final placeholder = Container(
      width: 88,
      height: 88,
      color: _navy,
      child: const Icon(Icons.work_rounded, color: _gold, size: 38),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: url.isEmpty
          ? placeholder
          : Image.network(
        url,
        width: 88,
        height: 88,
        cacheWidth: 176,
        cacheHeight: 176,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }

  Widget _iconLine(IconData icon, String text, {String? second}) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: _chip,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 19, color: _navy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: GoogleFonts.montserrat(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
                if (second != null && second.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    second,
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      color: _grey,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleChip(({String name, int count}) role) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      decoration: BoxDecoration(
        color: _chip,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            role.name,
            style: GoogleFonts.montserrat(fontSize: 14, color: _navy),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: _navy,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_rounded, color: _gold, size: 15),
                const SizedBox(width: 4),
                Text(
                  '${role.count}',
                  style: GoogleFonts.montserrat(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _employerRow(Map<String, dynamic> job) {
    final employerId = _text(job, ['employer_id']);

    _employerFuture ??= employerId.isEmpty
        ? null
        : Future.wait([
      FirebaseFirestore.instance
          .collection('users')
          .doc(employerId)
          .get(),
      FirebaseFirestore.instance
          .collection('employers')
          .doc(employerId)
          .get(),
    ]).then((snapshots) => {
      'user': snapshots[0].data() ?? <String, dynamic>{},
      'employer': snapshots[1].data() ?? <String, dynamic>{},
    });

    return FutureBuilder<Map<String, dynamic>>(
      future: _employerFuture,
      builder: (context, snap) {
        final user = snap.data?['user'] as Map<String, dynamic>? ??
            <String, dynamic>{};

        final employer = snap.data?['employer'] as Map<String, dynamic>? ??
            <String, dynamic>{};

        final person =
        '${_text(user, ['first_name'])} ${_text(user, ['last_name'])}'
            .trim();

        final company = _text(
          employer,
          ['company_name', 'business_name', 'company', 'name'],
        );

        final created = _date(user['created_at'] ?? employer['created_at']);

        return InkWell(
          onTap: employerId.isEmpty
              ? null
              : () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  EmployerProfileViewer(employerId: employerId),
            ),
          ),
          borderRadius: BorderRadius.circular(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: _navy,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: _gold,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.isEmpty ? 'Datore di lavoro' : person,
                      style: GoogleFonts.montserrat(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    if (company.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        company,
                        style: GoogleFonts.montserrat(
                          fontSize: 14,
                          color: _navy,
                        ),
                      ),
                    ],
                    if (created != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Membro dal ${created.year}',
                        style: GoogleFonts.montserrat(
                          fontSize: 13,
                          color: _grey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _navy, size: 28),
            ],
          ),
        );
      },
    );
  }

  Widget _actions(String jobState, String prop) {
    if (prop == 'none' && jobState == 'open') {
      return Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 56,
              child: OutlinedButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _red,
                  side: const BorderSide(color: _red, width: 1.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: Text(
                  'Rifiuta',
                  style: GoogleFonts.montserrat(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _busy ? null : () => _accept(_currentJob),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: _busy
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
                    : Text(
                  'Accetta',
                  style: GoogleFonts.montserrat(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final label = prop == 'accepted'
        ? 'Il datore ti ha scelto per questo lavoro'
        : prop == 'pending'
        ? 'In attesa della risposta del datore di lavoro'
        : prop == 'rejected'
        ? 'La tua candidatura non è stata accolta'
        : 'Questo lavoro non è più disponibile';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _border, width: 1.2),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: GoogleFonts.montserrat(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: _grey,
        ),
      ),
    );
  }

  Widget _body(Map<String, dynamic> job, Map<String, dynamic>? prop) {
    _currentJob = job;

    final jobState = _jobState(job);
    final propState = _propState(prop);
    final assignedToMe = assignedWorkerIds(job).contains(_uid);

    final location = _locationText(job);
    final pay = _payAmount(job);
    final payType = _payType(job);

    final d = _date(job['date']);

    final dateText = d == null
        ? ''
        : '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}';

    final start = job['start']?.toString() ?? '';
    final end = job['end']?.toString() ?? '';
    final time = (start.isNotEmpty || end.isNotEmpty) ? '$start - $end' : '';

    final desc = _text(job, ['description']);
    final roles = _roles(job);
    final title = _text(job, ['title', 'role']);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Column(
              children: [
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _statusPill(
                                  jobState,
                                  propState,
                                  assignedToMe,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  title.isEmpty ? 'Job' : title,
                                  style: GoogleFonts.montserrat(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: _navy,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          _image(job),
                        ],
                      ),
                      if (location.isNotEmpty)
                        _iconLine(
                          Icons.location_on_rounded,
                          location,
                          second: 'Luogo di lavoro',
                        ),
                      if (dateText.isNotEmpty)
                        _iconLine(
                          Icons.calendar_today_rounded,
                          dateText,
                          second: time,
                        ),
                      if (pay != null)
                        _iconLine(
                          Icons.payments_rounded,
                          '€ ${_money(pay)}',
                          second: payType.isNotEmpty
                              ? payType
                              : 'Compenso previsto',
                        ),
                    ],
                  ),
                ),
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Descrizione'),
                        const SizedBox(height: 10),
                        Text(
                          desc,
                          style: GoogleFonts.montserrat(
                            fontSize: 15,
                            color: _navy,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (roles.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle('Figure richieste'),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: roles.map(_roleChip).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle('Datore di lavoro'),
                      const SizedBox(height: 14),
                      _employerRow(job),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: SafeArea(
            top: false,
            child: _actions(jobState, propState),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: _muted,
                      size: 34,
                    ),
                  ),
                  Expanded(child: Center(child: _logo())),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              children: [
                Text(
                  'Dettaglio lavoro',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Area Lavoratore',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    color: _muted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: ClipRRect(
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(32)),
                child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: _jobStream,
                  builder: (context, jobSnap) {
                    if (jobSnap.hasError) {
                      return Center(
                        child: Text(
                          'Impossibile caricare il job',
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            color: _grey,
                          ),
                        ),
                      );
                    }

                    if (!jobSnap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!jobSnap.data!.exists) {
                      return Center(
                        child: Text(
                          'Job non trovato.',
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            color: _grey,
                          ),
                        ),
                      );
                    }

                    final job = jobSnap.data!.data()!;

                    return StreamBuilder<
                        DocumentSnapshot<Map<String, dynamic>>>(
                      stream: _propStream,
                      builder: (context, propSnap) {
                        return _body(job, propSnap.data?.data());
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}