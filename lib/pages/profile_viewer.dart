import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/all_reviews.dart';
import 'package:r8ed/widgets/job_status.dart';
import 'package:r8ed/widgets/report_button.dart';
import 'package:r8ed/widgets/app_feedback.dart';
import 'package:url_launcher/url_launcher.dart';

const _bg = Color(0xFFEFF2F9);
const _navy = Color(0xFF0B1A3A);
const _gold = Color(0xFFFFB800);
const _goldDark = Color(0xFF7A5C00);
const _goldSoft = Color(0xFFF6E3A8);
const _grey = Color(0xFF6B7385);
const _muted = Color(0xFFB4BED3);
const _border = Color(0xFF9AA0B5);
const _chip = Color(0xFFE3E6EE);
const _greenSoft = Color(0xFFD8F0E2);

const _monthNames = [
  'Gen',
  'Feb',
  'Mar',
  'Apr',
  'Mag',
  'Giu',
  'Lug',
  'Ago',
  'Set',
  'Ott',
  'Nov',
  'Dic',
];

String _formatDate(dynamic v) {
  if (v is! Timestamp) return '';
  final d = v.toDate();
  final base = '${d.day} ${_monthNames[d.month - 1]}';
  return d.year == DateTime.now().year ? base : '$base ${d.year}';
}

Widget _stars(double rating, double size) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(5, (i) {
      final value = rating - i;
      final icon = value >= 0.75
          ? Icons.star_rounded
          : value >= 0.25
          ? Icons.star_half_rounded
          : Icons.star_outline_rounded;
      return Icon(icon, color: _gold, size: size);
    }),
  );
}

Widget _pill(String text, Color bg, Color fg) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: GoogleFonts.montserrat(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: fg,
      ),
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

BoxDecoration _tileDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: _border, width: 1.2),
  );
}

Widget _sectionHeader(
  String title, {
  String? action,
  VoidCallback? onActionTap,
}) {
  return Row(
    children: [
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
          onTap: onActionTap,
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
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Center(
      child: Text(
        text,
        style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
      ),
    ),
  );
}

Widget _outlinedAction({
  required IconData icon,
  required String label,
  required VoidCallback onPressed,
}) {
  return SizedBox(
    width: double.infinity,
    height: 56,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: _navy, size: 22),
      label: Text(
        label,
        style: GoogleFonts.montserrat(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: _navy,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(color: _navy, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
    ),
  );
}

Map<String, dynamic> _normalizeReview(Map<String, dynamic> review) {
  return {
    'rating': review['score'] ?? review['rating'],
    'text': firstText(review, ['text', 'comment']),
    'author': firstText(review, ['author', 'reviewer_name']),
    'place': firstText(review, ['place']),
    'date': review['date'] ?? review['created_at'],
  };
}

Widget _reviewCard(Map<String, dynamic> raw) {
  final review = _normalizeReview(raw);
  final rating = (review['rating'] as num?)?.toDouble() ?? 0;
  final by = [
    review['author']?.toString() ?? '',
    review['place']?.toString() ?? '',
    _formatDate(review['date']),
  ].where((e) => e.isNotEmpty).join(' · ');
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: _tileDecoration(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stars(rating, 20),
        if ((review['text'] as String).isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            '“${review['text']}”',
            style: GoogleFonts.montserrat(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              height: 1.4,
              color: _navy,
            ),
          ),
        ],
        if (by.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(by, style: GoogleFonts.montserrat(fontSize: 13, color: _grey)),
        ],
      ],
    ),
  );
}

class _ProfilePage extends StatelessWidget {
  final String title;
  final String name;
  final String? subtitle;
  final String city;
  final double? rating;
  final int reviewsCount;
  final List<String> tags;
  final String photoUrl;
  final List<Widget>? actions;
  final List<Widget> sections;
  final Future<void> Function() onRefresh;

  const _ProfilePage({
    required this.title,
    required this.name,
    required this.subtitle,
    required this.city,
    required this.rating,
    required this.reviewsCount,
    required this.tags,
    required this.sections,
    required this.onRefresh,
    this.photoUrl = '',
    this.actions,
  });

  Widget _topBar(BuildContext context) {
    return Container(
      width: double.infinity,
      color: _navy,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(
                Icons.chevron_left_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            if (actions != null && actions!.isNotEmpty)
              ...actions!
            else
              const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  Widget _avatar() {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final initials = words.take(2).map((w) => w[0]).join().toUpperCase();
    final hasPhoto = photoUrl.isNotEmpty;
    return SizedBox(
      width: 76,
      height: 76,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 76,
            height: 76,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _navy,
              shape: BoxShape.circle,
              image: hasPhoto
                  ? DecorationImage(
                      image: ResizeImage(
                        NetworkImage(photoUrl),
                        width: 152,
                        height: 152,
                      ),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: hasPhoto
                ? null
                : Text(
                    initials.isEmpty ? '?' : initials,
                    style: GoogleFonts.montserrat(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: _gold,
                    ),
                  ),
          ),
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _gold,
                shape: BoxShape.circle,
                border: Border.all(color: _navy, width: 2),
              ),
              child: const Icon(Icons.star_rounded, color: _navy, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _identityCard() {
    final sub = subtitle?.trim() ?? '';
    return _card(
      child: Column(
        children: [
          Row(
            children: [
              _avatar(),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.montserrat(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: GoogleFonts.montserrat(
                          fontSize: 15,
                          color: _navy,
                        ),
                      ),
                    ],
                    if (city.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: _navy,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              city,
                              style: GoogleFonts.montserrat(
                                fontSize: 14,
                                color: _navy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                rating == null ? '–' : rating!.toStringAsFixed(1),
                style: GoogleFonts.montserrat(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                  height: 1.1,
                ),
              ),
              const SizedBox(width: 10),
              _stars(rating ?? 0, 28),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            reviewsCount == 0
                ? 'Ancora nessuna recensione'
                : 'Basata su $reviewsCount recensioni',
            style: GoogleFonts.montserrat(fontSize: 14, color: _grey),
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: tags
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _chip,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        tag,
                        style: GoogleFonts.montserrat(
                          fontSize: 14,
                          color: _navy,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: RefreshIndicator(
        color: _gold,
        onRefresh: onRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              _topBar(context),
              Stack(
                children: [
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 130,
                    child: ColoredBox(color: _navy),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(
                      children: [
                        _identityCard(),
                        for (final s in sections) ...[
                          const SizedBox(height: 18),
                          s,
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhoneCard extends StatelessWidget {
  final String phone;

  const _PhoneCard({required this.phone});

  Future<void> _call(BuildContext context) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$cleaned');
    try {
      if (!await launchUrl(uri)) {
        showAppFeedback(
          context,
          'Non è stato possibile avviare la chiamata.',
          tone: AppFeedbackTone.error,
        );
      }
    } catch (_) {
      showAppFeedback(
        context,
        'Non è stato possibile avviare la chiamata.',
        tone: AppFeedbackTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _call(context),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: _chip,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.phone_rounded, color: _navy, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Telefono',
                    style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    phone,
                    style: GoogleFonts.montserrat(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: _gold,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.call_rounded, color: _navy, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  final List<Map<String, dynamic>> reviews;
  final String targetId;
  final String targetType;
  final String pageTitle;

  const _ReviewsSection({
    required this.reviews,
    required this.targetId,
    required this.targetType,
    required this.pageTitle,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = newestReviews(reviews);
    final shown = sorted.take(3).toList();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'Recensioni',
            action: sorted.isEmpty ? null : 'Vedi tutte',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AllReviewsPage(
                  targetId: targetId,
                  targetType: targetType,
                  title: pageTitle,
                  initialReviews: sorted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (shown.isEmpty)
            _emptyText('Ancora nessuna recensione')
          else
            for (var i = 0; i < shown.length; i++) ...[
              _reviewCard(shown[i]),
              if (i != shown.length - 1) const SizedBox(height: 10),
            ],
        ],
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
              .orderBy('created_at', descending: true)
              .limit(6)
              .snapshots(),
          builder: (context, jobsSnap) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db
                  .collection('reviews')
                  .where('employer_id', isEqualTo: employerId)
                  .orderBy('created_at', descending: true)
                  .limit(5)
                  .snapshots(),
              builder: (context, reviewsSnap) {
                final jobs =
                    (jobsSnap.data?.docs ?? [])
                        .map((d) => {...d.data(), 'id': d.id})
                        .where(jobHasAvailableSlots)
                        .toList()
                      ..sort(byNewest);
                final reviews = newestReviews(
                  (reviewsSnap.data?.docs ?? []).map(
                    (d) => {...d.data(), 'id': d.id},
                  ),
                );
                final scores = reviews
                    .map((r) => (r['rating'] ?? r['score']) as num?)
                    .whereType<num>()
                    .map((r) => r.toDouble())
                    .toList();
                final computed = scores.isEmpty
                    ? null
                    : scores.reduce((a, b) => a + b) / scores.length;
                final company = firstText(employer, [
                  'company_name',
                  'business_name',
                  'company',
                  'name',
                ], 'Azienda');
                final phone = firstText(employer, [
                  'company_phone',
                  'phone',
                  'phone_number',
                  'telefono',
                ]);
                final rating =
                    (employer['rating_average'] as num?)?.toDouble() ??
                    computed;
                final count =
                    (employer['reviews_count'] as num?)?.toInt() ??
                    reviews.length;
                final isOther =
                    FirebaseAuth.instance.currentUser?.uid != employerId;
                final publicDocuments =
                    (employer['public_documents'] as Map<String, dynamic>?) ??
                    <String, dynamic>{};
                return _ProfilePage(
                  onRefresh: () async {
                    await Future.wait([
                      db
                          .collection('employers')
                          .doc(employerId)
                          .get(const GetOptions(source: Source.server)),
                      db
                          .collection('jobs')
                          .where('employer_id', isEqualTo: employerId)
                          .orderBy('created_at', descending: true)
                          .limit(6)
                          .get(const GetOptions(source: Source.server)),
                      db
                          .collection('reviews')
                          .where('employer_id', isEqualTo: employerId)
                          .orderBy('created_at', descending: true)
                          .limit(5)
                          .get(const GetOptions(source: Source.server)),
                    ]);
                  },
                  title: 'Profilo azienda',
                  name: company,
                  actions: isOther
                      ? [
                          ReportProfileAction(
                            targetType: 'employer',
                            targetId: employerId,
                          ),
                        ]
                      : null,
                  subtitle: firstText(employer, ['vat_number']).isEmpty
                      ? 'Azienda'
                      : 'P.IVA ${firstText(employer, ['vat_number'])}',
                  city: firstText(employer, ['city']),
                  rating: rating,
                  reviewsCount: count,
                  photoUrl: firstText(employer, ['photo_url', 'logo_url']),
                  tags: [
                    'Trust score ${((employer['trust_score'] as num?) ?? 0).clamp(0, 100).toInt()}/100',
                  ],
                  sections: [
                    if (phone.isNotEmpty) _PhoneCard(phone: phone),
                    _PublicDocumentsSection(
                      documents: publicDocuments,
                      isWorker: false,
                    ),
                    _JobsSection(jobs: jobs),
                    _ReviewsSection(
                      reviews: reviews,
                      targetId: employerId,
                      targetType: 'employer',
                      pageTitle: 'Recensioni azienda',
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

class _PublicDocumentsSection extends StatelessWidget {
  const _PublicDocumentsSection({
    required this.documents,
    required this.isWorker,
  });

  final Map<String, dynamic> documents;
  final bool isWorker;

  @override
  Widget build(BuildContext context) {
    final labels = isWorker
        ? const {'curriculum': 'Curriculum', 'certifications': 'Certificazioni'}
        : const {
            'company_registration': 'Visura o documento aziendale',
            'certifications': 'Certificazioni aziendali',
          };
    final entries = labels.entries
        .map((entry) => (entry.value, documents[entry.key]))
        .where((entry) => entry.$2 is String && (entry.$2 as String).isNotEmpty)
        .toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Documenti'),
          const SizedBox(height: 8),
          for (var i = 0; i < entries.length; i++) ...[
            _PublicDocumentLink(
              title: entries[i].$1,
              url: entries[i].$2 as String,
            ),
            if (i != entries.length - 1)
              const Divider(height: 1, color: _border),
          ],
        ],
      ),
    );
  }
}

class _PublicDocumentLink extends StatelessWidget {
  const _PublicDocumentLink({required this.title, required this.url});

  final String title;
  final String url;

  bool get _isAllowedLink {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return false;
    const hosts = [
      'drive.google.com',
      'docs.google.com',
      'drive.usercontent.google.com',
      'goo.gl',
      'forms.gle',
    ];
    return hosts.any((host) => uri.host == host || uri.host.endsWith('.$host'));
  }

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(url);
    if (!_isAllowedLink ||
        uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        showAppFeedback(
          context,
          'Non è stato possibile aprire il documento.',
          tone: AppFeedbackTone.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAllowedLink) return const SizedBox.shrink();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.description_outlined, color: _navy),
      title: Text(
        title,
        style: GoogleFonts.montserrat(
          color: _navy,
          fontWeight: FontWeight.w700,
          fontSize: 14,
        ),
      ),
      trailing: const Icon(Icons.open_in_new_rounded, color: _grey, size: 20),
      onTap: () => _open(context),
    );
  }
}

class _JobsSection extends StatelessWidget {
  final List<Map<String, dynamic>> jobs;

  const _JobsSection({required this.jobs});

  @override
  Widget build(BuildContext context) {
    final shown = jobs.take(6).toList();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Job pubblicati'),
          const SizedBox(height: 14),
          if (shown.isEmpty)
            _emptyText('Nessun job pubblicato')
          else
            for (var i = 0; i < shown.length; i++) ...[
              _jobTile(shown[i]),
              if (i != shown.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _jobTile(Map<String, dynamic> job) {
    final active = jobHasAvailableSlots(job);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _tileDecoration(),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: _navy,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.work_rounded, color: _gold, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              firstText(job, ['title', 'role'], 'Job'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.montserrat(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _navy,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _pill(
            active ? 'Attivo' : 'Passato',
            active ? _greenSoft : _chip,
            active ? _navy : _grey,
          ),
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
      stream: db.collection('workers').doc(workerId).snapshots(),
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
                  .orderBy('created_at', descending: true)
                  .limit(5)
                  .snapshots(),
              builder: (context, reviewsSnap) {
                final first = firstText(user, ['first_name']);
                final last = firstText(user, ['last_name']);
                final name = '$first $last'.trim();
                final cards = (cardsSnap.data?.docs ?? [])
                    .map((d) => d.data())
                    .where((card) => card['active'] != false)
                    .toList();
                final reviews = newestReviews(
                  (reviewsSnap.data?.docs ?? []).map(
                    (d) => {...d.data(), 'id': d.id},
                  ),
                );
                final fallbackReviews = _maps(user, 'reviews');
                final shownReviews = reviews.isEmpty
                    ? fallbackReviews
                    : reviews;
                final scores = reviews
                    .map((r) => (r['rating'] ?? r['score']) as num?)
                    .whereType<num>()
                    .map((r) => r.toDouble())
                    .toList();
                final computed =
                    (user['rating_average'] as num?)?.toDouble() ??
                    (scores.isEmpty
                        ? null
                        : scores.reduce((a, b) => a + b) / scores.length);
                final count =
                    (user['reviews_count'] as num?)?.toInt() ??
                    (scores.isEmpty ? fallbackReviews.length : scores.length);
                final isOther =
                    FirebaseAuth.instance.currentUser?.uid != workerId;
                final displayName = name.isEmpty ? 'Worker' : name;
                final bio = firstText(user, ['bio', 'description']);
                final publicDocuments =
                    (user['public_documents'] as Map<String, dynamic>?) ??
                    <String, dynamic>{};
                return _ProfilePage(
                  onRefresh: () async {
                    await Future.wait([
                      db
                          .collection('workers')
                          .doc(workerId)
                          .get(const GetOptions(source: Source.server)),
                      db
                          .collection('service_cards')
                          .where('worker_id', isEqualTo: workerId)
                          .get(const GetOptions(source: Source.server)),
                      db
                          .collection('reviews')
                          .where('worker_id', isEqualTo: workerId)
                          .orderBy('created_at', descending: true)
                          .limit(5)
                          .get(const GetOptions(source: Source.server)),
                    ]);
                  },
                  title: 'Profilo worker',
                  name: displayName,
                  actions: isOther
                      ? [
                          ReportProfileAction(
                            targetType: 'worker',
                            targetId: workerId,
                          ),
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
                  photoUrl: firstText(user, ['photo_url']),
                  tags: _strings(user, 'tags'),
                  sections: [
                    _PublicDocumentsSection(
                      documents: publicDocuments,
                      isWorker: true,
                    ),
                    _ServiceCardsSection(cards: cards, workerName: displayName),
                    _ReviewsSection(
                      reviews: shownReviews,
                      targetId: workerId,
                      targetType: 'worker',
                      pageTitle: 'Recensioni worker',
                    ),
                    if (bio.isNotEmpty)
                      _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionHeader('Chi sono'),
                            const SizedBox(height: 10),
                            Text(
                              bio,
                              style: GoogleFonts.montserrat(
                                fontSize: 15,
                                color: _navy,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (isOther)
                      LeaveReviewButton(
                        targetId: workerId,
                        targetType: 'worker',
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

  static List<String> _strings(Map<String, dynamic> data, String key) {
    final raw = data[key];
    return raw is List
        ? raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : [];
  }

  static List<Map<String, dynamic>> _maps(
    Map<String, dynamic> data,
    String key,
  ) {
    final raw = data[key];
    return raw is List
        ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : [];
  }
}

class _ServiceCardsSection extends StatelessWidget {
  final List<Map<String, dynamic>> cards;
  final String workerName;

  const _ServiceCardsSection({required this.cards, required this.workerName});

  @override
  Widget build(BuildContext context) {
    final shown = cards.take(3).toList();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'Competenze',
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
          const SizedBox(height: 14),
          if (shown.isEmpty)
            _emptyText('Nessuna competenza pubblicata')
          else
            for (var i = 0; i < shown.length; i++) ...[
              _ServiceCardTile(card: shown[i]),
              if (i != shown.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _AllServiceCardsPage extends StatelessWidget {
  final String workerName;
  final List<Map<String, dynamic>> cards;

  const _AllServiceCardsPage({required this.workerName, required this.cards});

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
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: _muted,
                      size: 34,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              children: [
                Text(
                  'Schede di $workerName',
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
                  'Le sue competenze.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(fontSize: 14, color: _muted),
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
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                  itemCount: cards.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (_, index) => _card(
                    child: _ServiceCardTile(
                      card: cards[index],
                      bordered: false,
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
}

class _ServiceCardTile extends StatelessWidget {
  final Map<String, dynamic> card;
  final bool bordered;

  const _ServiceCardTile({required this.card, this.bordered = true});

  ({Color bg, Color fg}) _levelColors(String level) {
    switch (level) {
      case 'Pro':
        return (bg: const Color(0xFF4A4590), fg: Colors.white);
      case 'Elite':
        return (bg: _goldSoft, fg: _goldDark);
      default:
        return (bg: const Color(0xFFBFD6F7), fg: const Color(0xFF2F5FA8));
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
        return '€ $value/prestazione';
      case 'Budget':
        return '€ $value totale';
      default:
        return '€ $value/h';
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
    final colors = _levelColors(level);
    final price = _price();

    return Container(
      width: double.infinity,
      padding: bordered ? const EdgeInsets.all(14) : EdgeInsets.zero,
      decoration: bordered ? _tileDecoration() : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _navy,
                  borderRadius: BorderRadius.circular(16),
                  image: photoUrl.isEmpty
                      ? null
                      : DecorationImage(
                          image: ResizeImage(
                            NetworkImage(photoUrl),
                            width: 128,
                            height: 128,
                          ),
                          fit: BoxFit.cover,
                        ),
                ),
                child: photoUrl.isEmpty
                    ? const Icon(
                        Icons.workspace_premium_rounded,
                        color: _gold,
                        size: 32,
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      firstText(card, ['name', 'title'], 'Competenza'),
                      style: GoogleFonts.montserrat(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (level.isNotEmpty)
                          _pill(level, colors.bg, colors.fg),
                        if (rating == null)
                          _pill('Nuova', _goldSoft, _goldDark),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (price.isNotEmpty || rating != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (price.isNotEmpty)
                  Expanded(
                    child: Text(
                      price,
                      style: GoogleFonts.montserrat(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (rating != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _stars(rating, 20),
                      Text(
                        '${rating.toStringAsFixed(1)}${reviews > 0 ? ' ($reviews)' : ''}',
                        style: GoogleFonts.montserrat(
                          fontSize: 13,
                          color: _grey,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              description,
              style: GoogleFonts.montserrat(
                fontSize: 14,
                color: _navy,
                height: 1.45,
              ),
            ),
          ],
          if (portfolio.isNotEmpty) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () async {
                final uri = Uri.tryParse(portfolio);
                if (uri == null ||
                    !await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    )) {
                  if (context.mounted) {
                    showAppFeedback(
                      context,
                      'Link portfolio non disponibile.',
                      tone: AppFeedbackTone.error,
                    );
                  }
                }
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: Text(
                'Vedi portfolio',
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: _goldDark,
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
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Recensisci ${widget.targetName}',
        style: GoogleFonts.montserrat(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: _navy,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (index) => GestureDetector(
                  onTap: () => setState(() => _score = index + 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      index < _score
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: _gold,
                      size: 38,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              maxLength: 300,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Scrivi una recensione',
                filled: true,
                fillColor: _chip,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Annulla', style: GoogleFonts.montserrat(color: _grey)),
        ),
        TextButton(
          onPressed: () => Navigator.of(
            context,
          ).pop(_ReviewDraft(_score, _controller.text.trim())),
          child: Text(
            'Pubblica',
            style: GoogleFonts.montserrat(
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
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
    final draft = await showDialog<_ReviewDraft>(
      context: pageContext,
      builder: (_) => _ReviewDialog(targetName: targetName),
    );
    if (draft == null) return;

    try {
      await _submit(draft.score, draft.text);
      showAppFeedback(
        pageContext,
        'Recensione pubblicata.',
        tone: AppFeedbackTone.success,
      );
    } catch (_) {
      showAppFeedback(
        pageContext,
        'Non è stato possibile pubblicare la recensione. Riprova.',
        tone: AppFeedbackTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _outlinedAction(
      icon: Icons.rate_review_outlined,
      label: 'Lascia una recensione',
      onPressed: () => _openDialog(context),
    );
  }
}

class EmployerPersonViewer extends StatelessWidget {
  final String employerId;

  const EmployerPersonViewer({super.key, required this.employerId});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.collection('employers').doc(employerId).snapshots(),
      builder: (context, employerSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db
              .collection('reviews')
              .where('employer_person_id', isEqualTo: employerId)
              .orderBy('created_at', descending: true)
              .limit(5)
              .snapshots(),
          builder: (context, reviewsSnap) {
            final employer = employerSnap.data?.data() ?? <String, dynamic>{};

            String pick(List<String> keys) => firstText(employer, keys);

            final firstName = pick(['first_name']);
            final lastName = pick(['last_name']);
            final fullName = '$firstName $lastName'.trim();
            final displayName = fullName.isEmpty
                ? 'Datore di lavoro'
                : fullName;
            final city = pick(['city']);
            final bio = firstText(employer, ['bio', 'description']);
            final company = firstText(employer, [
              'company_name',
              'business_name',
              'company',
            ]);

            final reviews = newestReviews(
              (reviewsSnap.data?.docs ?? []).map(
                (d) => {...d.data(), 'id': d.id},
              ),
            );
            final scores = reviews
                .map((r) => (r['rating'] ?? r['score']) as num?)
                .whereType<num>()
                .map((r) => r.toDouble())
                .toList();
            final rating =
                (employer['employer_person_rating_average'] as num?)
                    ?.toDouble() ??
                (scores.isEmpty
                    ? null
                    : scores.reduce((a, b) => a + b) / scores.length);
            final reviewCount =
                (employer['employer_person_reviews_count'] as num?)?.toInt() ??
                scores.length;
            final isOther =
                FirebaseAuth.instance.currentUser?.uid != employerId;

            return _ProfilePage(
              onRefresh: () async {
                await Future.wait([
                  db
                      .collection('employers')
                      .doc(employerId)
                      .get(const GetOptions(source: Source.server)),
                  db
                      .collection('reviews')
                      .where('employer_person_id', isEqualTo: employerId)
                      .orderBy('created_at', descending: true)
                      .limit(5)
                      .get(const GetOptions(source: Source.server)),
                ]);
              },
              title: 'Profilo datore',
              name: displayName,
              actions: isOther
                  ? [
                      ReportProfileAction(
                        targetType: 'employer_person',
                        targetId: employerId,
                      ),
                    ]
                  : null,
              subtitle: company.isEmpty ? 'Datore di lavoro' : company,
              city: city,
              rating: rating,
              reviewsCount: reviewCount,
              photoUrl: pick(['photo_url']),
              tags: const [],
              sections: [
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeader('Informazioni'),
                      const SizedBox(height: 4),
                      _infoRow(Icons.person_rounded, 'Nome', firstName),
                      _infoRow(Icons.person_rounded, 'Cognome', lastName),
                      if (company.isNotEmpty)
                        _infoRow(Icons.business_rounded, 'Azienda', company),
                      if (city.isNotEmpty)
                        _infoRow(Icons.location_on_rounded, 'Città', city),
                    ],
                  ),
                ),
                if (bio.isNotEmpty)
                  _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader('Chi sono'),
                        const SizedBox(height: 10),
                        Text(
                          bio,
                          style: GoogleFonts.montserrat(
                            fontSize: 15,
                            color: _navy,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                _ReviewsSection(
                  reviews: reviews,
                  targetId: employerId,
                  targetType: 'employer_person',
                  pageTitle: 'Recensioni datore',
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
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: _chip,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _navy, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
                ),
                const SizedBox(height: 1),
                Text(
                  value.isEmpty ? '—' : value,
                  style: GoogleFonts.montserrat(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
