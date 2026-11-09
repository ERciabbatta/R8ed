import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ppsv/pages/employer/employer_ui.dart';
import 'package:ppsv/pages/employer/profile_layout.dart';

class EmployerProfileViewer extends StatelessWidget {
  final String employerId;

  const EmployerProfileViewer({super.key, required this.employerId});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('employers').doc(employerId).snapshots(),
      builder: (context, employerSnap) {
        final employer = employerSnap.data?.data() ?? <String, dynamic>{};
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db
              .collection('jobs')
              .where('employer_id', isEqualTo: employerId)
              .snapshots(),
          builder: (context, jobsSnap) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db
                  .collection('reviews')
                  .where('employer_id', isEqualTo: employerId)
                  .snapshots(),
              builder: (context, reviewsSnap) {
                final jobs = (jobsSnap.data?.docs ?? [])
                    .map((d) => {...d.data(), 'id': d.id})
                    .toList()
                  ..sort(byNewest);
                final reviews =
                    (reviewsSnap.data?.docs ?? []).map((d) => d.data()).toList();
                final scores = reviews
                    .map((r) => (r['score'] ?? r['rating']) as num?)
                    .whereType<num>()
                    .map((r) => r.toDouble())
                    .toList();
                final computed = scores.isEmpty
                    ? null
                    : scores.reduce((a, b) => a + b) / scores.length;
                final company = firstText(
                  employer,
                  ['company_name', 'business_name', 'company', 'name'],
                  'Azienda',
                );
                final rating =
                    (employer['rating_average'] as num?)?.toDouble() ?? computed;
                final count =
                    (employer['reviews_count'] as num?)?.toInt() ?? reviews.length;
                return ProfileLayout(
                  title: 'Profilo azienda',
                  name: company,
                  subtitle: firstText(employer, ['vat_number']).isEmpty
                      ? 'Azienda'
                      : 'P.IVA ${firstText(employer, ['vat_number'])}',
                  city: firstText(employer, ['city']),
                  rating: rating,
                  reviewsCount: count,
                  tags: [
                    'Trust score ${((employer['trust_score'] as num?) ?? 0).clamp(0, 100).toInt()}/100',
                  ],
                  sections: [
                    _JobsSection(jobs: jobs),
                    _ReviewsSection(reviews: reviews),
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

class _JobsSection extends StatelessWidget {
  final List<Map<String, dynamic>> jobs;
  const _JobsSection({required this.jobs});

  @override
  Widget build(BuildContext context) {
    final shown = jobs.take(6).toList();
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ProfileSectionHeader(title: 'Job pubblicati'),
          const SizedBox(height: 12),
          if (shown.isEmpty)
            Text('Nessun job pubblicato',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey))
          else
            ...shown.map(
              (job) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    const Icon(Icons.work_outline_rounded, color: kGold),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        firstText(job, ['title', 'role'], 'Job'),
                        style: GoogleFonts.montserrat(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: kNavy,
                        ),
                      ),
                    ),
                    pill(
                      _isActive(job) ? 'Attivo' : 'Passato',
                      _isActive(job)
                          ? const Color(0xFFDDF3E6)
                          : kIconBg,
                      _isActive(job) ? kGreen : kGrey,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  bool _isActive(Map<String, dynamic> job) {
    final status = norm(job['status']);
    return status.isEmpty ||
        status == 'open' ||
        status == 'aperto' ||
        status == 'matched' ||
        status == 'assegnato' ||
        status == 'in corso' ||
        status == 'in_progress';
  }
}

class _ReviewsSection extends StatelessWidget {
  final List<Map<String, dynamic>> reviews;
  const _ReviewsSection({required this.reviews});

  @override
  Widget build(BuildContext context) {
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ProfileSectionHeader(title: 'Recensioni'),
          const SizedBox(height: 12),
          if (reviews.isEmpty)
            Text('Ancora nessuna recensione',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey))
          else
            ...reviews.take(3).map((review) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ReviewTile(
                    review: {
                      'rating': review['score'] ?? review['rating'],
                      'text': firstText(review, ['text', 'comment']),
                      'author': firstText(review, ['author', 'reviewer_name']),
                      'place': firstText(review, ['place']),
                      'date': review['date'] ?? review['created_at'],
                    },
                  ),
                )),
        ],
      ),
    );
  }
}

class WorkerProfileViewer extends StatelessWidget {
  final String workerId;

  const WorkerProfileViewer({super.key, required this.workerId});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('users').doc(workerId).snapshots(),
      builder: (context, userSnap) {
        final user = userSnap.data?.data() ?? <String, dynamic>{};
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db
              .collection('service_cards')
              .where('worker_id', isEqualTo: workerId)
              .snapshots(),
          builder: (context, cardsSnap) {
            final first = firstText(user, ['first_name']);
            final last = firstText(user, ['last_name']);
            final name = '$first $last'.trim();
            final cards = (cardsSnap.data?.docs ?? [])
                .map((d) => d.data())
                .where((card) => card['active'] != false)
                .toList();
            return ProfileLayout(
              title: 'Profilo worker',
              name: name.isEmpty ? 'Worker' : name,
              subtitle: (user['roles'] is List)
                  ? (user['roles'] as List).map((e) => e.toString()).join(' · ')
                  : null,
              city: firstText(user, ['city']),
              rating: (user['rating_average'] as num?)?.toDouble(),
              reviewsCount: (user['reviews_count'] as num?)?.toInt() ?? 0,
              tags: _strings(user, 'tags'),
              sections: [
                _ServiceCardsSection(cards: cards),
                _WorkerReviewsSection(reviews: _maps(user, 'reviews')),
                if (firstText(user, ['bio', 'description']).isNotEmpty)
                  ProfileCard(
                    child: Text(
                      firstText(user, ['bio', 'description']),
                      style: GoogleFonts.montserrat(
                          fontSize: 13, color: kNavy, height: 1.45),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  static List<String> _strings(Map<String, dynamic> data, String key) {
    final raw = data[key];
    return raw is List
        ? raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : [];
  }

  static List<Map<String, dynamic>> _maps(
      Map<String, dynamic> data, String key) {
    final raw = data[key];
    return raw is List
        ? raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : [];
  }
}

class _ServiceCardsSection extends StatelessWidget {
  final List<Map<String, dynamic>> cards;
  const _ServiceCardsSection({required this.cards});

  @override
  Widget build(BuildContext context) {
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ProfileSectionHeader(title: 'Competenze'),
          const SizedBox(height: 12),
          if (cards.isEmpty)
            Text('Nessuna competenza pubblicata',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey))
          else
            ...cards.take(6).map((card) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_outlined, color: kGold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          firstText(card, ['name', 'title'], 'Competenza'),
                          style: GoogleFonts.montserrat(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: kNavy),
                        ),
                      ),
                      if (firstText(card, ['level']).isNotEmpty)
                        Text('Livello ${firstText(card, ['level'])}',
                            style: GoogleFonts.montserrat(
                                fontSize: 11, color: kGrey)),
                    ],
                  ),
                )),
        ],
      ),
    );
  }
}

class _WorkerReviewsSection extends StatelessWidget {
  final List<Map<String, dynamic>> reviews;
  const _WorkerReviewsSection({required this.reviews});

  @override
  Widget build(BuildContext context) {
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ProfileSectionHeader(title: 'Recensioni'),
          const SizedBox(height: 12),
          if (reviews.isEmpty)
            Text('Ancora nessuna recensione',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey))
          else
            ...reviews.take(3).map((review) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ReviewTile(review: review),
                )),
        ],
      ),
    );
  }
}
