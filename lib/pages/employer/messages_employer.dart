import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/profile_viewer.dart';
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
              initialsAvatar(name, 52),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: kNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    DecryptedText(
                      value: last,
                      peerId: workerId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(
                        fontSize: 13.5,
                        color: kGrey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _time(c['last_message_at']),
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: kGrey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: kNavy,
                    size: 26,
                  ),
                ],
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

class ChatEmployer extends StatefulWidget {
  final String workerId;
  final String workerName;
  final String? jobId;

  const ChatEmployer({
    super.key,
    required this.workerId,
    required this.workerName,
    this.jobId,
  });

  @override
  State<ChatEmployer> createState() => _ChatEmployerState();
}

class _ChatEmployerState extends State<ChatEmployer> {
  final _ctrl = TextEditingController();
  late final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final DocumentReference<Map<String, dynamic>> _convRef =
  FirebaseFirestore.instance
      .collection('conversations')
      .doc('${_uid}_${widget.workerId}');
  String _employerName = 'Datore di lavoro';

  @override
  void initState() {
    super.initState();
    CryptoService.instance.ensureKeys();
    _loadName();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadName() async {
    final user = FirebaseAuth.instance.currentUser;
    var name = user?.displayName?.trim() ?? '';
    try {
      final d = await FirebaseFirestore.instance
          .collection('employers')
          .doc(_uid)
          .get();
      final fromDb = firstText(
        d.data() ?? {},
        ['company_name', 'business_name', 'full_name', 'name'],
      );
      if (fromDb.isNotEmpty) name = fromDb;
    } catch (_) {}
    if (name.isNotEmpty && mounted) setState(() => _employerName = name);
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _uid.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final cipher =
      await CryptoService.instance.encrypt(text, widget.workerId);
      _ctrl.clear();
      await _convRef.set({
        'participants': [_uid, widget.workerId],
        'employer_id': _uid,
        'worker_id': widget.workerId,
        'employer_name': _employerName,
        if (widget.jobId != null) 'job_id': widget.jobId,
        'last_message': cipher,
        'last_message_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _convRef.collection('messages').add({
        'sender_id': _uid,
        'text': cipher,
        'created_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Errore: $e')));
    }
  }

  Widget _bubble(Map<String, dynamic> m) {
    final mine = m['sender_id'] == _uid;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        constraints:
        BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: mine ? kNavy : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(mine ? 20 : 4),
            bottomRight: Radius.circular(mine ? 4 : 20),
          ),
          border: mine ? null : Border.all(color: kBorder, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            DecryptedText(
              value: m['text']?.toString() ?? '',
              peerId: widget.workerId,
              style: GoogleFonts.montserrat(
                fontSize: 14,
                height: 1.35,
                color: mine ? Colors.white : kNavy,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _time(m['created_at']),
              style: GoogleFonts.montserrat(
                fontSize: 10,
                color: mine ? kMuted : kGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chatHeader() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 16, 18),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: kGold,
                size: 22,
              ),
            ),
            initialsAvatar(widget.workerName, 42),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => WorkerProfileViewer(
                      workerId: widget.workerId,
                    ),
                  ),
                ),
                child: Text(
                  widget.workerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.montserrat(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputBar() {
    return Container(
      color: kBg,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  minLines: 1,
                  maxLines: 4,
                  cursorColor: kGold,
                  textCapitalization: TextCapitalization.sentences,
                  style: GoogleFonts.montserrat(fontSize: 14, color: kNavy),
                  decoration: InputDecoration(
                    hintText: 'Scrivi un messaggio...',
                    hintStyle:
                    GoogleFonts.montserrat(fontSize: 14, color: kGrey),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 13),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: const BorderSide(color: kBorder, width: 1.2),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(26),
                      borderSide: const BorderSide(color: kGold, width: 1.6),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: _send,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: kGold,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: kNavy,
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavy,
      body: Column(
        children: [
          _chatHeader(),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: kBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ClipRRect(
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _convRef
                      .collection('messages')
                      .orderBy('created_at', descending: true)
                      .snapshots(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return Center(
                        child: Text(
                          'Impossibile caricare i messaggi',
                          style: GoogleFonts.montserrat(
                              fontSize: 13, color: kGrey),
                        ),
                      );
                    }
                    final docs = snap.data?.docs ?? [];
                    if (docs.isEmpty &&
                        snap.connectionState != ConnectionState.waiting) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Scrivi il primo messaggio a ${widget.workerName}.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.montserrat(
                                fontSize: 13, color: kGrey),
                          ),
                        ),
                      );
                    }
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      itemCount: docs.length,
                      itemBuilder: (context, i) => _bubble(docs[i].data()),
                    );
                  },
                ),
              ),
            ),
          ),
          _inputBar(),
        ],
      ),
    );
  }
}