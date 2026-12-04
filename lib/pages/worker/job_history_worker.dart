import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/job_status.dart';
import 'package:r8ed/widgets/app_filter_chips.dart';
import 'package:r8ed/widgets/app_list_state.dart';

enum _S { pending, accepted, completed, cancelled, expired }

class _Item {
  final Map<String, dynamic> eng;
  final Map<String, dynamic>? job;
  final String employerName;
  final _S state;
  _Item(this.eng, this.job, this.employerName, this.state);
}

class JobHistoryPage extends StatefulWidget {
  const JobHistoryPage({super.key});

  @override
  State<JobHistoryPage> createState() => _JobHistoryPageState();
}

class _JobHistoryPageState extends State<JobHistoryPage> {
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _muted = Color(0xFFB4BED3);
  static const _border = Color(0xFF9AA0B5);

  _S? _filter; // null = Tutti
  Stream<List<_Item>>? _stream;
  String? _uid;

  static const _filters = <(_S?, String)>[
    (null, 'Tutti'),
    (_S.pending, 'Da accettare'),
    (_S.accepted, 'In attesa'),
    (_S.completed, 'Completati'),
    (_S.cancelled, 'Annullati'),
    (_S.expired, 'Scaduti'),
  ];

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    if (_uid != null) {
      _stream = FirebaseFirestore.instance
          .collection('engagements')
          .where('worker_id', isEqualTo: _uid)
          .snapshots()
          .asyncMap((s) => _load(s.docs.map((d) => d.data()).toList()));
    }
  }

  Future<void> _refresh() async {
    final uid = _uid;
    if (uid == null) return;
    final query = FirebaseFirestore.instance
        .collection('engagements')
        .where('worker_id', isEqualTo: uid);
    await query.get(const GetOptions(source: Source.server));
    if (!mounted) return;
    setState(() {
      _stream = query.snapshots().asyncMap(
        (snapshot) => _load(snapshot.docs.map((doc) => doc.data()).toList()),
      );
    });
  }

  Future<Map<String, dynamic>?> _get(String col, String id) async {
    if (id.isEmpty) return null;
    try {
      final d = await FirebaseFirestore.instance.collection(col).doc(id).get();
      return d.data();
    } catch (_) {
      return null;
    }
  }

  static String _employerName(Map<String, dynamic>? e) {
    if (e == null) return '';
    for (final k in [
      'company_name',
      'business_name',
      'name',
      'employer_name',
    ]) {
      final v = e[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  _S _state(Map<String, dynamic> eng, Map<String, dynamic>? job) {
    final es = (eng['status'] ?? '').toString().trim().toLowerCase();
    final js = job == null ? '' : jobStatus(job);

    if (es == 'cancelled' ||
        es == 'canceled' ||
        es == 'annullato' ||
        js == 'cancelled') {
      return _S.cancelled;
    }
    if (es == 'completed' || es == 'completato') return _S.completed;

    final assigned = job != null && assignedWorkerIds(job).contains(_uid);
    if (js == 'completed') return assigned ? _S.completed : _S.expired;
    return assigned ? _S.accepted : _S.pending;
  }

  Future<List<_Item>> _load(List<Map<String, dynamic>> engs) async {
    final jobIds = engs.map((e) => (e['job_id'] ?? '').toString()).toSet();
    final empIds = engs.map((e) => (e['employer_id'] ?? '').toString()).toSet();

    final jobs = <String, Map<String, dynamic>?>{};
    final emps = <String, Map<String, dynamic>?>{};
    await Future.wait([
      for (final id in jobIds) _get('jobs', id).then((v) => jobs[id] = v),
      for (final id in empIds) _get('employers', id).then((v) => emps[id] = v),
    ]);

    final items = engs.map((e) {
      final job = jobs[(e['job_id'] ?? '').toString()];
      final emp = emps[(e['employer_id'] ?? '').toString()];
      return _Item(e, job, _employerName(emp), _state(e, job));
    }).toList();

    items.sort((a, b) {
      final da =
          _date(a.job?['date']) ??
          _date(a.eng['date']) ??
          _date(a.eng['created_at']) ??
          DateTime(1970);
      final db =
          _date(b.job?['date']) ??
          _date(b.eng['date']) ??
          _date(b.eng['created_at']) ??
          DateTime(1970);
      return db.compareTo(da);
    });
    return items;
  }

  static ({String label, Color color, IconData icon}) _style(_S s) {
    switch (s) {
      case _S.pending:
        return (
          label: 'Da accettare',
          color: const Color(0xFFE0A100),
          icon: Icons.hourglass_top_rounded,
        );
      case _S.accepted:
        return (
          label: 'In attesa',
          color: const Color(0xFF1E6FD9),
          icon: Icons.check_circle_outline_rounded,
        );
      case _S.completed:
        return (
          label: 'Completato',
          color: const Color(0xFF2E7D32),
          icon: Icons.verified_rounded,
        );
      case _S.cancelled:
        return (
          label: 'Annullato',
          color: const Color(0xFFD64545),
          icon: Icons.cancel_rounded,
        );
      case _S.expired:
        return (label: 'Scaduto', color: _grey, icon: Icons.event_busy_rounded);
    }
  }

  static DateTime? _date(dynamic v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  static String _fmt(DateTime? d) {
    if (d == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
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
              padding: const EdgeInsets.fromLTRB(8, 4, 24, 14),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      color: _muted,
                      size: 34,
                    ),
                  ),
                  Text(
                    'Storico lavori',
                    style: GoogleFonts.montserrat(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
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
                color: _bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                child: _stream == null
                    ? const Center(child: Text('Utente non autenticato'))
                    : StreamBuilder<List<_Item>>(
                        stream: _stream,
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return RefreshIndicator(
                              color: _gold,
                              onRefresh: _refresh,
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height:
                                        MediaQuery.sizeOf(context).height * .6,
                                    child: Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: const AppListState(
                                          title:
                                              'Impossibile caricare lo storico',
                                          subtitle:
                                              'Aggiorna la pagina e riprova.',
                                          icon: Icons.cloud_off_outlined,
                                          isError: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          if (!snap.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final all = snap.data!;
                          final counts = <_S?, int>{null: all.length};
                          for (final i in all) {
                            counts[i.state] = (counts[i.state] ?? 0) + 1;
                          }
                          final shown = _filter == null
                              ? all
                              : all.where((i) => i.state == _filter).toList();

                          return Column(
                            children: [
                              _filterBar(counts),
                              Expanded(
                                child: shown.isEmpty
                                    ? Center(
                                        child: RefreshIndicator(
                                          color: _gold,
                                          onRefresh: _refresh,
                                          child: ListView(
                                            physics:
                                                const AlwaysScrollableScrollPhysics(),
                                            children: [
                                              SizedBox(
                                                height:
                                                    MediaQuery.sizeOf(
                                                      context,
                                                    ).height *
                                                    .6,
                                                child: Center(
                                                  child: Text(
                                                    'Nessun lavoro trovato',
                                                    style:
                                                        GoogleFonts.montserrat(
                                                          color: _grey,
                                                          fontSize: 15,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    : RefreshIndicator(
                                        color: _gold,
                                        onRefresh: _refresh,
                                        child: ListView.separated(
                                          physics:
                                              const AlwaysScrollableScrollPhysics(),
                                          padding: const EdgeInsets.fromLTRB(
                                            20,
                                            8,
                                            20,
                                            32,
                                          ),
                                          itemCount: shown.length,
                                          separatorBuilder: (_, _) =>
                                              const SizedBox(height: 12),
                                          itemBuilder: (_, i) =>
                                              _card(shown[i]),
                                        ),
                                      ),
                              ),
                            ],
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

  Widget _filterBar(Map<_S?, int> counts) {
    final options = _filters.map((filter) => filter.$2).toList();
    final selected = _filters.firstWhere((filter) => filter.$1 == _filter).$2;
    return AppFilterChips(
      options: options,
      selected: selected,
      counts: {
        for (final (value, label) in _filters) label: counts[value] ?? 0,
      },
      onChanged: (label) {
        final selectedFilter = _filters.firstWhere(
          (filter) => filter.$2 == label,
        );
        setState(() => _filter = selectedFilter.$1);
      },
    );
  }

  Widget _card(_Item it) {
    final style = _style(it.state);
    final title =
        (it.eng['job_title'] ?? it.job?['title'] ?? 'Lavoro senza titolo')
            .toString();
    final date = _date(it.job?['date']) ?? _date(it.eng['date']);
    final dim = it.state == _S.cancelled || it.state == _S.expired;

    return Container(
      padding: const EdgeInsets.all(16),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.montserrat(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: dim ? _grey : _navy,
                    decoration: it.state == _S.cancelled
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: style.color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(style.icon, size: 14, color: style.color),
                    const SizedBox(width: 4),
                    Text(
                      style.label,
                      style: GoogleFonts.montserrat(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: style.color,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (it.employerName.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              it.employerName,
              style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded, size: 14, color: _grey),
              const SizedBox(width: 6),
              Text(
                _fmt(date),
                style: GoogleFonts.montserrat(fontSize: 12.5, color: _grey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
