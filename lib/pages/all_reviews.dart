import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/report_button.dart';

class AllReviewsPage extends StatefulWidget {
  final String targetId;
  final String targetType;
  final String title;
  final List<Map<String, dynamic>>? initialReviews;

  const AllReviewsPage({
    super.key,
    required this.targetId,
    required this.targetType,
    required this.title,
    this.initialReviews,
  });

  @override
  State<AllReviewsPage> createState() => _AllReviewsPageState();
}

class _AllReviewsPageState extends State<AllReviewsPage> {
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _border = Color(0xFF9AA0B5);

  static const _months = [
    'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu',
    'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic',
  ];

  late final Query<Map<String, dynamic>> _reviewsQuery;
  final List<Map<String, dynamic>> _reviews = [];
  DocumentSnapshot<Map<String, dynamic>>? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final field = switch (widget.targetType) {
      'employer' => 'employer_id',
      'employer_person' => 'employer_person_id',
      _ => 'worker_id',
    };
    _reviewsQuery = FirebaseFirestore.instance
        .collection('reviews')
        .where(field, isEqualTo: widget.targetId)
        .orderBy('created_at', descending: true);
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var query = _reviewsQuery.limit(20);
      if (_cursor != null) query = query.startAfterDocument(_cursor!);
      final snapshot = await query.get();
      if (!mounted) return;
      final fresh = snapshot.docs
          .where((doc) => doc.data()['moderation_status'] != 'hidden')
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
      setState(() {
        if (_reviews.isEmpty && fresh.isEmpty && widget.initialReviews != null) {
          _reviews.addAll(widget.initialReviews!
              .where((review) => review['moderation_status'] != 'hidden'));
          _hasMore = false;
        } else {
          _reviews.addAll(fresh);
          _cursor = snapshot.docs.isEmpty ? _cursor : snapshot.docs.last;
          _hasMore = snapshot.docs.length == 20;
        }
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _refresh() async {
    final snapshot = await _reviewsQuery.limit(20).get(
      const GetOptions(source: Source.server),
    );
    if (!mounted) return;
    final fresh = snapshot.docs
        .where((doc) => doc.data()['moderation_status'] != 'hidden')
        .map((doc) => {...doc.data(), 'id': doc.id})
        .toList();
    setState(() {
      _reviews
        ..clear()
        ..addAll(fresh.isEmpty && widget.initialReviews != null
            ? widget.initialReviews!
                .where((review) => review['moderation_status'] != 'hidden')
            : fresh);
      _cursor = snapshot.docs.isEmpty ? null : snapshot.docs.last;
      _hasMore = fresh.isEmpty && widget.initialReviews != null
          ? false
          : snapshot.docs.length == 20;
      _error = null;
      _loading = false;
    });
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
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            Expanded(
              child: Text(
                widget.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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

  Widget _reviewCard(
      Map<String, dynamic> review, {
        required bool canReport,
      }) {
    final rating =
        ((review['score'] ?? review['rating']) as num?)?.toDouble() ?? 0;
    final author = review['author']?.toString() ?? '';
    final place = review['place']?.toString() ?? '';
    final date = _formatDate(review['date'] ?? review['created_at']);
    final by = [author, place, date].where((e) => e.isNotEmpty).join(' · ');
    final reviewId = review['id'];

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stars(rating, 22),
          const SizedBox(height: 10),
          Text(
            '“${review['text'] ?? ''}”',
            style: GoogleFonts.montserrat(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              height: 1.4,
              color: _navy,
            ),
          ),
          if (by.isNotEmpty || canReport) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    by,
                    style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
                  ),
                ),
                if (canReport)
                  IconButton(
                    onPressed: () => showReportSheet(
                      context,
                      targetType: 'review',
                      targetId: reviewId as String,
                    ),
                    icon: const Icon(Icons.flag_rounded, size: 22),
                    style: IconButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.all(6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _message(String text) {
    return Center(
      child: Text(
        text,
        style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _topBar(context),
          Expanded(
            child: RefreshIndicator(
              color: _gold,
              onRefresh: _refresh,
              child: ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                            itemCount: _reviews.isEmpty
                                ? 1
                                : _reviews.length + (_hasMore || _loading ? 1 : 0),
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              if (_reviews.isEmpty) {
                                if (_loading) {
                                  return SizedBox(
                                    height: MediaQuery.sizeOf(context).height * .6,
                                    child: const Center(
                                      child: CircularProgressIndicator(color: _gold),
                                    ),
                                  );
                                }
                                if (_error != null) {
                                  return SizedBox(
                                    height: MediaQuery.sizeOf(context).height * .6,
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _message('Impossibile caricare le recensioni'),
                                          TextButton.icon(
                                            onPressed: _loadMore,
                                            icon: const Icon(Icons.refresh_rounded),
                                            label: const Text('Riprova'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }
                                return SizedBox(
                                  height: MediaQuery.sizeOf(context).height * .6,
                                  child: _message('Ancora nessuna recensione'),
                                );
                              }
                              if (index == _reviews.length) {
                                return Center(
                                  child: TextButton.icon(
                                    onPressed: _loading ? null : _loadMore,
                                    icon: _loading
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.expand_more_rounded),
                                    label: const Text('Carica precedenti'),
                                  ),
                                );
                              }
                              final data = _reviews[index];
                              final isMine =
                                  data['reviewer_user_id'] == myUid;
                              final canReport = myUid != null &&
                                  data['id'] is String &&
                                  !isMine;
                              return _reviewCard(data, canReport: canReport);
                            },
                          ),
            ),
          ),
        ],
      ),
    );
  }
}
