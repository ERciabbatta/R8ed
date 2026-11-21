import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/employer/profile_layout.dart';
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
  late final Future<List<Map<String, dynamic>>> _reviewsFuture;

  @override
  void initState() {
    super.initState();
    _reviewsFuture = _reviews();
  }

  Future<List<Map<String, dynamic>>> _reviews() async {
    final String field;
    switch (widget.targetType) {
      case 'employer':
        field = 'employer_id';
        break;
      case 'employer_person':
        field = 'employer_person_id';
        break;
      default:
        field = 'worker_id';
    }
    final snapshot = await FirebaseFirestore.instance
        .collection('reviews')
        .where(field, isEqualTo: widget.targetId)
        .get();
    final fresh =
    snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
    if (fresh.isNotEmpty || widget.initialReviews == null) return fresh;
    return widget.initialReviews!;
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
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
          final reviews = [...(snapshot.data ?? [])]..sort((a, b) {
            final ta = a['created_at'] ?? a['date'];
            final tb = b['created_at'] ?? b['date'];
            final da = ta is Timestamp ? ta.toDate() : DateTime(2000);
            final db = tb is Timestamp ? tb.toDate() : DateTime(2000);
            return db.compareTo(da);
          });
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
            itemBuilder: (_, index) {
              final data = reviews[index];
              final reviewId = data['id'];
              final isMine = data['reviewer_user_id'] == myUid;
              final canReport =
                  myUid != null && reviewId is String && !isMine;
              return ProfileCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ReviewTile(
                      review: {
                        ...data,
                        'date': data['date'] ?? data['created_at'],
                      },
                    ),
                    if (canReport)
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          onPressed: () => showReportSheet(
                            context,
                            targetType: 'review',
                            targetId: reviewId,
                          ),
                          icon: const Icon(Icons.flag_rounded, size: 24),
                          style: IconButton.styleFrom(
                            foregroundColor: Colors.red,
                            padding: const EdgeInsets.all(8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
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