import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/app_feedback.dart';
import 'package:r8ed/widgets/app_list_state.dart';
import 'package:r8ed/pages/employer/messages_employer.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/profile_viewer.dart';
import 'package:r8ed/widgets/job_status.dart';

const _proposalsCollection = 'proposals';
const _kRed = Color(0xFFD64545);

class JobDetailEmployer extends StatefulWidget {
  final String jobId;
  const JobDetailEmployer({super.key, required this.jobId});

  @override
  State<JobDetailEmployer> createState() => _JobDetailEmployerState();
}

class _JobDetailEmployerState extends State<JobDetailEmployer> {
  // Stessa palette di HomeWorker
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _goldDark = Color(0xFF7A5C00);
  static const _goldSoft = Color(0xFFFBE7A8);
  static const _grey = Color(0xFF4A5368);
  static const _border = Color(0xFF9AA0B5);
  static const _muted = Color(0xFFB4BED3);
  static const _red = Color(0xFFD64545);

  final _db = FirebaseFirestore.instance;

  late final DocumentReference<Map<String, dynamic>> _jobRef = _db
      .collection('jobs')
      .doc(widget.jobId);
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _jobStream = _jobRef
      .snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _propStream = _db
      .collection(_proposalsCollection)
      .where('job_id', isEqualTo: widget.jobId)
      .snapshots();

  bool _busy = false;

  String _jobState(Map<String, dynamic> j) {
    return jobStatus(j);
  }

  String _propState(Map<String, dynamic> p) {
    final s = norm(p['status']);
    if (s == 'accepted' || s == 'accettata' || s == 'assegnato')
      return 'accepted';
    if (s == 'rejected' || s == 'rifiutata' || s == 'cancelled')
      return 'rejected';
    return 'pending';
  }

  String _money(num v) => v.round().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );

  String _price(Map<String, dynamic> j) {
    final type = (j['pay_type'] ?? '').toString();
    final amount = j['amount'] is num ? j['amount'] as num : null;
    final budget = j['budget'] is num ? j['budget'] as num : null;
    switch (type) {
      case 'hourly':
        final total = budget == null ? '' : ' (tot. € ${_money(budget)})';
        return amount == null ? '' : '€ ${_money(amount)}/h$total';
      case 'performance':
        return amount == null ? '' : '€ ${_money(amount)} a prestazione';
      default:
        final v = budget ?? amount;
        return v == null ? '' : '€ ${_money(v)} fisso';
    }
  }

  String _level(Map<String, dynamic> j) {
    final l = firstText(j, ['level']);
    if (l.isEmpty) return '';
    return l[0].toUpperCase() + l.substring(1);
  }

  void _snack(String msg, {AppFeedbackTone tone = AppFeedbackTone.neutral}) {
    if (!mounted) return;
    showAppFeedback(context, msg, tone: tone);
  }

  Future<bool> _confirm(
    String title,
    String text,
    String action, {
    bool destructive = false,
  }) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          title,
          style: GoogleFonts.montserrat(
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
        content: Text(
          text,
          style: GoogleFonts.montserrat(fontSize: 14, color: _grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(
              'Annulla',
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.w700,
                color: _grey,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(
              action,
              style: GoogleFonts.montserrat(
                fontWeight: FontWeight.w800,
                color: destructive ? _red : _navy,
              ),
            ),
          ),
        ],
      ),
    );
    return r == true;
  }

  void _notify(
    WriteBatch b,
    String uid,
    String type,
    String title,
    String body,
  ) {
    if (uid.isEmpty) return;
    b.set(_db.collection('notifications').doc(), {
      'user_id': uid,
      'type': type,
      'title': title,
      'body': body,
      'read': false,
      'job_id': widget.jobId,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  String _workerOf(Map<String, dynamic> p) =>
      firstText(p, ['worker_id', 'user_id']);

  Future<void> _assign(
    Map<String, dynamic> job,
    Map<String, dynamic> chosen,
    List<Map<String, dynamic>> all,
  ) async {
    final workerId = _workerOf(chosen);
    if (workerId.isEmpty) {
      return _snack('Worker non valido.', tone: AppFeedbackTone.error);
    }
    final title = firstText(job, ['title', 'role'], 'Job');
    final assigned = assignedWorkerIds(job);
    final capacity = requiredWorkers(job);
    if (assigned.contains(workerId)) {
      return _snack(
        'Questo worker è già assegnato.',
        tone: AppFeedbackTone.error,
      );
    }
    if (assigned.length >= capacity) {
      return _snack(
        'Non ci sono più posti disponibili.',
        tone: AppFeedbackTone.error,
      );
    }
    final nextAssigned = [...assigned, workerId];
    final filled = nextAssigned.length >= capacity;
    final ok = await _confirm(
      'Assegna job',
      'Vuoi assegnare "$title" a questo worker? '
          '${filled ? 'Tutti i posti saranno coperti.' : 'Resteranno ${capacity - nextAssigned.length} posti disponibili.'}',
      'Assegna',
    );
    if (!ok) return;

    setState(() => _busy = true);
    try {
      final proposalRef = _db
          .collection(_proposalsCollection)
          .doc(chosen['id'].toString());
      final assignedCount = await _db.runTransaction<int>((tx) async {
        final jobSnap = await tx.get(_jobRef);
        final proposalSnap = await tx.get(proposalRef);
        if (!jobSnap.exists || !proposalSnap.exists) return -1;

        final currentJob = jobSnap.data() ?? <String, dynamic>{};
        final currentProposal = proposalSnap.data() ?? <String, dynamic>{};
        if (_propState(currentProposal) != 'pending') return -1;

        final currentAssigned = assignedWorkerIds(currentJob);
        final currentCapacity = requiredWorkers(currentJob);
        if (currentAssigned.contains(workerId) ||
            currentAssigned.length >= currentCapacity) {
          return -1;
        }

        final updatedAssigned = [...currentAssigned, workerId];
        tx.update(_jobRef, {
          'status': updatedAssigned.length >= currentCapacity
              ? 'matched'
              : 'open',
          'assigned_worker_ids': updatedAssigned,
          'assigned_worker_id': updatedAssigned.first,
          'assigned_at': FieldValue.serverTimestamp(),
        });
        tx.update(proposalRef, {'status': 'accepted'});
        return updatedAssigned.length;
      });

      if (assignedCount < 0) {
        _snack('Il posto non è più disponibile.', tone: AppFeedbackTone.error);
        return;
      }

      final actuallyFilled = assignedCount >= capacity;
      final b = _db.batch();
      _notify(
        b,
        workerId,
        'proposal_accepted',
        'Job assegnato a te!',
        'Il datore di lavoro ti ha scelto per "$title".',
      );
      if (actuallyFilled) {
        for (final p in all) {
          if (p['id'] == chosen['id'] || _propState(p) != 'pending') continue;
          b.update(
            _db.collection(_proposalsCollection).doc(p['id'].toString()),
            {'status': 'rejected'},
          );
          _notify(
            b,
            _workerOf(p),
            'proposal_rejected',
            'Candidatura non accolta',
            '"$title" è stato assegnato a un altro candidato.',
          );
        }
      }
      await b.commit();
      _snack('Job assegnato.', tone: AppFeedbackTone.success);
    } catch (_) {
      _snack(
        'Non è stato possibile assegnare il worker. Riprova.',
        tone: AppFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(
    Map<String, dynamic> job,
    List<Map<String, dynamic>> all,
  ) async {
    final title = firstText(job, ['title', 'role'], 'Job');
    final ok = await _confirm(
      'Annulla job',
      'Vuoi annullare "$title"? I worker coinvolti verranno avvisati.',
      'Annulla job',
      destructive: true,
    );
    if (!ok) return;

    setState(() => _busy = true);
    try {
      final b = _db.batch();
      b.update(_jobRef, {
        'status': 'cancelled',
        'cancelled_at': FieldValue.serverTimestamp(),
      });
      for (final p in all) {
        final st = _propState(p);
        if (st == 'rejected') continue;
        _notify(
          b,
          _workerOf(p),
          'proposal_rejected',
          'Job annullato',
          '"$title" è stato annullato dal datore di lavoro.',
        );
      }
      await b.commit();
      _snack('Job annullato.', tone: AppFeedbackTone.success);
    } catch (_) {
      _snack(
        'Non è stato possibile annullare il job. Riprova.',
        tone: AppFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openChat(String workerId, String name) {
    if (workerId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatEmployer(
          workerId: workerId,
          workerName: name,
          jobId: widget.jobId,
        ),
      ),
    );
  }

  // ───────────────────────── Building blocks ─────────────────────────

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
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
      child: child,
    );
  }

  BoxDecoration _rowDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _border, width: 1.2),
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    String? trailing,
  }) {
    return Row(
      children: [
        Icon(icon, color: _navy, size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: GoogleFonts.montserrat(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing,
            style: GoogleFonts.montserrat(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _goldDark,
            ),
          ),
      ],
    );
  }

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _gold, size: 22),
          const SizedBox(width: 12),
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.montserrat(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: _navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statePill(String state) {
    switch (state) {
      case 'matched':
        return pill(
          'Assegnato',
          const Color(0xFFDDE8FA),
          const Color(0xFF2F5FB3),
        );
      case 'completed':
        return pill('Completato', _goldSoft, _goldDark);
      case 'cancelled':
        return pill('Annullato', const Color(0xFFFBE0E0), _kRed);
      default:
        return pill('Aperto', const Color(0xFFDDF3E6), kGreen);
    }
  }

  // ───────────────────────── Header ─────────────────────────

  Widget _header() {
    return Container(
      width: double.infinity,
      color: _navy,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 70),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: _gold,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Indietro',
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _gold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Dettaglio Job',
              style: GoogleFonts.montserrat(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Candidature, assegnazione e chat con i worker.',
              style: GoogleFonts.montserrat(fontSize: 13, color: _muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(Widget child) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 24,
      ),
      child: Column(
        children: [
          _header(),
          Transform.translate(
            offset: const Offset(0, -56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Job card ─────────────────────────

  Widget _jobCard(Map<String, dynamic> job, String state) {
    final city = firstText(job, ['city']);
    final date = formatDate(job['date']);
    final start = job['start']?.toString() ?? '';
    final end = job['end']?.toString() ?? '';
    final time = (start.isNotEmpty || end.isNotEmpty) ? '$start - $end' : '';
    final level = _level(job);
    final price = _price(job);
    final desc = firstText(job, ['description']);
    final assigned = firstText(job, ['assigned_worker_id']);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  firstText(job, ['title', 'role'], 'Job'),
                  style: GoogleFonts.montserrat(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _statePill(state),
            ],
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              desc,
              style: GoogleFonts.montserrat(
                fontSize: 13.5,
                color: _grey,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            decoration: _rowDecoration(),
            child: Column(
              children: [
                if (level.isNotEmpty)
                  _infoRow(Icons.workspace_premium_outlined, 'Livello', level),
                if (price.isNotEmpty)
                  _infoRow(Icons.payments_outlined, 'Compenso', price),
                if (date.isNotEmpty)
                  _infoRow(Icons.calendar_today_outlined, 'Data', date),
                if (time.isNotEmpty)
                  _infoRow(Icons.schedule_rounded, 'Orario', time),
                if (city.isNotEmpty)
                  _infoRow(Icons.location_on_outlined, 'Città', city),
                if (assigned.isNotEmpty)
                  WorkerName(
                    workerId: assigned,
                    fallback: 'Worker',
                    builder: (context, name) => _infoRow(
                      Icons.person_outline_rounded,
                      'Assegnato a',
                      name,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────── Candidature ─────────────────────────

  Widget _applicantRow(
    Map<String, dynamic> p,
    Map<String, dynamic> job,
    List<Map<String, dynamic>> all,
  ) {
    final workerId = _workerOf(p);
    final st = _propState(p);
    final note = firstText(p, ['message', 'note']);
    final canAssign = jobHasAvailableSlots(job) && st == 'pending';
    final match = (p['match'] as num?)?.toInt() ?? 0;

    return WorkerName(
      workerId: workerId,
      fallback: firstText(p, ['worker_name', 'name'], 'Worker'),
      builder: (context, name) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: _rowDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                initialsAvatar(name, 46),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: workerId.isEmpty
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  WorkerProfileViewer(workerId: workerId),
                            ),
                          ),
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.montserrat(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                  ),
                ),
                if (match > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _goldSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$match%',
                      style: GoogleFonts.montserrat(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            st == 'accepted'
                ? pill('Assegnato', const Color(0xFFDDF3E6), kGreen)
                : st == 'rejected'
                ? pill('Non accolta', const Color(0xFFE6E9F2), _grey)
                : pill('In attesa', const Color(0xFFFBEBC8), _goldDark),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                note,
                style: GoogleFonts.montserrat(
                  fontSize: 13.5,
                  color: _navy,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: workerId.isEmpty
                        ? null
                        : () => _openChat(workerId, name),
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 18,
                    ),
                    label: Text(
                      'Chat',
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _navy,
                      side: const BorderSide(color: _border, width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                if (canAssign) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : () => _assign(job, p, all),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(
                        'Assegna',
                        style: GoogleFonts.montserrat(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: _navy,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _applicants(Map<String, dynamic> job, String jobState) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _propStream,
      builder: (context, snap) {
        if (snap.hasError) {
          return _card(
            child: const AppListState(
              title: 'Impossibile caricare le candidature',
              subtitle: 'Aggiorna la pagina e riprova.',
              icon: Icons.cloud_off_outlined,
              isError: true,
            ),
          );
        }
        if (!snap.hasData) {
          return _card(
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator(color: _gold)),
            ),
          );
        }

        final all =
            snap.data!.docs.map((d) => {...d.data(), 'id': d.id}).toList()
              ..sort((a, b) {
                final aa = _propState(a) == 'accepted' ? 0 : 1;
                final bb = _propState(b) == 'accepted' ? 0 : 1;
                if (aa != bb) return aa.compareTo(bb);
                return byNewest(a, b);
              });

        return Column(
          children: [
            _card(
              child: Column(
                children: [
                  _sectionHeader(
                    icon: Icons.groups_outlined,
                    title: 'Candidature',
                    trailing: '${all.length}',
                  ),
                  if (all.isEmpty)
                    _emptyText('Nessun worker si è ancora candidato.')
                  else
                    for (final p in all) _applicantRow(p, job, all),
                ],
              ),
            ),
            if (jobState == 'open' || jobState == 'matched') ...[
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _cancel(job, all),
                  icon: const Icon(Icons.cancel_outlined, size: 20),
                  label: Text(
                    'Annulla job',
                    style: GoogleFonts.montserrat(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kRed,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: _kRed, width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _jobStream,
        builder: (context, snap) {
          if (snap.hasError) {
            return _page(
              const AppListState(
                title: 'Impossibile caricare il job',
                subtitle: 'Aggiorna la pagina e riprova.',
                icon: Icons.cloud_off_outlined,
                isError: true,
              ),
            );
          }
          if (!snap.hasData) {
            return _page(
              _card(
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator(color: _gold)),
                ),
              ),
            );
          }
          if (!snap.data!.exists) {
            return _page(_card(child: _emptyText('Job non trovato.')));
          }

          final job = {...snap.data!.data()!, 'id': snap.data!.id};
          unawaited(syncJobStatus(_jobRef, job));
          final state = _jobState(job);

          return _page(
            Column(
              children: [
                _jobCard(job, state),
                const SizedBox(height: 18),
                _applicants(job, state),
              ],
            ),
          );
        },
      ),
    );
  }
}
