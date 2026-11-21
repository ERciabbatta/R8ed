import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/profile_company_employer.dart';
import 'package:r8ed/pages/all_reviews.dart';

class ProfilePersonEmployer extends StatelessWidget {
  const ProfilePersonEmployer({super.key});

  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);
  static const _chip = Color(0xFFF0F1F5);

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
        .snapshots();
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
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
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
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 36),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.chevron_left_rounded,
                  color: Colors.white, size: 30),
            ),
            Expanded(
              child: Text(
                'Profilo personale',
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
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
      padding: padding ?? const EdgeInsets.all(16),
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

  Widget _avatar(Map<String, dynamic> data) {
    final photo = data['photo_url'] as String?;
    final first = (data['first_name'] as String?)?.trim() ?? '';
    final last = (data['last_name'] as String?)?.trim() ?? '';
    final initials =
    '${first.isEmpty ? '' : first[0]}${last.isEmpty ? '' : last[0]}'
        .toUpperCase();
    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 84,
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _navy,
              shape: BoxShape.circle,
              image: photo != null && photo.isNotEmpty
                  ? DecorationImage(
                image: ResizeImage(
                  NetworkImage(photo),
                  width: 168,
                  height: 168,
                ),
                fit: BoxFit.cover,
              )
                  : null,
            ),
            child: photo != null && photo.isNotEmpty
                ? null
                : Text(
              initials.isEmpty ? '?' : initials,
              style: GoogleFonts.montserrat(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: _gold,
              ),
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: _gold,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child:
              const Icon(Icons.star_rounded, color: Colors.white, size: 15),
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
    final city = (data['city'] as String?)?.trim() ?? '';
    final rating =
        reviewRating ?? (data['rating_average'] as num?)?.toDouble();
    final count =
        reviewCount ?? (data['reviews_count'] as num?)?.toInt() ?? 0;
    final tags = _strings(data, 'tags');

    return Transform.translate(
      offset: const Offset(0, -20),
      child: _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _avatar(data),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        first.isEmpty ? 'Il tuo profilo' : first,
                        style: GoogleFonts.montserrat(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        last.isEmpty ? 'Datore di lavoro' : last,
                        style: GoogleFonts.montserrat(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _navy,
                        ),
                      ),
                      if (city.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: _grey,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              city,
                              style: GoogleFonts.montserrat(
                                fontSize: 12,
                                color: _grey,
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
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  rating == null ? '–' : rating.toStringAsFixed(1),
                  style: GoogleFonts.montserrat(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _stars(rating ?? 0, 22),
                    const SizedBox(height: 2),
                    Text(
                      count == 0
                          ? 'Ancora nessuna recensione'
                          : 'Basata su $count recensioni',
                      style: GoogleFonts.montserrat(fontSize: 10, color: _grey),
                    ),
                  ],
                ),
              ],
            ),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: tags
                            .map(
                              (tag) => Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                            ),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _chip,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              tag,
                              style: GoogleFonts.montserrat(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: _navy,
                              ),
                            ),
                          ),
                        )
                            .toList(),
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _grey),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, String? action,
      {VoidCallback? onActionTap}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 14,
              fontWeight: FontWeight.w700,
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
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _grey,
              ),
            ),
          ),
      ],
    );
  }

  Widget _infoCard(IconData icon, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _chip,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: _navy, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.montserrat(fontSize: 9, color: _grey),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                      height: 1.2,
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
        Row(
          children: [
            _infoCard(items[i].$1, items[i].$2, items[i].$3),
            const SizedBox(width: 10),
            i + 1 < items.length
                ? _infoCard(items[i + 1].$1, items[i + 1].$2, items[i + 1].$3)
                : const Expanded(child: SizedBox()),
          ],
        ),
      );
      if (i + 2 < items.length) rows.add(const SizedBox(height: 10));
    }

    return _card(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('I miei dati', null),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'Nessun dato inserito',
                  style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
                ),
              ),
            )
          else
            ...rows,
        ],
      ),
    );
  }

  Widget _reviewCard(Map<String, dynamic> review) {
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    final author = review['author']?.toString() ?? '';
    final place = review['place']?.toString() ?? '';
    final by = [author, place].where((e) => e.isNotEmpty).join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stars(rating, 20),
          const SizedBox(height: 8),
          Text(
            '“${review['text'] ?? ''}”',
            style: GoogleFonts.montserrat(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              height: 1.4,
              color: _navy,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  by,
                  style: GoogleFonts.montserrat(fontSize: 11, color: _grey),
                ),
              ),
              Text(
                _formatDate(review['date']),
                style: GoogleFonts.montserrat(fontSize: 11, color: _grey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reviewsSection(
      BuildContext context, List<Map<String, dynamic>> reviews) {
    final sorted = newestReviews(reviews);
    final shown = sorted.take(3).toList();
    return _card(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'I migliori partner',
            'Vedi tutti',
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
          const SizedBox(height: 12),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'Ancora nessuna recensione',
                  style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
                ),
              ),
            )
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
      height: 52,
      child: OutlinedButton.icon(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProfileCompanyEmployer()),
        ),
        icon: const Icon(Icons.business_rounded, color: _navy, size: 22),
        label: Text(
          'Vedi profilo azienda',
          style: GoogleFonts.montserrat(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: _navy,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: _navy, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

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
              final scores = reviews
                  .map((review) =>
              (review['score'] ?? review['rating']) as num?)
                  .whereType<num>()
                  .map((score) => score.toDouble())
                  .toList();
              final average = scores.isEmpty
                  ? null
                  : scores.reduce((a, b) => a + b) / scores.length;
              return SingleChildScrollView(
                child: Column(
                  children: [
                    _topBar(context),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        children: [
                          _identityCard(
                            data,
                            reviewRating: average,
                            reviewCount: scores.length,
                          ),
                          Transform.translate(
                            offset: const Offset(0, -6),
                            child: Column(
                              children: [
                                _dataSection(data),
                                const SizedBox(height: 14),
                                _reviewsSection(context, reviews),
                                const SizedBox(height: 16),
                                _companyButton(context),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}