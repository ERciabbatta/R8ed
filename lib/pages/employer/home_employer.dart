import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/activity.dart';
import 'package:r8ed/pages/employer/candidates.dart';
import 'package:r8ed/pages/employer/employer_jobs.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/engagements.dart';
import 'package:r8ed/pages/employer/messages_employer.dart';
import 'package:r8ed/pages/employer/profile_employer.dart';
import 'package:r8ed/widgets/push_service.dart';
import 'package:r8ed/widgets/job_status.dart';

class HomeEmployer extends StatefulWidget {
  const HomeEmployer({super.key});

  @override
  State<HomeEmployer> createState() => _HomeEmployerState();
}

class _HomeEmployerState extends State<HomeEmployer> {
  int _tab = 0;

  late final String _uid;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _userS;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _employerS;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _jobsS;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _matchesS;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _engagementsS;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _activityS;

  static const _gold = Color(0xFFE6B84E);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) PushService.init();
    });
    _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final db = FirebaseFirestore.instance;
    _userS = db.collection('users').doc(_uid).snapshots();
    _employerS = db.collection('employers').doc(_uid).snapshots();
    _jobsS =
        db.collection('jobs').where('employer_id', isEqualTo: _uid).snapshots();
    _matchesS = db
        .collection('job_matches')
        .where('employer_id', isEqualTo: _uid)
        .snapshots();
    _engagementsS = db
        .collection('engagements')
        .where('employer_id', isEqualTo: _uid)
        .snapshots();
    _activityS = db
        .collection('notifications')
        .where('user_id', isEqualTo: _uid)
        .snapshots();
  }

  bool _isOpenJob(Map<String, dynamic> j) {
    return jobHasAvailableSlots(j);
  }

  bool _isActiveEngagement(Map<String, dynamic> e) {
    final s = norm(e['status']);
    return s != 'completed' && s != 'cancelled' && s != 'closed';
  }

  String _initials(Map<String, dynamic> data) {
    final first = (data['first_name'] as String?)?.trim() ?? '';
    final last = (data['last_name'] as String?)?.trim() ?? '';
    final a = first.isEmpty ? '' : first[0];
    final b = last.isEmpty ? '' : last[0];
    final value = '$a$b'.toUpperCase();
    return value.isEmpty ? '?' : value;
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
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EngagementsEmployer()),
    );
  }

  void _openActivity() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ActivityEmployer()),
    );
  }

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
                      color: kGold, size: 28),
                  const SizedBox(width: 10),
                  Text(
                    'Trust score',
                    style: GoogleFonts.montserrat(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: kNavy,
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
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: kNavy,
                      height: 1,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '/ 100',
                      style:
                      GoogleFonts.montserrat(fontSize: 14, color: kGrey),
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
                  backgroundColor: kIconBg,
                  color: kGold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                score == null
                    ? 'Il punteggio non è ancora stato calcolato.'
                    : 'Indica quanto è affidabile la tua azienda su R8ed. Il punteggio viene assegnato e aggiornato dalla piattaforma: non puoi modificarlo manualmente.',
                style: GoogleFonts.montserrat(
                  fontSize: 13,
                  color: kGrey,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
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
          TextSpan(text: '8', style: base.copyWith(color: _gold)),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  Widget _header(Map<String, dynamic> data) {
    final name = (data['first_name'] as String?)?.trim() ?? '';
    return Container(
      width: double.infinity,
      color: kNavy,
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
                Text(
                  'Area Datore',
                  style: GoogleFonts.montserrat(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => setState(() => _tab = 4),
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: kGold,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      _initials(data),
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: kNavy,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              name.isEmpty ? 'Ciao,' : 'Ciao $name,',
              style: GoogleFonts.montserrat(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'ecco la situazione della tua azienda oggi.',
              style: GoogleFonts.montserrat(fontSize: 12, color: kMuted),
            ),
          ],
        ),
      ),
    );
  }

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
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 20,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: kGold, size: 30),
              const SizedBox(height: 12),
              Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    value == null ? '–' : '${value.toInt()}',
                    style: GoogleFonts.montserrat(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: kNavy,
                      height: 1.1,
                    ),
                  ),
                  Icon(
                    info
                        ? Icons.info_outline_rounded
                        : Icons.chevron_right_rounded,
                    color: kNavy,
                    size: info ? 20 : 22,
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
              icon: Icons.work_rounded,
              label: 'Job aperti',
              value: openJobs,
              onTap: () => setState(() => _tab = 1),
            ),
            const SizedBox(width: 14),
            _statCard(
              icon: Icons.groups_rounded,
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
              icon: Icons.handshake_rounded,
              label: 'Ingaggi in corso',
              value: active,
              onTap: _openEngagements,
            ),
            const SizedBox(width: 14),
            _statCard(
              icon: Icons.verified_user_rounded,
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

  Widget _activity(List<Map<String, dynamic>> items) {
    final sorted = [...items]..sort(byNewest);
    final shown = sorted.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Attività recenti',
                style: GoogleFonts.montserrat(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: kNavy,
                ),
              ),
            ),
            GestureDetector(
              onTap: _openActivity,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Text(
                    'Vedi tutte',
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: kNavy,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: kNavy, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'Nessuna attività recente',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey),
              ),
            ),
          )
        else
          ...shown.expand(
                (item) => [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: activityRow(item),
              ),
              if (item != shown.last) const Divider(height: 1, color: kLine),
            ],
          ),
      ],
    );
  }

  Widget _homeTab() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userS,
      builder: (context, userSnap) {
        final user = userSnap.data?.data() ?? <String, dynamic>{};
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _employerS,
          builder: (context, empSnap) {
            final trust =
                (empSnap.data?.data()?['trust_score'] as num?)?.clamp(0, 100) ??
                    0;
            return _qs(_jobsS, (jobs) {
              return _qs(_matchesS, (matches) {
                return _qs(_engagementsS, (engagements) {
                  return _qs(_activityS, (activity) {
                    return SingleChildScrollView(
                      child: Column(
                        children: [
                          _header(user),
                          Transform.translate(
                            offset: const Offset(0, -50),
                            child: Padding(
                              padding:
                              const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                children: [
                                  _stats(
                                    openJobs: jobs?.where(_isOpenJob).length,
                                    proposed: matches?.length,
                                    active: engagements
                                        ?.where(_isActiveEngagement)
                                        .length,
                                    trust: trust,
                                  ),
                                  const SizedBox(height: 22),
                                  _activity(activity ?? []),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  });
                });
              });
            });
          },
        );
      },
    );
  }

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
              Icon(icon, size: 24, color: selected ? kGold : kGrey),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: GoogleFonts.montserrat(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: selected ? kGold : kGrey,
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
        color: Colors.white,
        border: Border(top: BorderSide(color: kLine)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: IndexedStack(
        index: _tab,
        children: [
          _homeTab(),
          const JobsEmployer(),
          const CandidatesEmployer(),
          const MessagesEmployer(),
          const ProfileEmployer(),
        ],
      ),
      bottomNavigationBar: _bottomNav(),
    );
  }
}