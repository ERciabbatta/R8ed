import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/create_jobs.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/job_detail_employer.dart';
import 'package:r8ed/widgets/job_status.dart';
import 'package:liquid_glass_ios_widgets/liquid_glass_ios_widgets.dart';

const _kNavy = Color(0xFF0B1A3A);
const _kGold = Color(0xFFFFB800);
const _kGrey = Color(0xFF6B7385);
const _kBorder = Color(0xFF9AA0B5);
const _kTabsBg = Color(0xFFE3E6EE);

class JobsEmployer extends StatefulWidget {
  final bool showBack;

  const JobsEmployer({super.key, this.showBack = false});

  @override
  State<JobsEmployer> createState() => _JobsEmployerState();
}

class _JobsEmployerState extends State<JobsEmployer> {
  static const _filters = [
    'Aperti',
    'Assegnati',
    'Completati',
    'Annullati',
  ];

  static const _states = [
    'open',
    'matched',
    'completed',
    'cancelled',
  ];

  static const _empty = [
    'Nessun job aperto.',
    'Nessun job assegnato.',
    'Nessun job completato.',
    'Nessun job annullato.',
  ];

  int _filter = 0;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
  FirebaseFirestore.instance
      .collection('jobs')
      .where(
    'employer_id',
    isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '',
  )
      .snapshots();

  String _state(Map<String, dynamic> j) {
    final state = jobStatus(j);
    final id = j['id']?.toString() ?? '';

    if (id.isNotEmpty) {
      unawaited(
        syncJobStatus(
          FirebaseFirestore.instance.collection('jobs').doc(id),
          j,
        ),
      );
    }

    return state;
  }

  Widget _statusPill(Map<String, dynamic> j) {
    switch (_state(j)) {
      case 'matched':
        final s = norm(j['status']);
        final inProgress = s == 'in corso' || s == 'in_progress';

        return inProgress
            ? pill(
          'In corso',
          const Color(0xFFFBEBC8),
          const Color(0xFFB7791F),
        )
            : pill(
          'Assegnato',
          const Color(0xFFDDE8FA),
          const Color(0xFF2F5FB3),
        );

      case 'completed':
        return pill('Completato', kIconBg, kGrey);

      case 'cancelled':
        return pill(
          'Annullato',
          const Color(0xFFFBE0E0),
          const Color(0xFFC0392B),
        );

      default:
        return pill(
          'Aperto',
          const Color(0xFFDDF3E6),
          kGreen,
        );
    }
  }

  String _money(num v) {
    final s = v.round().toString();

    return s.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => '.',
    );
  }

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

  void _openCreate() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CreateJobEmployer(),
      ),
    );
  }

  int _millis(Map<String, dynamic> j) {
    for (final k in ['created_at', 'createdAt', 'date']) {
      final v = j[k];

      if (v is Timestamp) return v.millisecondsSinceEpoch;
      if (v is DateTime) return v.millisecondsSinceEpoch;
      if (v is num) return v.toInt();

      if (v is String) {
        final d = DateTime.tryParse(v);
        if (d != null) return d.millisecondsSinceEpoch;
      }
    }

    return 0;
  }

  int _newest(
      Map<String, dynamic> a,
      Map<String, dynamic> b,
      ) =>
      _millis(b).compareTo(_millis(a));

  Widget _tabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _kTabsBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _filters.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _filter = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _filter == i ? _kGold : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _filters[i],
                      style: GoogleFonts.montserrat(
                        fontSize: 11,
                        fontWeight: _filter == i
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: _kNavy,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _thumb(Map<String, dynamic> job) {
    final url = firstText(
      job,
      ['image', 'image_url', 'photo', 'photo_url'],
    );

    final placeholder = Container(
      width: 62,
      height: 62,
      decoration: BoxDecoration(
        color: _kNavy,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _kBorder,
          width: 1.2,
        ),
      ),
      child: const Icon(
        Icons.work_rounded,
        color: _kGold,
        size: 27,
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isEmpty
          ? placeholder
          : Image.network(
        url,
        width: 62,
        height: 62,
        cacheWidth: 124,
        cacheHeight: 124,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: _kGold,
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: GoogleFonts.montserrat(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: _kGrey,
          ),
        ),
      ],
    );
  }

  void _openJob(Map<String, dynamic> job) {
    final id = job['id']?.toString().trim() ?? '';
    if (id.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobDetailEmployer(jobId: id),
      ),
    );
  }

  Widget _item(Map<String, dynamic> job) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openJob(job),
      child: _card(job),
    );
  }

  Widget _card(Map<String, dynamic> job) {
    final title = firstText(job, ['title', 'role'], 'Job');
    final city = firstText(job, ['city']);
    final date = formatDate(job['date']);
    final start = job['start']?.toString() ?? '';
    final end = job['end']?.toString() ?? '';

    final time = (start.isNotEmpty || end.isNotEmpty)
        ? '$start - $end'
        : '';

    final price = _price(job);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _kBorder,
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140B1A3A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _thumb(job),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.montserrat(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _kNavy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _statusPill(job),
                  ],
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    if (city.isNotEmpty)
                      _meta(Icons.location_on_outlined, city),
                    if (date.isNotEmpty)
                      _meta(Icons.calendar_today_outlined, date),
                    if (time.isNotEmpty)
                      _meta(Icons.schedule_rounded, time),
                  ],
                ),
                if (price.isNotEmpty) ...[
                  const SizedBox(height: 9),
                  Text(
                    price,
                    style: GoogleFonts.montserrat(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _kNavy,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.chevron_right_rounded,
            color: _kNavy,
            size: 28,
          ),
        ],
      ),
    );
  }

  Widget _fab() {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return LiquidGlassButton(
        label: 'Nuovo Job',
        systemImage: 'plus',
        style: LiquidGlassButtonStyle.prominent,
        tint: _kGold,
        foregroundColor: _kNavy,
        onPressed: _openCreate,
      );
    }

    return Material(
      color: _kGold,
      elevation: 5,
      shadowColor: const Color(0x300B1A3A),
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: _openCreate,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 16,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.add_rounded,
                color: _kNavy,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Nuovo Job',
                style: GoogleFonts.montserrat(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _kNavy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      showBack: widget.showBack,
      title: 'I miei Job',
      subtitle: 'I lavori che hai pubblicato.',
      child: Stack(
        children: [
          Column(
            children: [
              _tabs(),
              Expanded(
                child: QueryList(
                  stream: _stream,
                  emptyText: _empty[_filter],
                  where: (j) => _state(j) == _states[_filter],
                  sort: _newest,
                  itemBuilder: (context, job) => _item(job),
                ),
              ),
            ],
          ),
          Positioned(
            right: 20,
            bottom: kBottomNavHeight + MediaQuery.of(context).padding.bottom,
            child: _fab(),
          ),
        ],
      ),
    );
  }
}
