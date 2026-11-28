import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/profile_company_employer.dart';
import 'package:r8ed/pages/all_reviews.dart';

class ProfilePersonEmployer extends StatelessWidget {
  const ProfilePersonEmployer({super.key});

  // Stessa palette di ProfileWorker
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _goldDark = Color(0xFF7A5C00);
  static const _grey = Color(0xFF6B7385);
  static const _border = Color(0xFF9AA0B5);
  static const _chip = Color(0xFFE3E6EE);

  static const _months = [
    'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu',
    'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic',
  ];

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _stream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>? _reviewsStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('reviews')
        .where('employer_id', isEqualTo: uid)
        .orderBy('created_at', descending: true)
        .limit(5)
        .snapshots();
  }

  Future<void> _refresh() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final db = FirebaseFirestore.instance;
    await Future.wait([
      db.collection('users').doc(uid)
          .get(const GetOptions(source: Source.server)),
      db.collection('reviews').where('employer_id', isEqualTo: uid)
          .orderBy('created_at', descending: true).limit(5)
          .get(const GetOptions(source: Source.server)),
    ]);
  }

  List<Map<String, dynamic>> _maps(Map<String, dynamic> data, String key) {
    final raw = data[key];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  List<String> _strings(Map<String, dynamic> data, String key) {
    final raw = data[key];
    if (raw is! List) return [];
    return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }

  String _text(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  String _formatDate(dynamic v) {
    if (v is! Timestamp) return '';
    final d = v.toDate();
    final base = '${d.day} ${_months[d.month - 1]}';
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
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(
                Icons.chevron_left_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            Expanded(
              child: Text(
                'Profilo personale',
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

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

  BoxDecoration _tileDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _border, width: 1.2),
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

  Widget _avatar(Map<String, dynamic> data) {
    final photo = data['photo_url'] as String?;
    final first = (data['first_name'] as String?)?.trim() ?? '';
    final last = (data['last_name'] as String?)?.trim() ?? '';
    final initials =
    '${first.isEmpty ? '' : first[0]}${last.isEmpty ? '' : last[0]}'
        .toUpperCase();
    final hasPhoto = photo != null && photo.isNotEmpty;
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
                  NetworkImage(photo),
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

  Widget _identityCard(
      Map<String, dynamic> data, {
        double? reviewRating,
        int? reviewCount,
      }) {
    final first = (data['first_name'] as String?)?.trim() ?? '';
    final last = (data['last_name'] as String?)?.trim() ?? '';
    final fullName = '$first $last'.trim();
    final roles = _strings(data, 'roles');
    final city = (data['city'] as String?)?.trim() ?? '';
    final rating =
        reviewRating ?? (data['rating_average'] as num?)?.toDouble();
    final count =
        reviewCount ?? (data['reviews_count'] as num?)?.toInt() ?? 0;
    final tags = _strings(data, 'tags');

    return _card(
      child: Column(
        children: [
          Row(
            children: [
              _avatar(data),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName.isEmpty ? 'Il tuo profilo' : fullName,
                      style: GoogleFonts.montserrat(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      roles.isEmpty ? 'Datore di lavoro' : roles.join(' · '),
                      style: GoogleFonts.montserrat(
                        fontSize: 15,
                        color: _navy,
                      ),
                    ),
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
                          Text(
                            city,
                            style: GoogleFonts.montserrat(
                              fontSize: 14,
                              color: _navy,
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
                rating == null ? '–' : rating.toStringAsFixed(1),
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
            count == 0
                ? 'Ancora nessuna recensione'
                : 'Basata su $count recensioni',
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

  // ───────────────────────── Dati ─────────────────────────

  Widget _infoTile(IconData icon, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _tileDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _navy, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.montserrat(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: _navy,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dataSection(Map<String, dynamic> data) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    final storedPhone = _text(data, ['phone', 'phone_number', 'telefono']);
    final phone = storedPhone.isNotEmpty
        ? storedPhone
        : (FirebaseAuth.instance.currentUser?.phoneNumber ?? '');
    final city = _text(data, ['city']);
    final roles = _strings(data, 'roles').join(' · ');

    final items = <(IconData, String, String)>[
      if (email.isNotEmpty) (Icons.mail_outline_rounded, 'Email', email),
      if (phone.isNotEmpty) (Icons.phone_outlined, 'Telefono', phone),
      if (city.isNotEmpty) (Icons.location_on_outlined, 'Città', city),
      if (roles.isNotEmpty) (Icons.badge_outlined, 'Ruolo', roles),
    ];

    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _infoTile(items[i].$1, items[i].$2, items[i].$3),
              const SizedBox(width: 12),
              i + 1 < items.length
                  ? _infoTile(items[i + 1].$1, items[i + 1].$2, items[i + 1].$3)
                  : const Expanded(child: SizedBox()),
            ],
          ),
        ),
      );
      if (i + 2 < items.length) rows.add(const SizedBox(height: 12));
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('I miei dati'),
          const SizedBox(height: 14),
          if (items.isEmpty) _emptyText('Nessun dato inserito') else ...rows,
        ],
      ),
    );
  }

  // ───────────────────────── Recensioni ─────────────────────────

  Widget _reviewCard(Map<String, dynamic> review) {
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    final author = review['author']?.toString() ?? '';
    final place = review['place']?.toString() ?? '';
    final date = _formatDate(review['date']);
    final by = [author, place, date].where((e) => e.isNotEmpty).join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: _tileDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stars(rating, 20),
          const SizedBox(height: 8),
          Text(
            '“${review['text'] ?? ''}”',
            style: GoogleFonts.montserrat(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              height: 1.4,
              color: _navy,
            ),
          ),
          if (by.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              by,
              style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
            ),
          ],
        ],
      ),
    );
  }

  Widget _reviewsSection(
      BuildContext context, List<Map<String, dynamic>> reviews) {
    final sorted = newestReviews(reviews);
    final shown = sorted.take(3).toList();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'Le migliori recensioni',
            action: 'Vedi tutte',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AllReviewsPage(
                  targetId: FirebaseAuth.instance.currentUser?.uid ?? '',
                  targetType: 'employer',
                  title: 'Tutte le recensioni',
                  initialReviews: sorted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (shown.isEmpty)
            _emptyText('Ancora nessuna recensione')
          else
            ...shown.expand(
                  (r) => [
                _reviewCard(r),
                if (r != shown.last) const SizedBox(height: 10),
              ],
            ),
        ],
      ),
    );
  }

  Widget _companyButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProfileCompanyEmployer()),
        ),
        icon: const Icon(Icons.business_rounded, color: _navy, size: 22),
        label: Text(
          'Vedi profilo azienda',
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: _navy, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _stream(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? <String, dynamic>{};
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _reviewsStream(),
            builder: (context, reviewsSnapshot) {
              final storedReviews = reviewsSnapshot.data?.docs
                  .map((doc) => doc.data())
                  .toList() ??
                  <Map<String, dynamic>>[];
              final reviews = storedReviews.isEmpty
                  ? _maps(data, 'reviews')
                  : storedReviews;
              reviews.removeWhere(
                  (review) => review['moderation_status'] == 'hidden');
              final scores = reviews
                  .map((review) =>
              (review['score'] ?? review['rating']) as num?)
                  .whereType<num>()
                  .map((score) => score.toDouble())
                  .toList();
              final average = (data['rating_average'] as num?)?.toDouble() ??
                  (scores.isEmpty
                      ? null
                      : scores.reduce((a, b) => a + b) / scores.length);
              final reviewCount = (data['reviews_count'] as num?)?.toInt() ??
                  (scores.isEmpty ? reviews.length : scores.length);
              return RefreshIndicator(
                color: _gold,
                onRefresh: _refresh,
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
                          padding: EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            MediaQuery.paddingOf(context).bottom + 24,
                          ),
                          child: Column(
                            children: [
                              _identityCard(
                                data,
                                reviewRating: average,
                                reviewCount: reviewCount,
                              ),
                              const SizedBox(height: 18),
                              _dataSection(data),
                              const SizedBox(height: 18),
                              _reviewsSection(context, reviews),
                              const SizedBox(height: 18),
                              _companyButton(context),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              );
            },
          );
        },
      ),
    );
  }
}
