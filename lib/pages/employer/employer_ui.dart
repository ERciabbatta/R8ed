import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const kBg = Color(0xFFF4F5F8);
const kNavy = Color(0xFF0B1A3A);
const kGold = Color(0xFFE6B84E);
const kGrey = Color(0xFF7A8499);
const kLine = Color(0xFFE3E6EE);
const kMuted = Color(0xFFB4BED3);
const kIconBg = Color(0xFFEAEEF7);
const kGreen = Color(0xFF2E9E6B);

const _months = [
  'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu',
  'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic',
];

String norm(dynamic v) => v?.toString().trim().toLowerCase() ?? '';

String firstText(Map<String, dynamic> m, List<String> keys,
    [String fallback = '']) {
  for (final k in keys) {
    final v = m[k]?.toString().trim() ?? '';
    if (v.isNotEmpty) return v;
  }
  return fallback;
}

String formatDate(dynamic v) {
  if (v is! Timestamp) return '';
  final d = v.toDate();
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String ago(dynamic v) {
  if (v is! Timestamp) return '';
  final diff = DateTime.now().difference(v.toDate());
  if (diff.inMinutes < 1) return 'ora';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m fa';
  if (diff.inHours < 24) return '${diff.inHours}h fa';
  return '${diff.inDays}g fa';
}

int byNewest(Map<String, dynamic> a, Map<String, dynamic> b,
    [String key = 'created_at']) {
  final ta = a[key];
  final tb = b[key];
  if (ta is! Timestamp && tb is! Timestamp) return 0;
  if (ta is! Timestamp) return -1;
  if (tb is! Timestamp) return 1;
  return tb.compareTo(ta);
}

Map<String, dynamic> normalizeReview(Map<String, dynamic> review) {
  return {
    'rating': review['score'] ?? review['rating'],
    'text': firstText(review, ['text', 'comment']),
    'author': firstText(review, ['author', 'reviewer_name']),
    'place': firstText(review, ['place']),
    'date': review['date'] ?? review['created_at'],
  };
}

List<Map<String, dynamic>> newestReviews(
    Iterable<Map<String, dynamic>> reviews) {
  return reviews.map(normalizeReview).toList()
    ..sort((a, b) => byNewest(a, b, 'date'));
}

Widget initialsAvatar(String name, double size) {
  final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
  final letters = parts.take(2).map((e) => e[0]).join().toUpperCase();
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(color: kNavy, shape: BoxShape.circle),
    child: Text(
      letters.isEmpty ? '?' : letters,
      style: GoogleFonts.montserrat(
        fontSize: size * 0.36,
        fontWeight: FontWeight.w800,
        color: kGold,
      ),
    ),
  );
}

Widget pill(String text, Color bg, Color fg) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: GoogleFonts.montserrat(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: fg,
      ),
    ),
  );
}

IconData activityIcon(String? type) {
  switch (type) {
    case 'candidates':
      return Icons.person_rounded;
    case 'hired':
      return Icons.description_rounded;
    case 'application':
      return Icons.layers_rounded;
    case 'review':
      return Icons.star_rounded;
    default:
      return Icons.notifications_rounded;
  }
}

Widget activityRow(Map<String, dynamic> item) {
  final type = item['type'] as String?;
  final subtitle = item['body'] ?? item['subtitle'];
  return Row(
    children: [
      Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: kIconBg,
          shape: BoxShape.circle,
        ),
        child: Icon(
          activityIcon(type),
          color: type == 'review' || type == 'application' ? kGold : kNavy,
          size: 20,
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item['title']?.toString() ?? '',
              style: GoogleFonts.montserrat(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: kNavy,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle?.toString() ?? '',
              style: GoogleFonts.montserrat(fontSize: 12, color: kGrey),
            ),
          ],
        ),
      ),
      Text(
        ago(item['created_at']),
        style: GoogleFonts.montserrat(fontSize: 11, color: kGrey),
      ),
    ],
  );
}

class PageShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBack;
  final List<Widget> actions;
  final Widget child;

  const PageShell({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = false,
    this.actions = const [],
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNavy,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(showBack ? 8 : 20, 8, 8, 18),
              child: Row(
                children: [
                  if (showBack)
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.chevron_left_rounded,
                          color: Colors.white, size: 30),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.montserrat(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            style: GoogleFonts.montserrat(
                                fontSize: 12, color: kMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          ),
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
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ItemCard extends StatelessWidget {
  final Widget child;
  const ItemCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B1A3A),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class FilterChips extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onChanged;

  const FilterChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        children: options.map((o) {
          final on = o == selected;
          return GestureDetector(
            onTap: () => onChanged(o),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? kNavy : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: on ? kNavy : kLine),
              ),
              child: Text(
                o,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : kNavy,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Elenco in tempo reale di una query, con filtro e ordinamento lato app.
class QueryList extends StatelessWidget {
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final String emptyText;
  final bool Function(Map<String, dynamic>)? where;
  final int Function(Map<String, dynamic>, Map<String, dynamic>)? sort;
  final Widget Function(BuildContext, Map<String, dynamic>) itemBuilder;

  const QueryList({
    super.key,
    required this.stream,
    required this.emptyText,
    required this.itemBuilder,
    this.where,
    this.sort,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Errore: ${snap.error}',
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey),
              ),
            ),
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        var items = snap.data!.docs
            .map((d) => {...d.data(), 'id': d.id})
            .toList();
        if (where != null) items = items.where(where!).toList();
        if (sort != null) items.sort(sort);
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                emptyText,
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(fontSize: 13, color: kGrey),
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: items.length,
          itemBuilder: (context, i) => itemBuilder(context, items[i]),
        );
      },
    );
  }
}

/// Legge il nome di un lavoratore da workers/{id} (una sola volta).
class WorkerName extends StatefulWidget {
  final String? workerId;
  final String fallback;
  final Widget Function(BuildContext, String name) builder;

  const WorkerName({
    super.key,
    required this.workerId,
    required this.fallback,
    required this.builder,
  });

  @override
  State<WorkerName> createState() => _WorkerNameState();
}

class _WorkerNameState extends State<WorkerName> {
  late final Future<String> _future = _load();

  Future<String> _load() async {
    final id = widget.workerId;
    if (id == null || id.isEmpty) return widget.fallback;
    try {
      final d = await FirebaseFirestore.instance
          .collection('workers')
          .doc(id)
          .get();
      final m = d.data() ?? {};
      final name = firstText(m, ['full_name', 'name']);
      if (name.isNotEmpty) return name;
      final full =
      '${firstText(m, ['first_name'])} ${firstText(m, ['last_name'])}'
          .trim();
      return full.isEmpty ? widget.fallback : full;
    } catch (_) {
      return widget.fallback;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _future,
      initialData: widget.fallback,
      builder: (context, snap) =>
          widget.builder(context, snap.data ?? widget.fallback),
    );
  }
}

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: kGold, size: 22),
          const SizedBox(width: 12),
          Text(
            label,
            style: GoogleFonts.montserrat(fontSize: 12, color: kGrey),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.montserrat(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: kNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}