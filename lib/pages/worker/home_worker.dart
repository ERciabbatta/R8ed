import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/worker/profile_worker.dart';
import 'package:r8ed/pages/worker/jobs_worker.dart';
import 'package:r8ed/pages/worker/messages_worker.dart';
import 'package:r8ed/pages/worker/notifications_worker.dart';
import 'package:r8ed/pages/worker/job_detail_worker.dart';
import 'package:r8ed/widgets/push_service.dart';
import 'package:r8ed/services/job_service.dart';

class HomeWorker extends StatefulWidget {
  const HomeWorker({super.key});

  @override
  State<HomeWorker> createState() => _HomeWorkerState();
}

class _HomeWorkerState extends State<HomeWorker> {
  static const _usersCollection = 'users';

  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _goldSoft = Color(0xFFFBEFD0);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);
  static const _muted = Color(0xFFB4BED3);

  static const _months = [
    'GEN', 'FEB', 'MAR', 'APR', 'MAG', 'GIU',
    'LUG', 'AGO', 'SET', 'OTT', 'NOV', 'DIC',
  ];

  int _tab = 0;
  late Future<List<Map<String, dynamic>>> _compatibleFuture;

  @override
  void initState() {
    super.initState();
    _compatibleFuture = _compatibleJobs();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) PushService.init();
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _stream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    return FirebaseFirestore.instance
        .collection(_usersCollection)
        .doc(uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _cardsStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    return FirebaseFirestore.instance
        .collection('service_cards')
        .where('worker_id', isEqualTo: uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _reviewsStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    return FirebaseFirestore.instance
        .collection('reviews')
        .where('worker_id', isEqualTo: uid)
        .snapshots();
  }

  Future<List<Map<String, dynamic>>> _compatibleJobs() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];

    return JobService.getCompatibleJobs(uid);
  }

  List<Map<String, dynamic>> _list(
      Map<String, dynamic> data,
      String key,
      ) {
    final raw = data[key];

    if (raw is! List) return [];

    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  DateTime? _date(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  // Restituisce il primo valore disponibile tra le chiavi indicate.
  String _firstValue(
      Map<String, dynamic> job,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = job[key];

      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }

    return '';
  }

  // Recupera il luogo del lavoro.
  String _jobPlace(Map<String, dynamic> job) {
    final place = _firstValue(job, [
      'location',
      'place',
      'address',
      'venue',
    ]);

    final company = _firstValue(job, [
      'company',
      'company_name',
    ]);

    final city = _firstValue(job, [
      'city',
    ]);

    if (place.isNotEmpty) return place;

    return [company, city]
        .where((value) => value.isNotEmpty)
        .toSet()
        .join(' · ');
  }

  // Recupera la paga e il relativo tipo.
  String _jobPay(Map<String, dynamic> job) {
    final amount = _firstValue(job, [
      'pay',
      'salary',
      'amount',
      'payment_amount',
      'compensation',
      'wage',
    ]);

    if (amount.isEmpty) {
      return 'Paga non specificata';
    }

    final type = _firstValue(job, [
      'pay_type',
      'payment_type',
      'salary_type',
      'compensation_type',
    ]).toLowerCase().replaceAll('_', ' ').trim();

    if (type.contains('hour') || type.contains('ora')) {
      return '$amount €/ora';
    }

    if (type.contains('day') || type.contains('giorn')) {
      return '$amount €/giorno';
    }

    if (type.contains('month') || type.contains('mensil')) {
      return '$amount €/mese';
    }

    if (type.contains('total') ||
        type.contains('fixed') ||
        type.contains('totale') ||
        type.contains('fissa')) {
      return '$amount € totali';
    }

    return '$amount €';
  }

  // Calcola le ore totali, se non sono già presenti nei dati.
  String _jobHours(Map<String, dynamic> job) {
    final total = job['total_hours'] ??
        job['hours'] ??
        job['duration_hours'] ??
        job['working_hours'];

    if (total != null && total.toString().trim().isNotEmpty) {
      return '$total ore';
    }

    final start = job['start']?.toString() ?? '';
    final end = job['end']?.toString() ?? '';

    if (start.isEmpty || end.isEmpty) {
      return 'Ore non specificate';
    }

    try {
      final startParts = start.split(':');
      final endParts = end.split(':');

      final startMinutes =
          int.parse(startParts[0]) * 60 + int.parse(startParts[1]);

      final endMinutes =
          int.parse(endParts[0]) * 60 + int.parse(endParts[1]);

      var difference = endMinutes - startMinutes;

      if (difference < 0) {
        difference += 24 * 60;
      }

      final hours = difference / 60;

      return '${hours.toStringAsFixed(
        hours % 1 == 0 ? 0 : 1,
      )} ore';
    } catch (_) {
      return 'Ore non specificate';
    }
  }

  Widget _jobInfoRow(
      IconData icon,
      String text, {
        Color color = _grey,
        bool highlighted = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(
            icon,
            size: 15,
            color: highlighted ? _gold : color,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.montserrat(
                fontSize: 11,
                fontWeight:
                highlighted ? FontWeight.w700 : FontWeight.w500,
                color: highlighted ? _navy : color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 26,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      height: 1,
    );

    return RichText(
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'R'),
          TextSpan(
            text: '8',
            style: base.copyWith(color: _gold),
          ),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  Widget _header(String name, bool unread) {
    return Container(
      width: double.infinity,
      color: _navy,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 70),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _logo(),
                const Spacer(),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (unread)
                      Positioned(
                        right: 2,
                        top: 0,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE5484D),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              name.isEmpty ? 'Ciao!' : 'Ciao $name!',
              style: GoogleFonts.montserrat(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pronto a cogliere nuove opportunità?',
              style: GoogleFonts.montserrat(
                fontSize: 12,
                color: _muted,
              ),
            ),
          ],
        ),
      ),
    );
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

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    String? action,
    VoidCallback? onAction,
  }) {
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
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              action,
              style: GoogleFonts.montserrat(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _navy,
              ),
            ),
          ),
      ],
    );
  }

  Widget _stars(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final value = rating - i;

        final icon = value >= 0.75
            ? Icons.star_rounded
            : value >= 0.25
            ? Icons.star_half_rounded
            : Icons.star_outline_rounded;

        return Icon(
          icon,
          color: _gold,
          size: 30,
        );
      }),
    );
  }

  Widget _ratingCard(
      Map<String, dynamic> data,
      QuerySnapshot<Map<String, dynamic>>? reviewsSnapshot,
      ) {
    final reviews = reviewsSnapshot?.docs ?? [];

    final scores = reviews
        .map(
          (review) =>
      (review.data()['score'] ?? review.data()['rating']) as num?,
    )
        .whereType<num>()
        .map((score) => score.toDouble())
        .toList();

    final rating = scores.isEmpty
        ? (data['rating_average'] as num?)?.toDouble()
        : scores.reduce((a, b) => a + b) / scores.length;

    final count = scores.isEmpty
        ? (data['reviews_count'] as num?)?.toInt() ?? 0
        : scores.length;

    return _card(
      child: Column(
        children: [
          Text(
            'La tua media recensioni',
            style: GoogleFonts.montserrat(
              fontSize: 12,
              color: _grey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            rating == null ? '–' : rating.toStringAsFixed(1),
            style: GoogleFonts.montserrat(
              fontSize: 44,
              fontWeight: FontWeight.w800,
              color: _navy,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          _stars(rating ?? 0),
          const SizedBox(height: 8),
          Text(
            count == 0
                ? 'Ancora nessuna recensione'
                : 'Basata su $count recensioni',
            style: GoogleFonts.montserrat(
              fontSize: 11,
              color: _grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.montserrat(
            fontSize: 12,
            color: _grey,
          ),
        ),
      ),
    );
  }

  void _openJob(Map<String, dynamic> job) {
    final id = job['id']?.toString().trim() ?? '';

    if (id.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobDetailWorker(jobId: id),
      ),
    );
  }

  // CARD LAVORI IMMINENTI
  Widget _immediateRow(Map<String, dynamic> job) {
    final date = _date(job['date']);

    final place = _jobPlace(job);
    final pay = _jobPay(job);
    final hours = _jobHours(job);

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
          crossAxisAlignment: CrossAxisAlignment.start,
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
                  _jobInfoRow(
                    Icons.payments_outlined,
                    pay,
                    color: _navy,
                    highlighted: true,
                  ),
                  _jobInfoRow(
                    Icons.location_on_outlined,
                    place.isEmpty ? 'Luogo non specificato' : place,
                  ),
                  _jobInfoRow(
                    Icons.schedule_rounded,
                    hours,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: _grey,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _immediateCard(List<Map<String, dynamic>> jobs) {
    final shown = jobs.take(3).toList();

    return _card(
      child: Column(
        children: [
          _sectionHeader(
            icon: Icons.calendar_month_outlined,
            title: 'Lavori imminenti',
            action: 'Vedi tutti',
            onAction: () => setState(() => _tab = 1),
          ),
          const SizedBox(height: 6),
          if (shown.isEmpty)
            _emptyText('Nessun lavoro in programma')
          else
            ...shown.expand(
                  (job) => [
                _immediateRow(job),
                if (job != shown.last)
                  const Divider(height: 1, color: _line),
              ],
            ),
        ],
      ),
    );
  }

  // CARD LAVORI COMPATIBILI
  Widget _compatibleRow(Map<String, dynamic> job) {
    final match = (job['match'] as num?)?.toInt();

    final place = _jobPlace(job);
    final pay = _jobPay(job);
    final hours = _jobHours(job);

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                  _jobInfoRow(
                    Icons.payments_outlined,
                    pay,
                    color: _navy,
                    highlighted: true,
                  ),
                  _jobInfoRow(
                    Icons.location_on_outlined,
                    place.isEmpty ? 'Luogo non specificato' : place,
                  ),
                  _jobInfoRow(
                    Icons.schedule_rounded,
                    hours,
                  ),
                ],
              ),
            ),
            if (match != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _goldSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$match%',
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              color: _grey,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _compatibleCard(List<Map<String, dynamic>> jobs) {
    final shown = jobs.take(3).toList();

    return _card(
      child: Column(
        children: [
          _sectionHeader(
            icon: Icons.work_outline_rounded,
            title: 'Nuovi Job compatibili',
            action: 'Vedi tutti',
            onAction: () => setState(() => _tab = 1),
          ),
          const SizedBox(height: 6),
          if (shown.isEmpty)
            _emptyText('Nessun job compatibile al momento')
          else
            ...shown.expand(
                  (job) => [
                _compatibleRow(job),
                if (job != shown.last)
                  const Divider(height: 1, color: _line),
              ],
            ),
        ],
      ),
    );
  }

  Widget _skillChip(Map<String, dynamic> card) {
    return Container(
      width: 120,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_outlined,
            color: _navy,
            size: 20,
          ),
          const SizedBox(height: 8),
          Text(
            card['name']?.toString() ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.montserrat(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            card['level']?.toString() ?? '',
            style: GoogleFonts.montserrat(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _gold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _skillsCard(List<Map<String, dynamic>> cards) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.badge_outlined,
                color: _navy,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Stato schede',
                  style: GoogleFonts.montserrat(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _navy,
                  ),
                ),
              ),
              Text(
                '${cards.length} attive',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _navy,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(
              'Le tue competenze certificate',
              style: GoogleFonts.montserrat(
                fontSize: 11,
                color: _grey,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (cards.isEmpty)
            _emptyText('Nessuna scheda attiva')
          else
            SizedBox(
              height: 92,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: cards.map(_skillChip).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _homeTab() {
    final stream = _stream();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? <String, dynamic>{};

        final name = (data['first_name'] as String?)?.trim() ?? '';

        final unread =
            ((data['unread_notifications'] as num?) ?? 0) > 0;

        return SingleChildScrollView(
          child: Column(
            children: [
              _header(name, unread),
              Transform.translate(
                offset: const Offset(0, -50),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _reviewsStream(),
                        builder: (context, reviewsSnapshot) => _ratingCard(
                          data,
                          reviewsSnapshot.data,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _immediateCard(_list(data, 'immediate_jobs')),
                      const SizedBox(height: 14),
                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: _compatibleFuture,
                        builder: (context, snap) =>
                            _compatibleCard(snap.data ?? []),
                      ),
                      const SizedBox(height: 14),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _cardsStream(),
                        builder: (context, snap) {
                          final cards = (snap.data?.docs ?? [])
                              .map((d) => d.data())
                              .where((c) => c['active'] != false)
                              .toList();

                          return _skillsCard(cards);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 0),
            ],
          ),
        );
      },
    );
  }

  Widget _navItem(
      int index,
      IconData icon,
      String label, {
        int badge = 0,
      }) {
    final selected = _tab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    icon,
                    size: 24,
                    color: selected ? _gold : _muted,
                  ),
                  if (badge > 0)
                    Positioned(
                      right: -8,
                      top: -4,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 15,
                          minHeight: 15,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE5484D),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          badge > 9 ? '9+' : '$badge',
                          style: GoogleFonts.montserrat(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: selected ? _gold : _muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _unreadStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) return null;

    return FirebaseFirestore.instance
        .collection('notifications')
        .where('user_id', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .snapshots();
  }

  Widget _bottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      child: SafeArea(
        top: false,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _unreadStream(),
          builder: (context, snap) {
            final unread = snap.data?.docs.length ?? 0;

            return Row(
              children: [
                _navItem(0, Icons.home_rounded, 'Home'),
                _navItem(1, Icons.calendar_today_outlined, 'Lavori'),
                _navItem(2, Icons.chat_bubble_outline_rounded, 'Messaggi'),
                _navItem(
                  3,
                  Icons.notifications_none_rounded,
                  'Notifiche',
                  badge: unread,
                ),
                _navItem(4, Icons.person_outline_rounded, 'Profilo'),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: IndexedStack(
        index: _tab,
        children: [
          _homeTab(),
          const JobsWorker(),
          const MessagesWorker(),
          const NotificationsWorker(),
          ProfileWorker(),
        ],
      ),
      bottomNavigationBar: _bottomNav(),
    );
  }
}