import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/candidates.dart';
import 'package:r8ed/pages/employer/jobs_employer.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/messages_employer.dart';
import 'package:r8ed/pages/employer/profile_employer.dart';
import 'package:liquid_glass_ios_widgets/liquid_glass_ios_widgets.dart';

class HomeEmployer extends StatefulWidget {
  const HomeEmployer({super.key});

  @override
  State<HomeEmployer> createState() => _HomeEmployerState();
}

class _HomeEmployerState extends State<HomeEmployer> {
  // Stessa palette di HomeWorker
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _goldDark = Color(0xFF7A5C00);
  static const _goldSoft = Color(0xFFFBE7A8);
  static const _grey = Color(0xFF4A5368);
  static const _border = Color(0xFF9AA0B5);
  static const _muted = Color(0xFFB4BED3);

  int _tab = 0;

  late final String _uid;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userS;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _employerS;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _statsS;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _activityS;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final db = FirebaseFirestore.instance;
    _userS = db.collection('users').doc(_uid).snapshots();
    _employerS = db.collection('employers').doc(_uid).snapshots();
    _statsS = db.collection('dashboard_stats').doc(_uid).snapshots();
    _activityS = db
        .collection('notifications')
        .where('user_id', isEqualTo: _uid)
        .orderBy('created_at', descending: true)
        .limit(6)
        .snapshots();
  }

  Widget _qs(
      Stream<QuerySnapshot<Map<String, dynamic>>> stream,
      Widget Function(List<Map<String, dynamic>>? docs) builder,
      ) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) => builder(
        snap.hasData ? snap.data!.docs.map((d) => d.data()).toList() : null,
      ),
    );
  }

  void _openEngagements() {
    Navigator.pushNamed(context, '/employer/engagements');
  }

  void _openActivity() {
    Navigator.pushNamed(context, '/employer/activity');
  }

  Future<void> _refreshHome() async {
    final db = FirebaseFirestore.instance;
    await Future.wait([
      db.collection('users').doc(_uid)
          .get(const GetOptions(source: Source.server)),
      db.collection('employers').doc(_uid)
          .get(const GetOptions(source: Source.server)),
      db.collection('dashboard_stats').doc(_uid)
          .get(const GetOptions(source: Source.server)),
      db.collection('notifications').where('user_id', isEqualTo: _uid)
          .orderBy('created_at', descending: true).limit(6)
          .get(const GetOptions(source: Source.server)),
    ]);
  }

  // ───────────────────────── Trust sheet ─────────────────────────

  void _showTrustSheet(num? score) {
    final value = (score ?? 0).toDouble();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_user_rounded,
                      color: _gold, size: 30),
                  const SizedBox(width: 10),
                  Text(
                    'Trust score',
                    style: GoogleFonts.montserrat(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    score == null ? '–' : '${score.toInt()}',
                    style: GoogleFonts.montserrat(
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '/ 100',
                      style: GoogleFonts.montserrat(fontSize: 14, color: _grey),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (value / 100).clamp(0.0, 1.0),
                  minHeight: 10,
                  backgroundColor: _goldSoft,
                  color: _gold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                score == null
                    ? 'Il punteggio non è ancora stato calcolato.'
                    : 'Indica quanto è affidabile la tua azienda su R8ed. Il punteggio viene assegnato e aggiornato dalla piattaforma: non puoi modificarlo manualmente.',
                style: GoogleFonts.montserrat(
                  fontSize: 13,
                  color: _grey,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Header ─────────────────────────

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

  Widget _header(String name) {
    return Container(
      width: double.infinity,
      color: _navy,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 80),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _logo(),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              name.isEmpty ? 'Ciao!' : 'Ciao $name!',
              style: GoogleFonts.montserrat(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ecco la situazione della tua azienda oggi.',
              style: GoogleFonts.montserrat(
                fontSize: 13,
                color: _muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Building blocks ─────────────────────────

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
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

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    String? action,
    VoidCallback? onAction,
  }) {
    return Row(
      children: [
        Icon(icon, color: _navy, size: 30),
        const SizedBox(width: 10),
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
        if (action != null)
          GestureDetector(
            onTap: onAction,
            behavior: HitTestBehavior.opaque,
            child: Text(
              action,
              style: GoogleFonts.montserrat(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _goldDark,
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
          style: GoogleFonts.montserrat(
            fontSize: 13,
            color: _grey,
          ),
        ),
      ),
    );
  }

  BoxDecoration _rowDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _border, width: 1.2),
    );
  }

  // ───────────────────────── Stats ─────────────────────────

  Widget _statCard({
    required IconData icon,
    required String label,
    required num? value,
    required VoidCallback onTap,
    bool info = false,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: _gold, size: 30),
              const SizedBox(height: 12),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.montserrat(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    value == null ? '–' : '${value.toInt()}',
                    style: GoogleFonts.montserrat(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                      height: 1.1,
                    ),
                  ),
                  Icon(
                    info
                        ? Icons.info_outline_rounded
                        : Icons.chevron_right_rounded,
                    color: _navy,
                    size: info ? 22 : 28,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stats({
    required num? openJobs,
    required num? proposed,
    required num? active,
    required num? trust,
  }) {
    return Column(
      children: [
        Row(
          children: [
            _statCard(
              icon: Icons.work_outline_rounded,
              label: 'Job aperti',
              value: openJobs,
              onTap: () => setState(() => _tab = 1),
            ),
            const SizedBox(width: 14),
            _statCard(
              icon: Icons.groups_outlined,
              label: 'Candidati proposti',
              value: proposed,
              onTap: () => setState(() => _tab = 2),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _statCard(
              icon: Icons.handshake_outlined,
              label: 'Ingaggi in corso',
              value: active,
              onTap: _openEngagements,
            ),
            const SizedBox(width: 14),
            _statCard(
              icon: Icons.verified_user_outlined,
              label: 'Trust score',
              value: trust,
              info: true,
              onTap: () => _showTrustSheet(trust),
            ),
          ],
        ),
      ],
    );
  }

  // ───────────────────────── Attività recenti ─────────────────────────

  Widget _activityCard(List<Map<String, dynamic>> items) {
    final sorted = [...items]..sort(byNewest);
    final shown = sorted.take(6).toList();

    return _card(
      child: Column(
        children: [
          _sectionHeader(
            icon: Icons.notifications_none_rounded,
            title: 'Attività recenti',
            action: 'Vedi tutte',
            onAction: _openActivity,
          ),
          if (shown.isEmpty)
            _emptyText('Nessuna attività recente')
          else
            ...shown.map(
                  (item) => Container(
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: _rowDecoration(),
                child: activityRow(item),
              ),
            ),
        ],
      ),
    );
  }

  // ───────────────────────── Home tab ─────────────────────────

  Widget _homeTab() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userS,
      builder: (context, userSnap) {
        final user = userSnap.data?.data() ?? <String, dynamic>{};
        final name = (user['first_name'] as String?)?.trim() ?? '';

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _employerS,
          builder: (context, empSnap) {
            final trust =
                (empSnap.data?.data()?['trust_score'] as num?)?.clamp(0, 100) ??
                    0;

            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _statsS,
              builder: (context, statsSnap) {
                final stats = statsSnap.data?.data();
                return _qs(_activityS, (activity) {
                  return RefreshIndicator(
                    color: _gold,
                    onRefresh: _refreshHome,
                    child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + 100,
                    ),
                    child: Column(
                      children: [
                        _header(name),
                        Transform.translate(
                          offset: const Offset(0, -56),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: [
                                _stats(
                                  openJobs: (stats?['open_jobs'] as num?) ?? 0,
                                  proposed: (stats?['proposals'] as num?) ?? 0,
                                  active: (stats?['active_jobs'] as num?) ?? 0,
                                  trust: trust,
                                ),
                                const SizedBox(height: 22),
                                _activityCard(activity ?? []),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  );
                });
              },
            );
          },
        );
      },
    );
  }

  // ───────────────────────── Bottom nav ─────────────────────────

  Widget _navItem(int index, IconData icon, String label) {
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
              Icon(icon, size: 24, color: selected ? _gold : _muted),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: GoogleFonts.montserrat(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: selected ? _gold : _muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
        child: Row(
          children: [
            _navItem(0, Icons.home_rounded, 'Home'),
            _navItem(1, Icons.work_outline_rounded, 'I miei Job'),
            _navItem(2, Icons.groups_outlined, 'Candidati'),
            _navItem(3, Icons.chat_bubble_outline_rounded, 'Messaggi'),
            _navItem(4, Icons.person_outline_rounded, 'Profilo'),
          ],
        ),
      ),
    );
  }

  Widget _bottomNavIOS() {
    return LiquidGlassTabBar(
      currentIndex: _tab,
      onTap: (index) {
        setState(() {
          _tab = index;
        });
      },
      items: const [
        LiquidGlassTabItem(
          label: 'Home',
          systemImage: 'house',
          selectedSystemImage: 'house.fill',
        ),
        LiquidGlassTabItem(
          label: 'I miei Job',
          systemImage: 'briefcase',
          selectedSystemImage: 'briefcase.fill',
        ),
        LiquidGlassTabItem(
          label: 'Candidati',
          systemImage: 'person.3',
          selectedSystemImage: 'person.3.fill',
        ),
        LiquidGlassTabItem(
          label: 'Messaggi',
          systemImage: 'bubble.left.and.bubble.right',
        ),
        LiquidGlassTabItem(
          label: 'Profilo',
          systemImage: 'person.crop.circle',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: _tab,
              children: [
                _homeTab(),
                const JobsEmployer(),
                const CandidatesEmployer(),
                const MessagesEmployer(),
                const ProfileEmployer(),
              ],
            ),
          ),
          if (isIOS)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _bottomNavIOS(),
            ),
        ],
      ),
      bottomNavigationBar: isIOS ? null : _bottomNav(),
    );
  }
}
