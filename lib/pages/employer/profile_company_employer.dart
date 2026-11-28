import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/engagements.dart';
import 'package:r8ed/pages/employer/jobs_employer.dart';
import 'package:r8ed/pages/employer/profile_layout.dart';
import 'package:r8ed/pages/all_reviews.dart';
import 'package:r8ed/widgets/job_status.dart';

class ProfileCompanyEmployer extends StatefulWidget {
  const ProfileCompanyEmployer({super.key});

  @override
  State<ProfileCompanyEmployer> createState() =>
      _ProfileCompanyEmployerState();
}

class _ProfileCompanyEmployerState extends State<ProfileCompanyEmployer> {
  late final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _empS =
  FirebaseFirestore.instance.collection('employers').doc(_uid).snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _jobsS =
  FirebaseFirestore.instance
      .collection('jobs')
      .where('employer_id', isEqualTo: _uid)
      .orderBy('created_at', descending: true)
      .limit(4)
      .snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _reviewsS =
  FirebaseFirestore.instance
      .collection('reviews')
      .where('employer_id', isEqualTo: _uid)
      .orderBy('created_at', descending: true)
      .limit(5)
      .snapshots();

  bool _isOpen(Map<String, dynamic> j) {
    return jobHasAvailableSlots(j);
  }

  Map<String, dynamic> _review(Map<String, dynamic> r) =>
      normalizeReview(r);

  Future<void> _refresh() async {
    final db = FirebaseFirestore.instance;
    await Future.wait([
      db.collection('employers').doc(_uid)
          .get(const GetOptions(source: Source.server)),
      db.collection('jobs').where('employer_id', isEqualTo: _uid)
          .orderBy('created_at', descending: true).limit(4)
          .get(const GetOptions(source: Source.server)),
      db.collection('reviews').where('employer_id', isEqualTo: _uid)
          .orderBy('created_at', descending: true).limit(5)
          .get(const GetOptions(source: Source.server)),
    ]);
  }

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.montserrat(fontSize: 13, color: kGrey),
        ),
      ),
    );
  }

  Widget _contactSection(String phone) {
    return ProfileCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: kChip,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.phone_outlined, color: kNavy, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Telefono',
                  style: GoogleFonts.montserrat(fontSize: 13, color: kGrey),
                ),
                const SizedBox(height: 2),
                Text(
                  phone,
                  style: GoogleFonts.montserrat(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _jobCard(Map<String, dynamic> job) {
    final open = _isOpen(job);
    final title = firstText(job, ['title', 'role'], 'Job');
    final detail = [
      firstText(job, ['role']),
      firstText(job, ['city']),
    ].where((e) => e.isNotEmpty && e != title).join(' · ');
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: profileTileDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.montserrat(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: kNavy,
              ),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.montserrat(fontSize: 14, color: kNavy),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: open ? kGreenSoft : kChip,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: open ? kGreen : kGrey,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    open ? 'Aperto' : 'Chiuso',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      color: open ? kNavy : kGrey,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _jobsSection(List<Map<String, dynamic>> jobs) {
    final shown = ([...jobs]..sort(byNewest)).take(4).toList();
    final rows = <Widget>[];
    for (var i = 0; i < shown.length; i += 2) {
      rows.add(
        Row(
          children: [
            _jobCard(shown[i]),
            const SizedBox(width: 12),
            i + 1 < shown.length
                ? _jobCard(shown[i + 1])
                : const Expanded(child: SizedBox()),
          ],
        ),
      );
      if (i + 2 < shown.length) rows.add(const SizedBox(height: 12));
    }
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileSectionHeader(
            title: 'I miei job',
            action: 'Vedi tutti',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const JobsEmployer(showBack: true)),
            ),
          ),
          const SizedBox(height: 14),
          if (shown.isEmpty) _emptyText('Nessun job pubblicato') else ...rows,
        ],
      ),
    );
  }

  Widget _reviewsSection(List<Map<String, dynamic>> reviews) {
    final sorted = [...reviews]..sort((a, b) {
      final ra = (a['rating'] as num?) ?? 0;
      final rb = (b['rating'] as num?) ?? 0;
      final c = rb.compareTo(ra);
      return c != 0 ? c : byNewest(a, b, 'date');
    });
    final shown = sorted.take(3).toList();
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileSectionHeader(
            title: 'Le migliori recensioni',
            action: 'Vedi tutte',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AllReviewsPage(
                  targetId: _uid,
                  targetType: 'employer',
                  title: 'Tutte le recensioni',
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (shown.isEmpty)
            _emptyText('Ancora nessuna recensione')
          else
            ...shown.expand((r) => [
              ReviewTile(review: r),
              if (r != shown.last) const SizedBox(height: 10),
            ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _empS,
      builder: (context, empSnap) {
        final emp = empSnap.data?.data() ?? <String, dynamic>{};
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _jobsS,
          builder: (context, jobsSnap) {
            final jobs =
            (jobsSnap.data?.docs ?? []).map((d) => d.data()).toList();
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _reviewsS,
              builder: (context, revSnap) {
                final reviews = (revSnap.data?.docs ?? [])
                    .map((d) => _review(d.data()))
                    .where((review) => review['moderation_status'] != 'hidden')
                    .toList();

                final scores = reviews
                    .map((r) => (r['rating'] as num?)?.toDouble())
                    .whereType<double>()
                    .toList();
                final computed = scores.isEmpty
                    ? null
                    : scores.reduce((a, b) => a + b) / scores.length;
                final rating =
                    (emp['rating_average'] as num?)?.toDouble() ?? computed;
                final count =
                    (emp['reviews_count'] as num?)?.toInt() ?? reviews.length;

                final company = firstText(
                    emp, ['company_name', 'business_name', 'company', 'name']);
                final trust = (emp['trust_score'] as num?)?.clamp(0, 100) ?? 0;

                final phone = firstText(emp, [
                  'company_phone',
                  'phone',
                  'phone_number',
                  'telefono',
                ]);

                return ProfileLayout(
                  onRefresh: _refresh,
                  title: 'Profilo azienda',
                  name: company,
                  subtitle: firstText(emp, ['vat_number']).isEmpty
                      ? 'Azienda'
                      : 'P.IVA ${firstText(emp, ['vat_number'])}',
                  city: firstText(emp, ['city']),
                  rating: rating,
                  reviewsCount: count,
                  tags: [
                    'Trust score ${trust.toInt()}/100',
                  ],
                  sections: [
                    if (phone.isNotEmpty) _contactSection(phone),
                    _jobsSection(jobs),
                    _reviewsSection(reviews),
                    ProfileOutlinedButton(
                      icon: Icons.handshake_outlined,
                      label: 'Vedi Ingaggi',
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const EngagementsEmployer()),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}
