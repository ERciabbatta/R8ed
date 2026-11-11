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
  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);
  static const _muted = Color(0xFFB4BED3);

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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B1A3A),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _cardHeader(IconData icon, String title, int count) {
    return Row(
      children: [
        Icon(icon, color: _navy, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
        ),
        Text(
          '$count',
          style: GoogleFonts.montserrat(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: _grey,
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
          style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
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
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
          SizedBox(
            width: 38,
            child: Column(
              children: [
                Text(
                  date == null ? '–' : '${date.day}',
                  style: GoogleFonts.montserrat(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                    height: 1.1,
                  ),
                ),
                Text(
                  date == null ? '' : _months[date.month - 1],
                  style: GoogleFonts.montserrat(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: _grey,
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
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  place,
                  style: GoogleFonts.montserrat(fontSize: 11, color: _grey),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: GoogleFonts.montserrat(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: _navy,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: _grey, size: 20),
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
              Icons.calendar_month_outlined, 'Lavori imminenti', jobs.length),
          const SizedBox(height: 6),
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lavori',
                      style: GoogleFonts.montserrat(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Quello che ti aspetta e le nuove opportunità.',
                      style: GoogleFonts.montserrat(
                          fontSize: 12, color: _muted),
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
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                      children: [
                        _immediateCard(immediate),
                        const SizedBox(height: 14),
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