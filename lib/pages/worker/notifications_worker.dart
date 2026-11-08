import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class NotificationsWorker extends StatefulWidget {
  const NotificationsWorker({super.key});

  @override
  State<NotificationsWorker> createState() => _NotificationsWorkerState();
}

class _NotificationsWorkerState extends State<NotificationsWorker> {
  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _navyLight = Color(0xFF1B2A4F);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);
  static const _red = Color(0xFFE5484D);

  static const _months = [
    'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu',
    'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic',
  ];

  static const _filters = ['Tutte', 'Match', 'Lavori', 'Recensioni', 'Sistema'];

  // tipo notifica -> filtro
  static const _categoryOf = {
    'match': 'Match',
    'proposal_accepted': 'Lavori',
    'proposal_rejected': 'Lavori',
    'checkin': 'Lavori',
    'opportunity': 'Lavori',
    'review': 'Recensioni',
    'document': 'Sistema',
    'system': 'Sistema',
  };

  // tipo notifica -> (icona, sfondo, colore icona)
  static const _styles = {
    'match': (Icons.star_border_rounded, Color(0xFFF6E3A8), Color(0xFF8A6A12)),
    'proposal_accepted':
    (Icons.work_outline_rounded, Color(0xFFDCEBFF), Color(0xFF2F5FA8)),
    'proposal_rejected':
    (Icons.close_rounded, Color(0xFFFFE1E1), Color(0xFFD64545)),
    'checkin':
    (Icons.event_available_outlined, Color(0xFFDDF3E6), Color(0xFF2E9E6B)),
    'review': (Icons.star_rounded, Color(0xFFFFE5D0), Color(0xFFE07B2A)),
    'opportunity':
    (Icons.campaign_outlined, Color(0xFFDCEBFF), Color(0xFF2F5FA8)),
    'document':
    (Icons.description_outlined, Color(0xFFE6EAF2), Color(0xFF0B1A3A)),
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
        margin: const EdgeInsets.only(right: 8),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: selected ? Colors.white : _navyLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? _navy : Colors.white,
                ),
              ),
            ),
            if (badge > 0)
              Positioned(
                right: -4,
                top: -6,
                child: Container(
                  constraints:
                  const BoxConstraints(minWidth: 18, minHeight: 18),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: _red,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    badge > 9 ? '9+' : '$badge',
                    style: GoogleFonts.montserrat(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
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

  Widget _item(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final n = doc.data();
    final unread = n['read'] != true;
    final style = _styles[n['type']] ??
        (Icons.notifications_none_rounded,
        const Color(0xFFE6EAF2),
        const Color(0xFF0B1A3A));

    return InkWell(
      onTap: unread ? () => _markRead(doc.id) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: style.$2, shape: BoxShape.circle),
              child: Icon(style.$1, color: style.$3, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n['title']?.toString() ?? '',
                    style: GoogleFonts.montserrat(
                      fontSize: 14,
                      fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    n['body']?.toString() ?? '',
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      color: _grey,
                      height: 1.35,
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
                  _formatTime(n['created_at']),
                  style: GoogleFonts.montserrat(fontSize: 11, color: _grey),
                ),
                const SizedBox(height: 8),
                if (unread)
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: _red,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ],
        ),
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
          final all = [...(snap.data?.docs ?? [])];
          // dalla più recente; created_at ancora nullo = appena creata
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
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 14),
                  child: Row(
                    children: [
                      const SizedBox(width: 48),
                      Expanded(
                        child: Text(
                          'Notifiche',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Segna tutte come lette',
                        onPressed: _markAllRead,
                        icon: const Icon(Icons.done_all_rounded,
                            color: Colors.white, size: 22),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 6, 12, 0),
                  children: _filters
                      .map((f) =>
                      _chip(f, f == 'Tutte' ? 0 : unreadByFilter[f] ?? 0))
                      .toList(),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: _bg,
                    borderRadius:
                    BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: ClipRRect(
                    borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                    child: snap.hasError
                        ? Center(
                      child: Text(
                        'Errore: ${snap.error}',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(
                            fontSize: 12, color: _grey),
                      ),
                    )
                        : snap.connectionState == ConnectionState.waiting &&
                        !snap.hasData
                        ? const Center(child: CircularProgressIndicator())
                        : shown.isEmpty
                        ? _empty()
                        : ListView.separated(
                      padding:
                      const EdgeInsets.symmetric(vertical: 8),
                      itemCount: shown.length,
                      separatorBuilder: (_, __) => const Divider(
                          height: 1, color: _line),
                      itemBuilder: (context, i) =>
                          _item(shown[i]),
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