import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/profile_layout.dart';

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
  late final Future<List<Map<String, dynamic>>> _reviewsFuture;

  @override
  void initState() {
    super.initState();
    _reviewsFuture = _reviews();
  }

  Future<List<Map<String, dynamic>>> _reviews() async {
    if (widget.initialReviews != null) return widget.initialReviews!;

    final field =
        widget.targetType == 'employer' ? 'employer_id' : 'worker_id';
    final snapshot = await FirebaseFirestore.instance
        .collection('reviews')
        .where(field, isEqualTo: widget.targetId)
        .get();
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  Map<String, dynamic> review(Map<String, dynamic> data) {
    return normalizeReview(data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: Text(
          widget.title,
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _reviewsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: kGold),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Impossibile caricare le recensioni',
                style: GoogleFonts.montserrat(color: kGrey),
              ),
            );
          }
          final reviews = newestReviews(snapshot.data ?? []);
          if (reviews.isEmpty) {
            return Center(
              child: Text(
                'Ancora nessuna recensione',
                style: GoogleFonts.montserrat(color: kGrey),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: reviews.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, index) => ProfileCard(
              child: ReviewTile(review: reviews[index]),
            ),
          );
        },
      ),
    );
  }
}
