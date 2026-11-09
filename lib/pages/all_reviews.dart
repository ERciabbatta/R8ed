import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ppsv/pages/employer/employer_ui.dart';
import 'package:ppsv/pages/employer/profile_layout.dart';

class AllReviewsPage extends StatelessWidget {
  final String targetId;
  final String targetType;
  final String title;

  const AllReviewsPage({
    super.key,
    required this.targetId,
    required this.targetType,
    required this.title,
  });

  Future<QuerySnapshot<Map<String, dynamic>>> _reviews() {
    final field = targetType == 'employer' ? 'employer_id' : 'worker_id';
    return FirebaseFirestore.instance
        .collection('reviews')
        .where(field, isEqualTo: targetId)
        .get();
  }

  Map<String, dynamic> _review(Map<String, dynamic> data) {
    return {
      'rating': data['score'] ?? data['rating'],
      'text': firstText(data, ['text', 'comment']),
      'author': firstText(data, ['author', 'reviewer_name']),
      'place': firstText(data, ['place']),
      'date': data['date'] ?? data['created_at'],
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        title: Text(
          title,
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
        future: _reviews(),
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
          final reviews = (snapshot.data?.docs ?? [])
              .map((doc) => _review(doc.data()))
              .toList()
            ..sort((a, b) => byNewest(a, b, 'date'));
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
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, index) => ProfileCard(
              child: ReviewTile(review: reviews[index]),
            ),
          );
        },
      ),
    );
  }
}
