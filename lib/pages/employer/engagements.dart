import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';

class EngagementsEmployer extends StatefulWidget {
  const EngagementsEmployer({super.key});

  @override
  State<EngagementsEmployer> createState() => _EngagementsEmployerState();
}

class _EngagementsEmployerState extends State<EngagementsEmployer> {
  static const _filters = ['In corso', 'Conclusi', 'Tutti'];
  String _filter = 'In corso';

  late final Query<Map<String, dynamic>> _query =
  FirebaseFirestore.instance
      .collection('engagements')
      .where('employer_id',
      isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '')
      .orderBy('created_at', descending: true);

  bool _isActive(Map<String, dynamic> e) {
    final s = norm(e['status']);
    return s != 'completed' && s != 'cancelled' && s != 'closed';
  }

  String _statusLabel(Map<String, dynamic> e) {
    switch (norm(e['status'])) {
      case 'completed':
        return 'Concluso';
      case 'cancelled':
        return 'Annullato';
      case 'closed':
        return 'Chiuso';
      default:
        return 'In corso';
    }
  }

  Widget _item(Map<String, dynamic> e) {
    final active = _isActive(e);
    final jobTitle = firstText(e, ['job_title', 'title']);
    final date = formatDate(e['date'] ?? e['created_at']);
    final subtitle = [jobTitle, date].where((s) => s.isNotEmpty).join(' · ');
    return WorkerName(
      workerId: e['worker_id']?.toString(),
      fallback: firstText(e, ['worker_name'], 'Lavoratore'),
      builder: (context, name) => ItemCard(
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
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        height: 1.35,
                        color: kGrey,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            pill(
              _statusLabel(e),
              active ? const Color(0xFFDDF3E6) : kIconBg,
              active ? kGreen : kGrey,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Ingaggi',
      subtitle: 'I lavoratori ingaggiati dalla tua azienda.',
      showBack: true,
      child: Column(
        children: [
          FilterChips(
            options: _filters,
            selected: _filter,
            onChanged: (f) => setState(() => _filter = f),
          ),
          Expanded(
            child: QueryList(
              query: _query,
              emptyText: _filter == 'In corso'
                  ? 'Nessun ingaggio in corso.'
                  : _filter == 'Conclusi'
                  ? 'Nessun ingaggio concluso.'
                  : 'Nessun ingaggio.',
              where: (e) =>
              _filter == 'Tutti' || (_filter == 'In corso') == _isActive(e),
              sort: (a, b) {
                final ta = a['date'] ?? a['created_at'];
                final tb = b['date'] ?? b['created_at'];
                if (ta is! Timestamp) return 1;
                if (tb is! Timestamp) return -1;
                return tb.compareTo(ta);
              },
              itemBuilder: (context, e) => _item(e),
            ),
          ),
        ],
      ),
    );
  }
}
