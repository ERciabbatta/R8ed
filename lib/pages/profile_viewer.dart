import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/profile_layout.dart';
import 'package:r8ed/pages/all_reviews.dart';
import 'package:r8ed/widgets/job_status.dart';
import 'package:r8ed/widgets/report_button.dart';
import 'package:url_launcher/url_launcher.dart';

/// Card con il numero di telefono (si tocca per chiamare).
class _PhoneCard extends StatelessWidget {
  final String phone;
  final String label;

  const _PhoneCard({required this.phone}) : label = 'Telefono';

  Future<void> _call(BuildContext context) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$cleaned');
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (!await launchUrl(uri)) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Impossibile avviare la chiamata')),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Impossibile avviare la chiamata')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProfileCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _call(context),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: kChip,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.phone_outlined, color: kNavy, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.montserrat(fontSize: 9, color: kGrey),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    phone,
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: kNavy,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.call_outlined, color: kGold, size: 20),
          ],
        ),
      ),
    );
  }
}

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
                final reviews = newestReviews(
                  (reviewsSnap.data?.docs ?? [])
                      .map((d) => {...d.data(), 'id': d.id}),
                );
                final scores = reviews
                    .map((r) => (r['rating'] ?? r['score']) as num?)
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
                final phone = firstText(employer, [
                  'company_phone',
                  'phone',
                  'phone_number',
                  'telefono',
                ]);
                final rating =
                    (employer['rating_average'] as num?)?.toDouble() ?? computed;
                final count =
                    (employer['reviews_count'] as num?)?.toInt() ?? reviews.length;
                final isOther =
                    FirebaseAuth.instance.currentUser?.uid != employerId;
                return ProfileLayout(
                  title: 'Profilo azienda',
                  name: company,
                  actions: isOther
                      ? [
                    ReportProfileAction(
                      targetType: 'employer',
                      targetId: employerId,
                    )
                  ]
                      : null,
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
                    if (phone.isNotEmpty) _PhoneCard(phone: phone),
                    _JobsSection(jobs: jobs),
                    _ReviewsSection(
                      reviews: reviews,
                      employerId: employerId,
                    ),
                    if (isOther)
                      LeaveReviewButton(
                        targetId: employerId,
                        targetType: 'employer',
                        targetName: company,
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
                      _isActive(job) ? const Color(0xFFDDF3E6) : kIconBg,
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
    return jobHasAvailableSlots(job);
  }
}

class _ReviewsSection extends StatelessWidget {
  final List<Map<String, dynamic>> reviews;
  final String employerId;
  const _ReviewsSection({
    required this.reviews,
    required this.employerId,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = newestReviews(reviews);
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileSectionHeader(
            title: 'Recensioni',
            action: sorted.isEmpty ? null : 'Vedi tutte',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AllReviewsPage(
                  targetId: employerId,
                  targetType: 'employer',
                  title: 'Recensioni azienda',
                  initialReviews: sorted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Text('Ancora nessuna recensione',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey))
          else
            ...sorted.take(3).map((review) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReviewTile(
                review: {
                  'rating': review['score'] ?? review['rating'],
                  'text': firstText(review, ['text', 'comment']),
                  'author':
                  firstText(review, ['author', 'reviewer_name']),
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
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db
                  .collection('reviews')
                  .where('worker_id', isEqualTo: workerId)
                  .snapshots(),
              builder: (context, reviewsSnap) {
                final first = firstText(user, ['first_name']);
                final last = firstText(user, ['last_name']);
                final name = '$first $last'.trim();
                final phone =
                firstText(user, ['phone', 'phone_number', 'telefono']);
                final cards = (cardsSnap.data?.docs ?? [])
                    .map((d) => d.data())
                    .where((card) => card['active'] != false)
                    .toList();
                final reviews = newestReviews(
                  (reviewsSnap.data?.docs ?? [])
                      .map((d) => {...d.data(), 'id': d.id}),
                );
                final fallbackReviews = _maps(user, 'reviews');
                final shownReviews =
                reviews.isEmpty ? fallbackReviews : reviews;
                final scores = reviews
                    .map((r) => (r['rating'] ?? r['score']) as num?)
                    .whereType<num>()
                    .map((r) => r.toDouble())
                    .toList();
                final computed = scores.isEmpty
                    ? (user['rating_average'] as num?)?.toDouble()
                    : scores.reduce((a, b) => a + b) / scores.length;
                final count = scores.isEmpty
                    ? (user['reviews_count'] as num?)?.toInt() ??
                    fallbackReviews.length
                    : scores.length;
                final isOther =
                    FirebaseAuth.instance.currentUser?.uid != workerId;
                return ProfileLayout(
                  title: 'Profilo worker',
                  name: name.isEmpty ? 'Worker' : name,
                  actions: isOther
                      ? [
                    ReportProfileAction(
                      targetType: 'worker',
                      targetId: workerId,
                    )
                  ]
                      : null,
                  subtitle: (user['roles'] is List)
                      ? (user['roles'] as List)
                      .map((e) => e.toString())
                      .join(' · ')
                      : null,
                  city: firstText(user, ['city']),
                  rating: computed,
                  reviewsCount: count,
                  tags: _strings(user, 'tags'),
                  sections: [
                    if (phone.isNotEmpty) _PhoneCard(phone: phone),
                    _ServiceCardsSection(
                      cards: cards,
                      workerName: name.isEmpty ? 'Worker' : name,
                    ),
                    _WorkerReviewsSection(
                      reviews: shownReviews,
                      workerId: workerId,
                    ),
                    if (isOther)
                      LeaveReviewButton(
                        targetId: workerId,
                        targetType: 'worker',
                        targetName: name.isEmpty ? 'Worker' : name,
                      ),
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
  final String workerName;

  const _ServiceCardsSection({
    required this.cards,
    required this.workerName,
  });

  @override
  Widget build(BuildContext context) {
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileSectionHeader(
            title: 'Competenze',
            action: cards.length > 3 ? 'Vedi tutte' : null,
            onActionTap: cards.length > 3
                ? () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _AllServiceCardsPage(
                  workerName: workerName,
                  cards: cards,
                ),
              ),
            )
                : null,
          ),
          const SizedBox(height: 12),
          if (cards.isEmpty)
            Text('Nessuna competenza pubblicata',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey))
          else
            ...cards.take(3).map(
                  (card) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ServiceCardTile(card: card),
              ),
            ),
        ],
      ),
    );
  }
}

class _AllServiceCardsPage extends StatelessWidget {
  final String workerName;
  final List<Map<String, dynamic>> cards;

  const _AllServiceCardsPage({
    required this.workerName,
    required this.cards,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        title: Text(
          'Schede di $workerName',
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 28),
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, index) => _ServiceCardTile(card: cards[index]),
      ),
    );
  }
}

class _ServiceCardTile extends StatelessWidget {
  final Map<String, dynamic> card;

  const _ServiceCardTile({required this.card});

  ({Color bg, Color fg}) _levelColors(String level) {
    switch (level) {
      case 'Pro':
        return (
        bg: const Color(0xFFE6E0FF),
        fg: const Color(0xFF5B3FB5),
        );
      case 'Elite':
        return (
        bg: const Color(0xFFF6E3A8),
        fg: const Color(0xFF8A6A12),
        );
      default:
        return (
        bg: const Color(0xFFDCEBFF),
        fg: const Color(0xFF2F5FA8),
        );
    }
  }

  String _price() {
    final amount = card['amount'];
    if (amount is! num) return '';
    final value = amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
    switch (card['rate_type']) {
      case 'Prestazione':
        return '€ $value / prestazione';
      case 'Budget':
        return '€ $value totale';
      default:
        return '€ $value / ora';
    }
  }

  @override
  Widget build(BuildContext context) {
    final description = firstText(card, ['description']);
    final portfolio = firstText(card, ['portfolio_url']);
    final rating = (card['rating_average'] as num?)?.toDouble();
    final reviews = (card['reviews_count'] as num?)?.toInt() ?? 0;
    final level = firstText(card, ['level']);
    final photoUrl = firstText(card, ['photo_url']);
    final levelColors = _levelColors(level);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: kNavy,
                  borderRadius: BorderRadius.circular(12),
                  image: photoUrl.isEmpty
                      ? null
                      : DecorationImage(
                    image: NetworkImage(photoUrl),
                    fit: BoxFit.cover,
                  ),
                ),
                child: photoUrl.isEmpty
                    ? const Icon(Icons.verified_outlined, color: kGold)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  firstText(card, ['name', 'title'], 'Competenza'),
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
                  ),
                ),
              ),
              if (level.isNotEmpty)
                pill('Livello $level', levelColors.bg, levelColors.fg),
            ],
          ),
          if (_price().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _price(),
              style: GoogleFonts.montserrat(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: kNavy,
              ),
            ),
          ],
          if (rating != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                profileStars(rating, 17),
                const SizedBox(width: 6),
                Text(
                  '${rating.toStringAsFixed(1)}${reviews > 0 ? ' ($reviews)' : ''}',
                  style: GoogleFonts.montserrat(fontSize: 11, color: kGrey),
                ),
              ],
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: GoogleFonts.montserrat(
                fontSize: 12,
                color: kNavy,
                height: 1.4,
              ),
            ),
          ],
          if (portfolio.isNotEmpty) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final uri = Uri.tryParse(portfolio);
                if (uri == null ||
                    !await launchUrl(uri,
                        mode: LaunchMode.externalApplication)) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Link portfolio non disponibile')),
                    );
                  }
                }
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Vedi portfolio'),
              style: TextButton.styleFrom(
                foregroundColor: kNavy,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WorkerReviewsSection extends StatelessWidget {
  final List<Map<String, dynamic>> reviews;
  final String workerId;
  const _WorkerReviewsSection({
    required this.reviews,
    required this.workerId,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = newestReviews(reviews);
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileSectionHeader(
            title: 'Recensioni',
            action: sorted.isEmpty ? null : 'Vedi tutte',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AllReviewsPage(
                  targetId: workerId,
                  targetType: 'worker',
                  title: 'Recensioni worker',
                  initialReviews: sorted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Text('Ancora nessuna recensione',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey))
          else
            ...sorted.take(3).map((review) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReviewTile(review: review),
            )),
        ],
      ),
    );
  }
}

class _ReviewDraft {
  final int score;
  final String text;

  const _ReviewDraft(this.score, this.text);
}

class _ReviewDialog extends StatefulWidget {
  final String targetName;

  const _ReviewDialog({required this.targetName});

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  final TextEditingController _controller = TextEditingController();
  int _score = 5;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Recensisci ${widget.targetName}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                    (index) => IconButton(
                  onPressed: () => setState(() => _score = index + 1),
                  icon: Icon(
                    index < _score
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: kGold,
                    size: 30,
                  ),
                ),
              ),
            ),
            TextField(
              controller: _controller,
              maxLength: 300,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Scrivi una recensione',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annulla'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context)
              .pop(_ReviewDraft(_score, _controller.text.trim())),
          child: const Text('Pubblica'),
        ),
      ],
    );
  }
}

class LeaveReviewButton extends StatelessWidget {
  final String targetId;
  final String targetType;
  final String targetName;

  const LeaveReviewButton({
    super.key,
    required this.targetId,
    required this.targetType,
    required this.targetName,
  });

  Future<void> _submit(int score, String text) async {
    final reviewer = FirebaseAuth.instance.currentUser;
    if (reviewer == null) return;
    var reviewerName = reviewer.displayName?.trim() ?? '';
    if (reviewerName.isEmpty) {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(reviewer.uid)
          .get();
      final data = snap.data() ?? <String, dynamic>{};
      reviewerName =
          '${firstText(data, ['first_name'])} ${firstText(data, ['last_name'])}'
              .trim();
    }
    if (reviewerName.isEmpty) reviewerName = 'Utente';

    final review = <String, dynamic>{
      'reviewer_user_id': reviewer.uid,
      'reviewer_name': reviewerName,
      'author': reviewerName,
      'target_user_id': targetId,
      'score': score,
      'rating': score,
      'text': text,
      'created_at': FieldValue.serverTimestamp(),
      if (targetType == 'employer') 'employer_id': targetId,
      if (targetType == 'worker') 'worker_id': targetId,
      if (targetType == 'employer_person') 'employer_person_id': targetId,
    };
    await FirebaseFirestore.instance.collection('reviews').add(review);
  }

  Future<void> _openDialog(BuildContext pageContext) async {
    final messenger = ScaffoldMessenger.of(pageContext);
    final draft = await showDialog<_ReviewDraft>(
      context: pageContext,
      builder: (_) => _ReviewDialog(targetName: targetName),
    );
    if (draft == null) return;

    try {
      await _submit(draft.score, draft.text);
      messenger.showSnackBar(
        const SnackBar(content: Text('Recensione pubblicata')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Errore: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProfileOutlinedButton(
      icon: Icons.rate_review_outlined,
      label: 'Lascia una recensione',
      onPressed: () => _openDialog(context),
    );
  }
}

/// Recensioni della PERSONA datore (max 3 + "Vedi tutte").
class _PersonReviewsSection extends StatelessWidget {
  final List<Map<String, dynamic>> reviews;
  final String employerId;
  const _PersonReviewsSection({
    required this.reviews,
    required this.employerId,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = newestReviews(reviews);
    return ProfileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProfileSectionHeader(
            title: 'Recensioni',
            action: sorted.isEmpty ? null : 'Vedi tutte',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AllReviewsPage(
                  targetId: employerId,
                  targetType: 'employer_person',
                  title: 'Recensioni datore',
                  initialReviews: sorted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Text('Ancora nessuna recensione',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey))
          else
            ...sorted.take(3).map((review) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReviewTile(
                review: {
                  'rating': review['score'] ?? review['rating'],
                  'text': firstText(review, ['text', 'comment']),
                  'author':
                  firstText(review, ['author', 'reviewer_name']),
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

/// Profilo PERSONALE del datore di lavoro (la persona, non l'azienda).
/// Legge users/{employerId} e, come integrazione, employers/{employerId}.
/// Mostra: nome e cognome separati, telefono, email, azienda, città,
/// recensioni (max 3 + "Vedi tutte"), il pulsante per lasciare una recensione
/// e il tasto rosso per segnalare il profilo.
class EmployerPersonViewer extends StatelessWidget {
  final String employerId;

  const EmployerPersonViewer({super.key, required this.employerId});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('users').doc(employerId).snapshots(),
      builder: (context, userSnap) {
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: db.collection('employers').doc(employerId).snapshots(),
          builder: (context, employerSnap) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db
                  .collection('reviews')
                  .where('employer_person_id', isEqualTo: employerId)
                  .snapshots(),
              builder: (context, reviewsSnap) {
                final user = userSnap.data?.data() ?? <String, dynamic>{};
                final employer =
                    employerSnap.data?.data() ?? <String, dynamic>{};

                String pick(List<String> keys) {
                  final fromUser = firstText(user, keys);
                  return fromUser.isNotEmpty
                      ? fromUser
                      : firstText(employer, keys);
                }

                final firstName = pick(['first_name']);
                final lastName = pick(['last_name']);
                final fullName = '$firstName $lastName'.trim();
                final displayName =
                fullName.isEmpty ? 'Datore di lavoro' : fullName;
                final phone = pick(['phone', 'phone_number', 'telefono']);
                final email = pick(['email']);
                final city = pick(['city']);
                final bio = firstText(user, ['bio', 'description']);
                final company = firstText(
                  employer,
                  ['company_name', 'business_name', 'company'],
                );

                final reviews = newestReviews(
                  (reviewsSnap.data?.docs ?? [])
                      .map((d) => {...d.data(), 'id': d.id}),
                );
                final scores = reviews
                    .map((r) => (r['rating'] ?? r['score']) as num?)
                    .whereType<num>()
                    .map((r) => r.toDouble())
                    .toList();
                final rating = scores.isEmpty
                    ? null
                    : scores.reduce((a, b) => a + b) / scores.length;
                final isOther =
                    FirebaseAuth.instance.currentUser?.uid != employerId;

                return ProfileLayout(
                  title: 'Profilo datore',
                  name: displayName,
                  actions: isOther
                      ? [
                    ReportProfileAction(
                      targetType: 'employer_person',
                      targetId: employerId,
                    )
                  ]
                      : null,
                  subtitle: company.isEmpty ? 'Datore di lavoro' : company,
                  city: city,
                  rating: rating,
                  reviewsCount: scores.length,
                  tags: const [],
                  sections: [
                    ProfileCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const ProfileSectionHeader(title: 'Informazioni'),
                          const SizedBox(height: 12),
                          _personRow(Icons.person_outline_rounded, 'Nome',
                              firstName),
                          _personRow(Icons.person_outline_rounded, 'Cognome',
                              lastName),
                          _personRow(
                              Icons.phone_outlined, 'Telefono', phone),
                          _personRow(Icons.email_outlined, 'Email', email),
                          if (company.isNotEmpty)
                            _personRow(
                                Icons.business_outlined, 'Azienda', company),
                          if (city.isNotEmpty)
                            _personRow(Icons.place_outlined, 'Città', city),
                        ],
                      ),
                    ),
                    if (bio.isNotEmpty)
                      ProfileCard(
                        child: Text(
                          bio,
                          style: GoogleFonts.montserrat(
                              fontSize: 13, color: kNavy, height: 1.45),
                        ),
                      ),
                    // Solo recensioni del datore (non quelle dell'azienda)
                    _PersonReviewsSection(
                      reviews: reviews,
                      employerId: employerId,
                    ),
                    if (isOther)
                      LeaveReviewButton(
                        targetId: employerId,
                        targetType: 'employer_person',
                        targetName: displayName,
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

  Widget _personRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: kGold, size: 20),
          const SizedBox(width: 10),
          Text('$label: ',
              style: GoogleFonts.montserrat(fontSize: 12, color: kGrey)),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: GoogleFonts.montserrat(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: kNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}