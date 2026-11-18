import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/worker/create_service_card.dart';

class MyServiceCards extends StatefulWidget {
  const MyServiceCards({super.key});

  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _chip = Color(0xFFF0F1F5);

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
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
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
                color: Colors.red,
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
      messenger.showSnackBar(
        const SnackBar(content: Text('Scheda eliminata')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Errore: $e')),
      );
    }
  }

  ({Color bg, Color fg}) _levelColors(String level) {
    switch (level) {
      case 'Pro':
        return (bg: const Color(0xFFE6E0FF), fg: const Color(0xFF5B3FB5));
      case 'Elite':
        return (bg: const Color(0xFFF6E3A8), fg: const Color(0xFF8A6A12));
      default:
        return (bg: const Color(0xFFDCEBFF), fg: const Color(0xFF2F5FA8));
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
        return Icon(icon, color: MyServiceCards._gold, size: 16);
      }),
    );
  }

  Widget _photo(String? url) {
    return Container(
      width: 84,
      height: 100,
      decoration: BoxDecoration(
        color: MyServiceCards._navy,
        borderRadius: BorderRadius.circular(14),
        image: url != null && url.isNotEmpty
            ? DecorationImage(
          image: ResizeImage(
            NetworkImage(url),
            width: 168,
            height: 200,
          ),
          fit: BoxFit.cover,
        )
            : null,
      ),
      child: url != null && url.isNotEmpty
          ? null
          : const Icon(Icons.workspace_premium_outlined,
          color: MyServiceCards._gold, size: 32),
    );
  }

  Widget _item(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final card = doc.data();
    final active = card['active'] != false;
    final level = card['level']?.toString() ?? '';
    final colors = _levelColors(level);
    final rating = (card['rating_average'] as num?)?.toDouble();
    final count = (card['reviews_count'] as num?)?.toInt() ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B1A3A),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _photo(card['photo_url'] as String?),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card['name']?.toString() ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.montserrat(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: MyServiceCards._navy,
                  ),
                ),
                const SizedBox(height: 6),
                if (level.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.bg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      level,
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.fg,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  _price(card),
                  style: GoogleFonts.montserrat(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: MyServiceCards._navy,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _stars(rating ?? 0),
                    const SizedBox(width: 6),
                    Text(
                      rating == null
                          ? 'Nuova'
                          : '${rating.toStringAsFixed(1)} ($count)',
                      style: GoogleFonts.montserrat(
                        fontSize: 11,
                        color: MyServiceCards._grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Modifica',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CreateServiceCard(
                          cardId: doc.id,
                          initialData: card,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined,
                        color: MyServiceCards._navy, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Elimina',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _confirmDelete(
                      doc.id,
                      card['name']?.toString() ?? '',
                    ),
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.red, size: 20),
                  ),
                ],
              ),
              Switch(
                value: active,
                onChanged: (v) => _toggle(doc.id, v),
                thumbColor: const WidgetStatePropertyAll(Colors.white),
                trackColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                      ? MyServiceCards._navy
                      : const Color(0xFFD5D8E0),
                ),
                trackOutlineColor:
                const WidgetStatePropertyAll(Colors.transparent),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photo = FirebaseAuth.instance.currentUser?.photoURL;

    return Scaffold(
      backgroundColor: MyServiceCards._navy,
      floatingActionButton: FloatingActionButton(
        backgroundColor: MyServiceCards._navy,
        shape: const CircleBorder(),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CreateServiceCard()),
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
      ),
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left_rounded,
                        color: Colors.white, size: 30),
                  ),
                  Expanded(
                    child: Center(
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.montserrat(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                          children: const [
                            TextSpan(text: 'R'),
                            TextSpan(
                              text: '8',
                              style: TextStyle(color: MyServiceCards._gold),
                            ),
                            TextSpan(text: 'ed'),
                          ],
                        ),
                      ),
                    ),
                  ),
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: MyServiceCards._chip,
                    backgroundImage: photo != null && photo.isNotEmpty
                        ? ResizeImage(
                      NetworkImage(photo),
                      width: 64,
                      height: 64,
                    )
                        : null,
                    child: photo == null || photo.isEmpty
                        ? const Icon(Icons.person, color: MyServiceCards._navy, size: 18)
                        : null,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Le mie Service Cards',
                    style: GoogleFonts.montserrat(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Le tue competenze, più opportunità.',
                    style: GoogleFonts.montserrat(
                      fontSize: 13,
                      color: Colors.white,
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
                color: MyServiceCards._bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                            fontSize: 13, color: MyServiceCards._grey),
                      ),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                    children: docs.map(_item).toList(),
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