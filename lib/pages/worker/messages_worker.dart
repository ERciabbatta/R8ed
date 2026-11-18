import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/profile_viewer.dart';
import 'package:r8ed/services/crypto_service.dart';

const _bg = Color(0xFFF4F5F8);
const _navy = Color(0xFF0B1A3A);
const _gold = Color(0xFFE6B84E);
const _grey = Color(0xFF7A8499);
const _line = Color(0xFFE3E6EE);
const _muted = Color(0xFFB4BED3);

const _months = [
  'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu',
  'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic',
];

String _formatTime(dynamic v) {
  if (v is! Timestamp) return '';
  final d = v.toDate();
  final now = DateTime.now();
  if (d.year == now.year && d.month == now.month && d.day == now.day) {
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
  return '${d.day} ${_months[d.month - 1]}';
}

Widget _avatar(String name, double size) {
  final initial = name.isEmpty ? '?' : name[0].toUpperCase();
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(color: _navy, shape: BoxShape.circle),
    child: Text(
      initial,
      style: GoogleFonts.montserrat(
        fontSize: size * 0.4,
        fontWeight: FontWeight.w800,
        color: _gold,
      ),
    ),
  );
}

class MessagesWorker extends StatefulWidget {
  const MessagesWorker({super.key});

  @override
  State<MessagesWorker> createState() => _MessagesWorkerState();
}

class _MessagesWorkerState extends State<MessagesWorker> {
  late final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _stream =
  _uid.isEmpty
      ? null
      : FirebaseFirestore.instance
      .collection('conversations')
      .where('participants', arrayContains: _uid)
      .snapshots();

  @override
  void initState() {
    super.initState();
    CryptoService.instance.ensureKeys();
  }

  Widget _item(BuildContext context, Map<String, dynamic> c) {
    final name = c['employer_name']?.toString() ?? 'Datore di lavoro';
    final last = c['last_message']?.toString() ?? '';
    final employerId = c['employer_id']?.toString() ?? '';
    final fromList = CryptoService.peerOf(c, _uid);
    final peer = fromList.isEmpty ? employerId : fromList;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatPage(
            conversationId: c['id'].toString(),
            employerName: name,
            employerId: peer,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            _avatar(name, 48),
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
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  DecryptedText(
                    value: last,
                    peerId: peer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _formatTime(c['last_message_at']),
              style: GoogleFonts.montserrat(fontSize: 11, color: _grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Messaggi',
                      style: GoogleFonts.montserrat(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rispondi ai datori di lavoro che ti hanno contattato.',
                      style:
                      GoogleFonts.montserrat(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _stream,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting &&
                      !snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Errore: ${snap.error}',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                              fontSize: 12, color: _grey),
                        ),
                      ),
                    );
                  }
                  final list = (snap.data?.docs ?? [])
                      .map((d) => {...d.data(), 'id': d.id})
                      .toList()
                    ..sort((a, b) {
                      final ta = a['last_message_at'];
                      final tb = b['last_message_at'];
                      if (ta is! Timestamp) return -1;
                      if (tb is! Timestamp) return 1;
                      return tb.compareTo(ta);
                    });
                  if (list.isEmpty) {
                    return Center(
                      child: Text(
                        'Nessuna conversazione.\nI datori di lavoro potranno scriverti per primi.',
                        textAlign: TextAlign.center,
                        style:
                        GoogleFonts.montserrat(fontSize: 13, color: _grey),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: _line),
                    itemBuilder: (context, i) => _item(context, list[i]),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatPage extends StatefulWidget {
  final String conversationId;
  final String employerName;
  final String employerId;

  const ChatPage({
    super.key,
    required this.conversationId,
    required this.employerName,
    this.employerId = '',
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _ctrl = TextEditingController();
  late final String _uid;
  late final DocumentReference<Map<String, dynamic>> _convRef;
  late final Future<String> _peer = _resolvePeer();

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _convRef = FirebaseFirestore.instance
        .collection('conversations')
        .doc(widget.conversationId);
    CryptoService.instance.ensureKeys();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<String> _resolvePeer() async {
    if (widget.employerId.isNotEmpty) return widget.employerId;
    final snap = await _convRef.get();
    return CryptoService.peerOf(snap.data() ?? {}, _uid);
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _uid.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final peer = await _peer;
      final cipher = await CryptoService.instance.encrypt(text, peer);
      _ctrl.clear();
      await _convRef.update({
        'last_message': cipher,
        'last_message_at': FieldValue.serverTimestamp(),
      });
      await _convRef.collection('messages').add({
        'sender_id': _uid,
        'text': cipher,
        'created_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Errore: $e')));
    }
  }

  Widget _bubble(Map<String, dynamic> m, String peer) {
    final mine = m['sender_id'] == _uid;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
        BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: mine ? _navy : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          border: mine ? null : Border.all(color: _line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            DecryptedText(
              value: m['text']?.toString() ?? '',
              peerId: peer,
              style: GoogleFonts.montserrat(
                fontSize: 13,
                color: mine ? Colors.white : _navy,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _formatTime(m['created_at']),
              style: GoogleFonts.montserrat(
                fontSize: 9,
                color: mine ? _muted : _grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 14),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left_rounded,
                        color: Colors.white, size: 30),
                  ),
                  _avatar(widget.employerName, 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: widget.employerId.isEmpty
                          ? null
                          : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => EmployerProfileViewer(
                            employerId: widget.employerId,
                          ),
                        ),
                      ),
                      child: Text(
                        widget.employerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.montserrat(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          decoration: widget.employerId.isEmpty
                              ? TextDecoration.none
                              : TextDecoration.underline,
                          decorationColor: _gold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: ClipRRect(
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
                child: FutureBuilder<String>(
                  future: _peer,
                  builder: (context, peerSnap) {
                    final peer = peerSnap.data;
                    if (peer == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
                                  fontSize: 12, color: _grey),
                            ),
                          );
                        }
                        final docs = snap.data?.docs ?? [];
                        return ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          itemCount: docs.length,
                          itemBuilder: (context, i) =>
                              _bubble(docs[i].data(), peer),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          Container(
            color: _bg,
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
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Scrivi un messaggio...',
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _send,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: const BoxDecoration(
                          color: _gold,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.send_rounded,
                            color: _navy, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}