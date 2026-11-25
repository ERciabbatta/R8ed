import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_ios_widgets/liquid_glass_ios_widgets.dart';
import 'package:google_fonts/google_fonts.dart';

class NotificationsWorker extends StatefulWidget {
  const NotificationsWorker({super.key});

  @override
  State<NotificationsWorker> createState() => _NotificationsWorkerState();
}

class _NotificationsWorkerState extends State<NotificationsWorker> {
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _navyLight = Color(0xFF1B2A4F);
  static const _grey = Color(0xFF6B7385);
  static const _red = Color(0xFFD64545);
  static const _checkAll = Color(0xFF7FA6D9);
  static const _muted = Color(0xFFB4BED3);
  static const _border = Color(0xFF9AA0B5);
  static const double kBottomNavHeight = 90;

  static const _months = [
    'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu',
    'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic',
  ];

  static const _filters = ['Tutte', 'Match', 'Lavori', 'Recensioni', 'Sistema'];

  static const _categoryOf = {
    'match': 'Match',
    'proposal_accepted': 'Match',
    'proposal_rejected': 'Lavori',
    'checkin': 'Lavori',
    'opportunity': 'Lavori',
    'review': 'Recensioni',
    'document': 'Sistema',
    'system': 'Sistema',
  };

  static const _styles = {
    'match': (Icons.star_rounded, Color(0xFFF6E3A8), Color(0xFFD9A81E)),
    'proposal_accepted':
    (Icons.work_rounded, Color(0xFFDCEBFF), Color(0xFF4A86D8)),
    'proposal_rejected':
    (Icons.close_rounded, Color(0xFFFFE1E1), Color(0xFFD64545)),
    'checkin':
    (Icons.event_available_rounded, Color(0xFFD8F0E2), Color(0xFF2E9E6B)),
    'review': (Icons.star_rounded, Color(0xFFFFE0CB), Color(0xFFF08A3C)),
    'opportunity':
    (Icons.campaign_rounded, Color(0xFFDCEBFF), Color(0xFF4A86D8)),
    'document':
    (Icons.description_rounded, Color(0xFFE6EAF2), Color(0xFF0B1A3A)),
  };

  String _filter = 'Tutte';
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _stream = FirebaseFirestore.instance
          .collection('notifications')
          .where('user_id', isEqualTo: uid)
          .snapshots();
    }
  }

  String _category(Map<String, dynamic> n) =>
      _categoryOf[n['type']] ?? 'Sistema';

  String _formatTime(dynamic v) {
    if (v is! Timestamp) return '';
    final d = v.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) {
      return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    if (diff == 1) return 'Ieri';
    return '${d.day} ${_months[d.month - 1]}';
  }

  Future<void> _markRead(String id) {
    return FirebaseFirestore.instance
        .collection('notifications')
        .doc(id)
        .update({'read': true});
  }

  Future<void> _markAllRead() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('notifications')
          .where('user_id', isEqualTo: uid)
          .where('read', isEqualTo: false)
          .get();
      if (snap.docs.isEmpty) return;
      final batch = FirebaseFirestore.instance.batch();
      for (final d in snap.docs) {
        batch.update(d.reference, {'read': true});
      }
      await batch.commit();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Errore: $e')));
    }
  }

  Widget _chip(String label, int badge) {
    final selected = _filter == label;
    return GestureDetector(
      onTap: () => setState(() => _filter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? Colors.white : _navyLight,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.montserrat(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: selected ? _navy : Colors.white,
              ),
            ),
            if (badge > 0) ...[
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _red,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  badge > 9 ? '9+' : '$badge',
                  style: GoogleFonts.montserrat(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _item(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final n = doc.data();
    final unread = n['read'] != true;
    final style = _styles[n['type']] ??
        (
        Icons.notifications_rounded,
        const Color(0xFFE6EAF2),
        const Color(0xFF0B1A3A),
        );

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: unread ? () => _markRead(doc.id) : null,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border, width: 1.2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(color: style.$2, shape: BoxShape.circle),
              child: Icon(style.$1, color: style.$3, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n['title']?.toString() ?? '',
                    style: GoogleFonts.montserrat(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    n['body']?.toString() ?? '',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      color: _navy,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTime(n['created_at']),
                    style: GoogleFonts.montserrat(fontSize: 14, color: _grey),
                  ),
                  if (unread) ...[
                    const SizedBox(width: 8),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: _red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listCard(List<QueryDocumentSnapshot<Map<String, dynamic>>> shown) {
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
          for (var i = 0; i < shown.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
              child: _item(shown[i]),
            ),
        ],
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Nessuna notifica.',
          style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snap) {
          final List<QueryDocumentSnapshot<Map<String, dynamic>>> all =
          [...(snap.data?.docs ?? [])];
          all.sort((a, b) {
            final ta = a.data()['created_at'];
            final tb = b.data()['created_at'];
            if (ta is! Timestamp) return -1;
            if (tb is! Timestamp) return 1;
            return tb.compareTo(ta);
          });

          final unreadByFilter = <String, int>{};
          for (final d in all) {
            if (d.data()['read'] != true) {
              final c = _category(d.data());
              unreadByFilter[c] = (unreadByFilter[c] ?? 0) + 1;
            }
          }

          final shown = _filter == 'Tutte'
              ? all
              : all.where((d) => _category(d.data()) == _filter).toList();

          return Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 12, 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notifiche',
                              style: GoogleFonts.montserrat(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Aggiornamenti su match, lavori e recensioni.',
                              style: GoogleFonts.montserrat(
                                fontSize: 13,
                                color: _muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (Theme.of(context).platform == TargetPlatform.iOS)
                        Tooltip(
                          message: 'Segna tutte come lette',
                          child: LiquidGlassButton.icon(
                            systemImage: 'checkmark',
                            style: LiquidGlassButtonStyle.glass,
                            foregroundColor: _checkAll,
                            iconSize: 26,
                            onPressed: _markAllRead,
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Segna tutte come lette',
                          onPressed: _markAllRead,
                          icon: const Icon(
                            Icons.done_all_rounded,
                            color: _checkAll,
                            size: 26,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
                  children: _filters
                      .map((f) =>
                      _chip(f, f == 'Tutte' ? 0 : unreadByFilter[f] ?? 0))
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: _bg,
                    borderRadius:
                    BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: ClipRRect(
                    borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(32)),
                    child: snap.hasError
                        ? Center(
                      child: Text(
                        'Errore: ${snap.error}',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(
                          fontSize: 12,
                          color: _grey,
                        ),
                      ),
                    )
                        : snap.connectionState == ConnectionState.waiting &&
                        !snap.hasData
                        ? const Center(child: CircularProgressIndicator())
                        : shown.isEmpty
                        ? _empty()
                        : ListView(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        24,
                        20,
                        24 + kBottomNavHeight + MediaQuery.of(context).padding.bottom,
                      ),
                      children: [_listCard(shown)],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}