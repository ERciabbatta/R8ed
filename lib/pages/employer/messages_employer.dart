import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/chat_employer.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/services/crypto_service.dart';

const _months = [
  'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu',
  'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic',
];

String _time(dynamic v) {
  if (v is! Timestamp) return '';
  final d = v.toDate();
  final now = DateTime.now();
  if (d.year == now.year && d.month == now.month && d.day == now.day) {
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
  return '${d.day} ${_months[d.month - 1]}';
}

class MessagesEmployer extends StatefulWidget {
  const MessagesEmployer({super.key});

  @override
  State<MessagesEmployer> createState() => _MessagesEmployerState();
}

class _MessagesEmployerState extends State<MessagesEmployer> {
  late final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
  FirebaseFirestore.instance
      .collection('conversations')
      .where('participants', arrayContains: _uid)
      .snapshots();

  @override
  void initState() {
    super.initState();
    CryptoService.instance.ensureKeys();
  }

  String _workerOf(Map<String, dynamic> c) {
    final direct = firstText(c, ['worker_id']);
    if (direct.isNotEmpty) return direct;
    return CryptoService.peerOf(c, _uid);
  }

  int _newest(Map<String, dynamic> a, Map<String, dynamic> b) {
    final ta = a['last_message_at'];
    final tb = b['last_message_at'];
    if (ta is! Timestamp && tb is! Timestamp) return 0;
    if (ta is! Timestamp) return -1;
    if (tb is! Timestamp) return 1;
    return tb.compareTo(ta);
  }

  Widget _item(Map<String, dynamic> c) {
    final workerId = _workerOf(c);
    final last = firstText(c, ['last_message']);
    return WorkerName(
      workerId: workerId,
      fallback: firstText(c, ['worker_name'], 'Worker'),
      builder: (context, name) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: workerId.isEmpty
            ? null
            : () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatEmployer(
              workerId: workerId,
              workerName: name,
              jobId: firstText(c, ['job_id']).isEmpty
                  ? null
                  : firstText(c, ['job_id']),
            ),
          ),
        ),
        child: ItemCard(
          child: Row(
            children: [
              initialsAvatar(name, 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: kNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    DecryptedText(
                      value: last,
                      peerId: workerId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(fontSize: 12, color: kGrey),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _time(c['last_message_at']),
                style: GoogleFonts.montserrat(fontSize: 11, color: kGrey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Messaggi',
      subtitle: 'Le tue conversazioni con i worker.',
      child: QueryList(
        stream: _stream,
        emptyText:
        'Nessuna conversazione.\nApri un job e scrivi a un candidato.',
        sort: _newest,
        itemBuilder: (context, c) => _item(c),
      ),
    );
  }
}