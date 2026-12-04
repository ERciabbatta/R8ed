import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/worker/settings_worker.dart';
import 'package:r8ed/pages/worker/create_service_card.dart';
import 'package:r8ed/pages/worker/my_service_cards.dart';
import 'package:r8ed/pages/all_reviews.dart';
import 'package:r8ed/widgets/app_feedback.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:liquid_glass_ios_widgets/liquid_glass_ios_widgets.dart';

class ProfileWorker extends StatelessWidget {
  const ProfileWorker({super.key});

  static const _usersCollection = 'users';

  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _goldDark = Color(0xFF7A5C00);
  static const _grey = Color(0xFF6B7385);
  static const _border = Color(0xFF9AA0B5);
  static const _chip = Color(0xFFE3E6EE);
  static const _green = Color(0xFF2E9E6B);
  static const _greenSoft = Color(0xFFD8F0E2);
  static const double kBottomNavHeight = 90;

  static const _months = [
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

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _stream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection(_usersCollection)
        .doc(uid)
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
      padding: const EdgeInsets.fromLTRB(24, 4, 8, 16),
      child: SafeArea(
        bottom: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Passaporto delle Stelle',
                textAlign: TextAlign.left,
                style: GoogleFonts.montserrat(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ),
            if (Theme.of(context).platform == TargetPlatform.iOS)
              LiquidGlassButton.icon(
                systemImage: 'gearshape',
                style: LiquidGlassButtonStyle.glass,
                foregroundColor: Colors.white,
                iconSize: 28,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsWorker()),
                  );
                },
              )
            else
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsWorker()),
                  );
                },
                icon: const Icon(
                  Icons.settings_outlined,
                  color: Colors.white,
                  size: 28,
                ),
              ),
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
    final rating = reviewRating ?? (data['rating_average'] as num?)?.toDouble();
    final count = reviewCount ?? (data['reviews_count'] as num?)?.toInt() ?? 0;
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
                    if (roles.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        roles.join(' · '),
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

  Widget _sectionHeader(
    String title,
    String action, {
    VoidCallback? onActionTap,
    Widget? trailing,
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
        if (trailing != null) ...[const SizedBox(width: 10), trailing],
      ],
    );
  }

  Widget _skillCard(Map<String, dynamic> card) {
    final active = card['active'] != false;
    final level = card['level']?.toString() ?? '';
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: _tileDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              card['name']?.toString() ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.montserrat(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _navy,
              ),
            ),
            if (level.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'Livello $level',
                style: GoogleFonts.montserrat(fontSize: 14, color: _navy),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: active ? _greenSoft : _chip,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? _green : _grey,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    active ? 'Attiva' : 'Non attiva',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      color: active ? _navy : _grey,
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

  Widget _skillsSection(
    BuildContext context,
    List<Map<String, dynamic>> cards,
  ) {
    final rows = <Widget>[];
    final shown = cards.take(4).toList();
    for (var i = 0; i < shown.length; i += 2) {
      rows.add(
        Row(
          children: [
            _skillCard(shown[i]),
            const SizedBox(width: 12),
            i + 1 < shown.length
                ? _skillCard(shown[i + 1])
                : const Expanded(child: SizedBox()),
          ],
        ),
      );
      if (i + 2 < shown.length) rows.add(const SizedBox(height: 12));
    }
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'Le mie schede',
            'Vedi tutti',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyServiceCards()),
            ),
            trailing: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateServiceCard()),
              ),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: _gold,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add_rounded, color: _navy, size: 24),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'Nessuna scheda attiva',
                  style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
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
    final rating =
        ((review['score'] ?? review['rating']) as num?)?.toDouble() ?? 0;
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
            Text(by, style: GoogleFonts.montserrat(fontSize: 13, color: _grey)),
          ],
        ],
      ),
    );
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
        .orderBy('created_at', descending: true)
        .limit(5)
        .snapshots();
  }

  Future<void> _refresh() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final db = FirebaseFirestore.instance;
    await Future.wait([
      db
          .collection(_usersCollection)
          .doc(uid)
          .get(const GetOptions(source: Source.server)),
      db
          .collection('reviews')
          .where('worker_id', isEqualTo: uid)
          .orderBy('created_at', descending: true)
          .limit(5)
          .get(const GetOptions(source: Source.server)),
      db
          .collection('service_cards')
          .where('worker_id', isEqualTo: uid)
          .get(const GetOptions(source: Source.server)),
    ]);
  }

  Widget _reviewsSection(
    BuildContext context,
    List<Map<String, dynamic>> reviews,
  ) {
    final sorted = newestReviews(reviews);
    final shown = sorted.take(3).toList();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'Le migliori recensioni',
            'Vedi tutte',
            onActionTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AllReviewsPage(
                  targetId: FirebaseAuth.instance.currentUser?.uid ?? '',
                  targetType: 'worker',
                  title: 'Tutte le recensioni',
                  initialReviews: sorted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'Ancora nessuna recensione',
                  style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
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

  Widget _curriculumButton(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _workerStream(),
      builder: (context, snap) {
        final url = (snap.data?.data()?['cv_url'] as String?)?.trim();
        final has = url != null && url.isNotEmpty;
        return SizedBox(
          width: double.infinity,
          height: 56,
          child: OutlinedButton.icon(
            onPressed: () => has
                ? _showCvMenu(context, url)
                : _showCvLinkDialog(context, null),
            icon: Icon(
              has ? Icons.description_outlined : Icons.link_rounded,
              color: _navy,
              size: 22,
            ),
            label: Text(
              has ? 'Vedi Curriculum' : 'Aggiungi link Curriculum',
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
      },
    );
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _workerStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('private_workers')
        .doc(uid)
        .snapshots();
  }

  bool _isGoogleLink(String s) {
    final uri = Uri.tryParse(s);
    if (uri == null || uri.scheme != 'https') return false;
    const hosts = [
      'drive.google.com',
      'docs.google.com',
      'drive.usercontent.google.com',
      'goo.gl',
      'forms.gle',
    ];
    return hosts.any((h) => uri.host == h || uri.host.endsWith('.$h'));
  }

  Future<void> _saveCv(BuildContext context, String url) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.set(db.collection('private_workers').doc(uid), {
        'cv_url': url,
        'cv_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      batch.set(db.collection('workers').doc(uid), {
        'public_documents': {'curriculum': url},
      }, SetOptions(merge: true));
      await batch.commit();
      showAppFeedback(
        context,
        'Link curriculum salvato.',
        tone: AppFeedbackTone.success,
      );
    } catch (_) {
      showAppFeedback(
        context,
        'Non è stato possibile salvare il link. Riprova.',
        tone: AppFeedbackTone.error,
      );
    }
  }

  Future<void> _removeCv(BuildContext context) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.update(db.collection('private_workers').doc(uid), {
        'cv_url': FieldValue.delete(),
        'cv_updated_at': FieldValue.delete(),
      });
      batch.update(db.collection('workers').doc(uid), {
        FieldPath(['public_documents', 'curriculum']): FieldValue.delete(),
      });
      await batch.commit();
      showAppFeedback(
        context,
        'Curriculum rimosso.',
        tone: AppFeedbackTone.success,
      );
    } catch (_) {
      showAppFeedback(
        context,
        'Non è stato possibile rimuovere il curriculum. Riprova.',
        tone: AppFeedbackTone.error,
      );
    }
  }

  Future<void> _openCv(BuildContext context, String url) async {
    final ok = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      showAppFeedback(
        context,
        'Non è stato possibile aprire il link.',
        tone: AppFeedbackTone.error,
      );
    }
  }

  void _showCvLinkDialog(BuildContext context, String? current) {
    final ctrl = TextEditingController(text: current ?? '');
    String? error;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Link al curriculum',
            style: GoogleFonts.montserrat(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Incolla il link Google Drive/Docs. Assicurati che sia condiviso con "Chiunque abbia il link".',
                style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: 'https://drive.google.com/...',
                  errorText: error,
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
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Annulla',
                style: GoogleFonts.montserrat(color: _grey),
              ),
            ),
            TextButton(
              onPressed: () {
                final url = ctrl.text.trim();
                if (!_isGoogleLink(url)) {
                  setD(() => error = 'Inserisci un link Google valido (https)');
                  return;
                }
                Navigator.pop(ctx);
                _saveCv(context, url);
              },
              child: Text(
                'Salva',
                style: GoogleFonts.montserrat(
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCvMenu(BuildContext context, String url) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.open_in_new_rounded, color: _navy),
              title: Text('Visualizza', style: GoogleFonts.montserrat()),
              onTap: () {
                Navigator.pop(ctx);
                _openCv(context, url);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: _navy),
              title: Text('Modifica link', style: GoogleFonts.montserrat()),
              onTap: () {
                Navigator.pop(ctx);
                _showCvLinkDialog(context, url);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: _navy),
              title: Text('Rimuovi', style: GoogleFonts.montserrat()),
              onTap: () {
                Navigator.pop(ctx);
                _removeCv(context);
              },
            ),
          ],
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
              final storedReviews =
                  reviewsSnapshot.data?.docs
                      .map((doc) => doc.data())
                      .toList() ??
                  <Map<String, dynamic>>[];
              final reviews = storedReviews.isEmpty
                  ? _maps(data, 'reviews')
                  : storedReviews;
              reviews.removeWhere(
                (review) => review['moderation_status'] == 'hidden',
              );
              final scores = reviews
                  .map(
                    (review) => (review['score'] ?? review['rating']) as num?,
                  )
                  .whereType<num>()
                  .map((score) => score.toDouble())
                  .toList();
              final average =
                  (data['rating_average'] as num?)?.toDouble() ??
                  (scores.isEmpty
                      ? null
                      : scores.reduce((a, b) => a + b) / scores.length);
              final reviewCount =
                  (data['reviews_count'] as num?)?.toInt() ??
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
                              24 +
                                  kBottomNavHeight +
                                  MediaQuery.of(context).padding.bottom,
                            ),
                            child: Column(
                              children: [
                                _identityCard(
                                  data,
                                  reviewRating: average,
                                  reviewCount: reviewCount,
                                ),
                                const SizedBox(height: 18),
                                StreamBuilder<
                                  QuerySnapshot<Map<String, dynamic>>
                                >(
                                  stream: _cardsStream(),
                                  builder: (context, snap) {
                                    final cards =
                                        snap.data?.docs
                                            .map((d) => d.data())
                                            .toList() ??
                                        <Map<String, dynamic>>[];
                                    return _skillsSection(context, cards);
                                  },
                                ),
                                const SizedBox(height: 18),
                                _reviewsSection(context, reviews),
                                const SizedBox(height: 18),
                                _curriculumButton(context),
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
