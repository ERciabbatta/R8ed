import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/worker/available_jobs_worker.dart';
import 'package:r8ed/pages/worker/job_detail_worker.dart';
import 'package:r8ed/widgets/job_status.dart';

class JobsWorker extends StatefulWidget {
  const JobsWorker({super.key});

  @override
  State<JobsWorker> createState() => _JobsWorkerState();
}

class _JobsWorkerState extends State<JobsWorker> {
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _line = Color(0xFFD5D9E4);
  static const _muted = Color(0xFFB4BED3);
  static const _border = Color(0xFF9AA0B5);
  static const double kBottomNavHeight = 90;

  static const _months = [
    'GEN', 'FEB', 'MAR', 'APR', 'MAG', 'GIU',
    'LUG', 'AGO', 'SET', 'OTT', 'NOV', 'DIC',
  ];

  final _availableKey = GlobalKey<AvailableJobsCardState>();

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _stream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
  }

  Future<void> _refresh() async {
    await _availableKey.currentState?.reload();
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> data, String key) {
    final raw = data[key];
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  DateTime? _date(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  List<Map<String, dynamic>> _upcoming(List<Map<String, dynamic>> jobs) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final list = jobs.where((j) {
      final d = _date(j['date']);
      return jobHasAvailableSlots(j) && (d == null || !d.isBefore(today));
    }).toList();
    list.sort((a, b) {
      final da = _date(a['date']);
      final db = _date(b['date']);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });
    return list;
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

  Widget _cardHeader(IconData icon, String title, int count) {
    return Row(
      children: [
        Icon(icon, color: _navy, size: 30),
        const SizedBox(width: 10),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
        ),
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

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
        ),
      ),
    );
  }

  void _openJob(Map<String, dynamic> job) {
    final id = job['id']?.toString().trim() ?? '';
    if (id.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => JobDetailWorker(jobId: id)),
    );
  }

  Widget _immediateRow(Map<String, dynamic> job) {
    final date = _date(job['date']);
    final start = job['start']?.toString() ?? '';
    final end = job['end']?.toString() ?? '';
    final time = start.isEmpty && end.isEmpty ? '' : '$start - $end';
    final place = [job['company'], job['city']]
        .where((e) => e != null && e.toString().isNotEmpty)
        .join(' · ');
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: job['id'] == null ? null : () => _openJob(job),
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
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border, width: 1.2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    date == null ? '–' : '${date.day}',
                    style: GoogleFonts.montserrat(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    date == null ? '' : _months[date.month - 1],
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _navy,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job['title']?.toString() ?? '',
                    style: GoogleFonts.montserrat(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    place,
                    style: GoogleFonts.montserrat(
                      fontSize: 13.5,
                      height: 1.35,
                      color: _navy,
                    ),
                  ),
                  if (time.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      time,
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        color: _navy,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right_rounded, color: _navy, size: 28),
          ],
        ),
      ),
    );
  }

  Widget _rows(List<Widget> rows) {
    return Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          rows[i],
          if (i < rows.length - 1) const Divider(height: 1, color: _line),
        ],
      ],
    );
  }

  Widget _immediateCard(List<Map<String, dynamic>> jobs) {
    return _card(
      child: Column(
        children: [
          _cardHeader(
            Icons.calendar_month_rounded,
            'Lavori imminenti',
            jobs.length,
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _line),
          if (jobs.isEmpty)
            _emptyText('Nessun lavoro in programma')
          else
            _rows(jobs.map(_immediateRow).toList()),
        ],
      ),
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
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lavori',
                      style: GoogleFonts.montserrat(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Quello che ti aspetta e le nuove opportunità.',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: RefreshIndicator(
                color: _gold,
                onRefresh: _refresh,
                child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: _stream(),
                  builder: (context, userSnap) {
                    final data =
                        userSnap.data?.data() ?? <String, dynamic>{};
                    final immediate =
                    _upcoming(_list(data, 'immediate_jobs'));
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        24,
                        20,
                        24 + kBottomNavHeight + MediaQuery.of(context).padding.bottom,
                      ),
                      children: [
                        _immediateCard(immediate),
                        const SizedBox(height: 18),
                        AvailableJobsCard(key: _availableKey),
                      ],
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