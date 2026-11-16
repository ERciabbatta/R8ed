import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/employer/chat_employer.dart';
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
  final _db = FirebaseFirestore.instance;

  late final DocumentReference<Map<String, dynamic>> _jobRef =
  _db.collection('jobs').doc(widget.jobId);
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _jobStream =
  _jobRef.snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _propStream = _db
      .collection(_proposalsCollection)
      .where('job_id', isEqualTo: widget.jobId)
      .snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _matchStream = _db
      .collection('job_matches')
      .where('job_id', isEqualTo: widget.jobId)
      .snapshots();


  bool _busy = false;

  String _jobState(Map<String, dynamic> j) {
    return jobStatus(j);
  }

  String _propState(Map<String, dynamic> p) {
    final s = norm(p['status']);
    if (s == 'accepted' || s == 'accettata' || s == 'assegnato') return 'accepted';
    if (s == 'rejected' || s == 'rifiutata' || s == 'cancelled') return 'rejected';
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

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<bool> _confirm(String title, String text, String action) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Indietro'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return r == true;
  }

  void _notify(WriteBatch b, String uid, String type, String title, String body) {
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
    if (workerId.isEmpty) return _snack('Worker non valido');
    final title = firstText(job, ['title', 'role'], 'Job');
    final assigned = assignedWorkerIds(job);
    final capacity = requiredWorkers(job);
    if (assigned.contains(workerId)) {
      return _snack('Questo worker è già assegnato');
    }
    if (assigned.length >= capacity) {
      return _snack('Non ci sono più posti disponibili');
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
          'status':
              updatedAssigned.length >= currentCapacity ? 'matched' : 'open',
          'assigned_worker_ids': updatedAssigned,
          'assigned_worker_id': updatedAssigned.first,
          'assigned_at': FieldValue.serverTimestamp(),
        });
        tx.update(proposalRef, {'status': 'accepted'});
        return updatedAssigned.length;
      });

      if (assignedCount < 0) {
        _snack('Il posto non è più disponibile');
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
          b.update(_db.collection(_proposalsCollection).doc(p['id'].toString()), {
            'status': 'rejected',
          });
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
      _snack('Job assegnato');
    } catch (e) {
      _snack('Errore: $e');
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
      _snack('Job annullato');
    } catch (e) {
      _snack('Errore: $e');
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

  Widget _statePill(String state) {
    switch (state) {
      case 'matched':
        return pill('Assegnato', const Color(0xFFDDE8FA), const Color(0xFF2F5FB3));
      case 'completed':
        return pill('Completato', kIconBg, kGrey);
      case 'cancelled':
        return pill('Annullato', const Color(0xFFFBE0E0), _kRed);
      default:
        return pill('Aperto', const Color(0xFFDDF3E6), kGreen);
    }
  }

  Widget _header(Map<String, dynamic> job, String state) {
    final city = firstText(job, ['city']);
    final date = formatDate(job['date']);
    final start = job['start']?.toString() ?? '';
    final end = job['end']?.toString() ?? '';
    final time = (start.isNotEmpty || end.isNotEmpty) ? '$start - $end' : '';
    final level = _level(job);
    final price = _price(job);
    final desc = firstText(job, ['description']);
    final assigned = firstText(job, ['assigned_worker_id']);

    return ItemCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  firstText(job, ['title', 'role'], 'Job'),
                  style: GoogleFonts.montserrat(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: kNavy,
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
                fontSize: 12,
                color: kGrey,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 6),
          const Divider(color: kLine),
          if (level.isNotEmpty)
            InfoRow(icon: Icons.workspace_premium_rounded, label: 'Livello', value: level),
          if (price.isNotEmpty)
            InfoRow(icon: Icons.payments_rounded, label: 'Compenso', value: price),
          if (date.isNotEmpty)
            InfoRow(icon: Icons.calendar_today_rounded, label: 'Data', value: date),
          if (time.isNotEmpty)
            InfoRow(icon: Icons.schedule_rounded, label: 'Orario', value: time),
          if (city.isNotEmpty)
            InfoRow(icon: Icons.location_on_rounded, label: 'Città', value: city),
          if (assigned.isNotEmpty)
            WorkerName(
              workerId: assigned,
              fallback: 'Worker',
              builder: (context, name) => InfoRow(
                icon: Icons.person_rounded,
                label: 'Assegnato a',
                value: name,
              ),
            ),
        ],
      ),
    );
  }

  Widget _applicant(
      Map<String, dynamic> p,
      Map<String, dynamic> job,
      String jobState,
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
      builder: (context, name) => ItemCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                initialsAvatar(name, 44),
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
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: kNavy,
                        decoration: workerId.isEmpty
                            ? TextDecoration.none
                            : TextDecoration.underline,
                        decorationColor: kGold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                st == 'accepted'
                    ? pill('Assegnato', const Color(0xFFDDF3E6), kGreen)
                    : st == 'rejected'
                    ? pill('Non accolta', kIconBg, kGrey)
                    : pill('In attesa', const Color(0xFFFBEBC8), const Color(0xFFB7791F)),
              ],
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                note,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  color: kGrey,
                  height: 1.4,
                ),
              ),
            ],
            if (match >= 0) ...[
              const SizedBox(height: 6),
              pill(
                '$match%',
                match >= 70
                    ? const Color(0xFFDDF3E6)
                    : match >= 40
                        ? const Color(0xFFFBEBC8)
                        : kIconBg,
                match >= 70
                    ? kGreen
                    : match >= 40
                        ? const Color(0xFFB7791F)
                        : kGrey,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: workerId.isEmpty ? null : () => _openChat(workerId, name),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    label: Text(
                      'Chat',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kNavy,
                      side: const BorderSide(color: kLine),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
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
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kGold,
                        foregroundColor: kNavy,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Errore: ${snap.error}',
              style: GoogleFonts.montserrat(fontSize: 12, color: kGrey),
            ),
          );
        }
        if (!snap.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final all = snap.data!.docs.map((d) => {...d.data(), 'id': d.id}).toList()
          ..sort((a, b) {
            final aa = _propState(a) == 'accepted' ? 0 : 1;
            final bb = _propState(b) == 'accepted' ? 0 : 1;
            if (aa != bb) return aa.compareTo(bb);
            return byNewest(a, b);
          });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
              child: Text(
                'Candidature (${all.length})',
                style: GoogleFonts.montserrat(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: kNavy,
                ),
              ),
            ),
            if (all.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 16),
                child: Text(
                  'Nessun worker si è ancora candidato.',
                  style: GoogleFonts.montserrat(fontSize: 13, color: kGrey),
                ),
              )
            else
              for (final p in all) _applicant(p, job, jobState, all),
            if (jobState == 'open' || jobState == 'matched')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _cancel(job, all),
                    icon: const Icon(Icons.cancel_outlined, size: 20),
                    label: Text(
                      'Annulla job',
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _kRed,
                      side: const BorderSide(color: _kRed),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      showBack: true,
      title: 'Dettaglio Job',
      subtitle: 'Candidature, assegnazione e chat con i worker.',
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _jobStream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(
              child: Text(
                'Errore: ${snap.error}',
                style: GoogleFonts.montserrat(fontSize: 12, color: kGrey),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snap.data!.exists) {
            return Center(
              child: Text(
                'Job non trovato.',
                style: GoogleFonts.montserrat(fontSize: 13, color: kGrey),
              ),
            );
          }
          final job = {...snap.data!.data()!, 'id': snap.data!.id};
          unawaited(syncJobStatus(_jobRef, job));
          final state = _jobState(job);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            children: [
              _header(job, state),
              _applicants(job, state),
            ],
          );
        },
      ),
    );
  }
}