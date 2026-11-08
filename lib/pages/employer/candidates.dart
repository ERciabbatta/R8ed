import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ppsv/pages/employer/employer_ui.dart';

class CandidatesEmployer extends StatefulWidget {
  const CandidatesEmployer({super.key});

  @override
  State<CandidatesEmployer> createState() => _CandidatesEmployerState();
}

class _CandidatesEmployerState extends State<CandidatesEmployer> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
  FirebaseFirestore.instance
      .collection('job_matches')
      .where('employer_id',
      isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '')
      .snapshots();

  Widget _item(Map<String, dynamic> c) {
    final match = (c['match'] as num?)?.toInt();
    final jobTitle = firstText(c, ['job_title', 'title']);
    return WorkerName(
      workerId: c['worker_id']?.toString(),
      fallback: firstText(c, ['worker_name'], 'Candidato'),
      builder: (context, name) => ItemCard(
        child: Row(
          children: [
            initialsAvatar(name, 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: kNavy,
                    ),
                  ),
                  if (jobTitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Per: $jobTitle',
                      style:
                      GoogleFonts.montserrat(fontSize: 11, color: kGrey),
                    ),
                  ],
                ],
              ),
            ),
            if (match != null)
              pill('$match%', const Color(0xFFFBEFD0), kNavy),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Candidati',
      subtitle: 'I profili proposti per i tuoi job.',
      child: QueryList(
        stream: _stream,
        emptyText: 'Nessun candidato proposto per ora.',
        sort: (a, b) => ((b['match'] as num?) ?? 0).compareTo((a['match'] as num?) ?? 0),
        itemBuilder: (context, c) => _item(c),
      ),
    );
  }
}