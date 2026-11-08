import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ppsv/pages/employer/employer_ui.dart';

class ActivityEmployer extends StatelessWidget {
  const ActivityEmployer({super.key});

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance
        .collection('notifications')
        .where('user_id',
        isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '')
        .snapshots();
    return PageShell(
      title: 'Attività recenti',
      showBack: true,
      child: QueryList(
        stream: stream,
        emptyText: 'Nessuna attività recente.',
        sort: byNewest,
        itemBuilder: (context, item) => ItemCard(child: activityRow(item)),
      ),
    );
  }
}