import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/profile_viewer.dart';
import 'package:r8ed/services/crypto_service.dart';

const _bg = Color(0xFFEFF2F9);
const _navy = Color(0xFF0B1A3A);
const _navySoft = Color(0xFF16294F);
const _gold = Color(0xFFFFB800);
const _grey = Color(0xFF6B7385);
const _line = Color(0xFFD5D9E4);
const _muted = Color(0xFFB4BED3);
const _border = Color(0xFF9AA0B5);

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

Widget _avatar(String name, double size, {Color color = _navy}) {
  final initial = name.isEmpty ? '?' : name[0].toUpperCase();
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Text(
      initial,
      style: GoogleFonts.montserrat(
        fontSize: size * 0.45,
        fontWeight: FontWeight.w800,
        color: _gold,
      ),
    ),
  );
}

class _EmployerNames {
  final String person;
  final String company;
  const _EmployerNames(this.person, this.company);
}

final Map<String, _EmployerNames> _namesCache = {};

String _t(Map<String, dynamic> d, List<String> keys) {
  for (final k in keys) {
    final v = d[k]?.toString().trim() ?? '';
    if (v.isNotEmpty) return v;
  }
  return '';
}

Future<_EmployerNames> _loadEmployerNames(
    String employerId,
    String fallbackCompany,
    ) async {
  if (employerId.isEmpty) return _EmployerNames('', fallbackCompany);
  final cached = _namesCache[employerId];
  if (cached != null) return cached;
  try {
    final db = FirebaseFirestore.instance;
    final results = await Future.wait([
      db.collection('users').doc(employerId).get(),
      db.collection('employers').doc(employerId).get(),
    ]);
    final user = results[0].data() ?? <String, dynamic>{};
    final employer = results[1].data() ?? <String, dynamic>{};

    String personFrom(Map<String, dynamic> d) {
      final full = '${_t(d, ['first_name'])} ${_t(d, ['last_name'])}'.trim();
      return full.isNotEmpty ? full : _t(d, ['owner_name', 'full_name']);
    }

    var person = personFrom(user);
    if (person.isEmpty) person = personFrom(employer);

    var company =
    _t(employer, ['company_name', 'business_name', 'company', 'name']);
    if (company.isEmpty) company = fallbackCompany;

    return _namesCache[employerId] = _EmployerNames(person, company);
  } catch (_) {
    return _EmployerNames('', fallbackCompany);
  }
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
    final companyName = c['employer_name']?.toString() ?? 'Datore di lavoro';
    final last = c['last_message']?.toString() ?? '';
    final employerId = c['employer_id']?.toString() ?? '';
    final fromList = CryptoService.peerOf(c, _uid);
    final peer = fromList.isEmpty ? employerId : fromList;

    return FutureBuilder<_EmployerNames>(
      future: _loadEmployerNames(peer, companyName),
      builder: (context, snap) {
        final person = snap.data?.person ?? '';
        final name = person.isNotEmpty ? person : companyName;
        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatPage(
                conversationId: c['id'].toString(),
                employerName: companyName,
                employerId: peer,
              ),
            ),
          ),
          child: Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border, width: 1.2),
            ),
            child: Row(
              children: [
                _avatar(name, 56),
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
                          color: _navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      DecryptedText(
                        value: last,
                        peerId: peer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.montserrat(
                          fontSize: 13.5,
                          color: _navy,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatTime(c['last_message_at']),
                      style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
                    ),
                    const SizedBox(height: 4),
                    const Icon(Icons.chevron_right_rounded, color: _navy, size: 28),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _listCard(List<Map<String, dynamic>> list) {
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
        children: [
          Row(
            children: [
              const Icon(Icons.chat_bubble_outline_rounded,
                  color: _navy, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'I tuoi messaggi',
                  style: GoogleFonts.montserrat(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
              ),
            ],
          ),
          ...list.map((c) => _item(context, c)),
        ],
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
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Messaggi',
                      style: GoogleFonts.montserrat(
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rispondi ai datori di lavoro che ti hanno contattato.',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        height: 1.4,
                        color: _muted,
                      ),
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
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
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
                            fontSize: 12,
                            color: _grey,
                          ),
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
                        style: GoogleFonts.montserrat(
                          fontSize: 13,
                          color: _grey,
                        ),
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    children: [_listCard(list)],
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
  late final Future<_EmployerNames> _names = _peer.then(
        (p) => _loadEmployerNames(p, widget.employerName),
  );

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

  void _openProfileChooser(String peer) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: _line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.person_rounded, color: _navy),
                title: Text(
                  'Profilo del datore',
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
                trailing:
                const Icon(Icons.chevron_right_rounded, color: _grey),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => EmployerPersonViewer(employerId: peer),
                  ));
                },
              ),
              ListTile(
                leading: const Icon(Icons.business_rounded, color: _navy),
                title: Text(
                  "Profilo dell'azienda",
                  style: GoogleFonts.montserrat(
                    fontWeight: FontWeight.w600,
                    color: _navy,
                  ),
                ),
                trailing:
                const Icon(Icons.chevron_right_rounded, color: _grey),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => EmployerProfileViewer(employerId: peer),
                  ));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEncryptionInfo() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: _line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: _navy,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_rounded, color: _gold, size: 30),
              ),
              const SizedBox(height: 16),
              Text(
                'Chat crittografata end-to-end',
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'I messaggi di questa conversazione sono protetti con crittografia end-to-end: solo tu e il tuo interlocutore potete leggerli.',
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 13.5,
                  height: 1.5,
                  color: _grey,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(sheetCtx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _gold,
                    foregroundColor: _navy,
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Ho capito',
                    style: GoogleFonts.montserrat(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(Map<String, dynamic> m, String peer) {
    final mine = m['sender_id'] == _uid;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        constraints:
        BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Column(
          crossAxisAlignment:
          mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: mine ? _navy : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(mine ? 20 : 4),
                  bottomRight: Radius.circular(mine ? 4 : 20),
                ),
                border: mine ? null : Border.all(color: _line, width: 1.2),
              ),
              child: DecryptedText(
                value: m['text']?.toString() ?? '',
                peerId: peer,
                style: GoogleFonts.montserrat(
                  fontSize: 15,
                  height: 1.4,
                  color: mine ? Colors.white : _navy,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (mine) ...[
                  const Icon(Icons.check_rounded, color: _gold, size: 16),
                  const SizedBox(width: 4),
                ],
                Text(
                  _formatTime(m['created_at']),
                  style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
                ),
              ],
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
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 18),
        child: FutureBuilder<_EmployerNames>(
          future: _names,
          builder: (context, snap) {
            final person = snap.data?.person ?? '';
            final title = person.isNotEmpty ? person : widget.employerName;
            return Stack(
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _avatar(title, 72, color: _navySoft),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () async {
                                final peer = await _peer;
                                if (peer.isEmpty || !mounted) return;
                                _openProfileChooser(peer);
                              },
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.montserrat(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  decoration: TextDecoration.underline,
                                  decorationColor: _gold,
                                  decorationThickness: 2,
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _showEncryptionInfo,
                            child: const Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.lock_rounded,
                                color: _gold,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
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
          _chatHeader(),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: ClipRRect(
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(32)),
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
                                fontSize: 12,
                                color: _grey,
                              ),
                            ),
                          );
                        }
                        final docs = snap.data?.docs ?? [];
                        return ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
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
            decoration: const BoxDecoration(
              color: _bg,
              border: Border(top: BorderSide(color: _line, width: 1.2)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        cursorColor: _navy,
                        style: GoogleFonts.montserrat(
                          fontSize: 15,
                          color: _navy,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Scrivi un messaggio...',
                          hintStyle: GoogleFonts.montserrat(
                            fontSize: 15,
                            color: _grey,
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide:
                            const BorderSide(color: _line, width: 1.2),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30),
                            borderSide:
                            const BorderSide(color: _navy, width: 1.5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _send,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(
                          color: _gold,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.send_rounded,
                          color: _navy,
                          size: 22,
                        ),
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