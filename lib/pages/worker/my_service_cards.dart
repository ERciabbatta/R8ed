import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/worker/create_service_card.dart';
import 'package:r8ed/widgets/app_feedback.dart';

class MyServiceCards extends StatefulWidget {
  const MyServiceCards({super.key});

  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _goldSoft = Color(0xFFF6E3A8);
  static const _goldText = Color(0xFF7A5C00);
  static const _grey = Color(0xFF6B7385);
  static const _border = Color(0xFF9AA0B5);
  static const _muted = Color(0xFFB4BED3);
  static const _red = Color(0xFFD64545);

  @override
  State<MyServiceCards> createState() => _MyServiceCardsState();
}

class _MyServiceCardsState extends State<MyServiceCards> {
  Stream<QuerySnapshot<Map<String, dynamic>>>? _stream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('service_cards')
        .where('worker_id', isEqualTo: uid)
        .snapshots();
  }

  Future<void> _toggle(String id, bool value) {
    return FirebaseFirestore.instance
        .collection('service_cards')
        .doc(id)
        .update({'active': value});
  }

  /// Chiede conferma e, se confermato, elimina definitivamente la scheda.
  Future<void> _confirmDelete(String id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Eliminare la scheda?',
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: MyServiceCards._navy,
          ),
        ),
        content: Text(
          name.isEmpty
              ? 'L\'azione non si può annullare.'
              : 'Stai per eliminare "$name". L\'azione non si può annullare.',
          style: GoogleFonts.montserrat(
            fontSize: 13,
            color: MyServiceCards._grey,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Annulla',
              style: GoogleFonts.montserrat(color: MyServiceCards._grey),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Elimina',
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.w800,
                color: MyServiceCards._red,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('service_cards')
          .doc(id)
          .delete();
      showAppFeedback(
        context,
        'Scheda eliminata.',
        tone: AppFeedbackTone.success,
      );
    } catch (_) {
      showAppFeedback(
        context,
        'Non è stato possibile eliminare la scheda. Riprova.',
        tone: AppFeedbackTone.error,
      );
    }
  }

  ({Color bg, Color fg}) _levelColors(String level) {
    switch (level) {
      case 'Pro':
        return (bg: const Color(0xFF4A4590), fg: Colors.white);
      case 'Elite':
        return (bg: MyServiceCards._goldSoft, fg: MyServiceCards._goldText);
      default:
        return (bg: const Color(0xFFBFD6F7), fg: const Color(0xFF2F5FA8));
    }
  }

  String _price(Map<String, dynamic> card) {
    final amount = card['amount'];
    if (amount is! num) return '';
    final txt = amount == amount.roundToDouble()
        ? amount.toInt().toString()
        : amount.toStringAsFixed(2);
    switch (card['rate_type']) {
      case 'Prestazione':
        return '€ $txt/prestazione';
      case 'Budget':
        return '€ $txt totale';
      default:
        return '€ $txt/h';
    }
  }

  IconData _iconFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('bartender') || n.contains('barman')) {
      return Icons.local_bar_rounded;
    }
    if (n.contains('sommelier')) return Icons.wine_bar_rounded;
    if (n.contains('cameriere') || n.contains('sala')) {
      return Icons.room_service_rounded;
    }
    if (n.contains('cuoc') || n.contains('chef')) {
      return Icons.restaurant_rounded;
    }
    return Icons.workspace_premium_rounded;
  }

  Widget _stars(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final value = rating - i;
        final icon = value >= 0.75
            ? Icons.star_rounded
            : value >= 0.25
            ? Icons.star_half_rounded
            : Icons.star_outline_rounded;
        return Icon(icon, color: MyServiceCards._gold, size: 20);
      }),
    );
  }

  Widget _photo(String? url, String name) {
    final hasPhoto = url != null && url.isNotEmpty;
    return Container(
      width: 76,
      height: 76,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: MyServiceCards._navy,
        borderRadius: BorderRadius.circular(16),
        image: hasPhoto
            ? DecorationImage(
                image: ResizeImage(NetworkImage(url), width: 152, height: 152),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: hasPhoto
          ? null
          : Icon(_iconFor(name), color: MyServiceCards._gold, size: 38),
    );
  }

  Widget _pill(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: GoogleFonts.montserrat(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _item(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final card = doc.data();
    final name = card['name']?.toString() ?? '';
    final active = card['active'] != false;
    final level = card['level']?.toString() ?? '';
    final colors = _levelColors(level);
    final rating = (card['rating_average'] as num?)?.toDouble();
    final count = (card['reviews_count'] as num?)?.toInt() ?? 0;
    final price = _price(card);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MyServiceCards._border, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140B1A3A),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _photo(card['photo_url'] as String?, name),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.montserrat(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: MyServiceCards._navy,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CreateServiceCard(
                            cardId: doc.id,
                            initialData: card,
                          ),
                        ),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.edit_outlined,
                          color: MyServiceCards._navy,
                          size: 22,
                        ),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _confirmDelete(doc.id, name),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: MyServiceCards._red,
                          size: 22,
                        ),
                      ),
                    ),
                    Switch(
                      value: active,
                      onChanged: (v) => _toggle(doc.id, v),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      thumbColor: const WidgetStatePropertyAll(Colors.white),
                      trackColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? MyServiceCards._navy
                            : const Color(0xFFD5D8E0),
                      ),
                      trackOutlineColor: const WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (level.isNotEmpty) _pill(level, colors.bg, colors.fg),
                    if (rating == null)
                      _pill(
                        'Nuova',
                        MyServiceCards._goldSoft,
                        MyServiceCards._goldText,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    if (price.isNotEmpty)
                      Text(
                        price,
                        style: GoogleFonts.montserrat(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: MyServiceCards._navy,
                        ),
                      ),
                    if (rating != null)
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _stars(rating),
                          Text(
                            '${rating.toStringAsFixed(1)} ($count)',
                            style: GoogleFonts.montserrat(
                              fontSize: 13,
                              color: MyServiceCards._grey,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 38,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      height: 1,
    );
    return RichText(
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'R'),
          TextSpan(
            text: '8',
            style: base.copyWith(color: MyServiceCards._gold),
          ),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MyServiceCards._navy,
      floatingActionButton: FloatingActionButton(
        backgroundColor: MyServiceCards._navy,
        elevation: 4,
        shape: const CircleBorder(),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CreateServiceCard()),
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 32),
      ),
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: MyServiceCards._muted,
                      size: 34,
                    ),
                  ),
                  Expanded(child: Center(child: _logo())),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              children: [
                Text(
                  'Le mie Service Cards',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Le tue competenze, più opportunità.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    color: MyServiceCards._muted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: MyServiceCards._bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _stream(),
                  builder: (context, snap) {
                    final docs = snap.data?.docs ?? [];
                    if (snap.connectionState == ConnectionState.waiting &&
                        docs.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          'Nessuna Service Card.\nTocca + per crearne una.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.montserrat(
                            fontSize: 13,
                            color: MyServiceCards._grey,
                          ),
                        ),
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 100),
                      children: docs.map(_item).toList(),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
