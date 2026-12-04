import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/app_list_state.dart';
import 'package:r8ed/pages/employer/employer_ui.dart';
import 'package:r8ed/pages/profile_viewer.dart';
import 'package:r8ed/services/job_service.dart';
import 'package:r8ed/widgets/job_status.dart';

class CandidatesEmployer extends StatefulWidget {
  const CandidatesEmployer({super.key});

  @override
  State<CandidatesEmployer> createState() => _CandidatesEmployerState();
}

class _CandidatesEmployerState extends State<CandidatesEmployer> {
  String _selected = 'Tutti';
  final Set<String> _expirySyncInFlight = {};

  bool _jobExpired(Map<String, dynamic> job) {
    final end = JobService.jobEndTime(job);
    return end != null && !end.isAfter(DateTime.now());
  }

  void _rejectExpiredProposals(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> proposals,
    Map<String, Map<String, dynamic>> jobsById,
  ) {
    final expired = proposals.where((proposal) {
      final data = proposal.data();
      final status = norm(data['status']);
      final job = jobsById[data['job_id']?.toString()];
      return !_expirySyncInFlight.contains(proposal.id) &&
          ['pending', 'in attesa', 'pending_review'].contains(status) &&
          job != null &&
          _jobExpired(job);
    }).toList();
    if (expired.isEmpty) return;

    _expirySyncInFlight.addAll(expired.map((proposal) => proposal.id));
    unawaited(() async {
      try {
        final db = FirebaseFirestore.instance;
        for (var start = 0; start < expired.length; start += 200) {
          final batch = db.batch();
          for (final proposal in expired.skip(start).take(200)) {
            final data = proposal.data();
            final jobId = data['job_id']?.toString() ?? '';
            final job = jobsById[jobId] ?? <String, dynamic>{};
            final workerId = firstText(data, ['worker_id', 'user_id']);
            batch.update(proposal.reference, {'status': 'rejected'});
            if (workerId.isNotEmpty) {
              final notification = db
                  .collection('notifications')
                  .doc('expired_${jobId}_${proposal.id}');
              batch.set(notification, {
                'user_id': workerId,
                'type': 'proposal_rejected',
                'title': 'Candidatura non accolta',
                'body':
                    '"${firstText(job, ['title', 'role'], 'Lavoro')}" è scaduto. La tua candidatura è stata rifiutata.',
                'read': false,
                'job_id': jobId,
                'created_at': FieldValue.serverTimestamp(),
              });
            }
          }
          await batch.commit();
        }
      } catch (error) {
        debugPrint('Impossibile rifiutare candidature per job scaduti: $error');
      } finally {
        _expirySyncInFlight.removeAll(expired.map((proposal) => proposal.id));
      }
    }());
  }

  Future<void> _refresh() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final db = FirebaseFirestore.instance;
    await Future.wait([
      db
          .collection('job_matches')
          .where('employer_id', isEqualTo: uid)
          .get(const GetOptions(source: Source.server)),
      db
          .collection('proposals')
          .where('employer_id', isEqualTo: uid)
          .get(const GetOptions(source: Source.server)),
      db
          .collection('jobs')
          .where('employer_id', isEqualTo: uid)
          .get(const GetOptions(source: Source.server)),
    ]);
  }

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _matchesStream =
      FirebaseFirestore.instance
          .collection('job_matches')
          .where(
            'employer_id',
            isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '',
          )
          .snapshots();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _jobsStream =
      FirebaseFirestore.instance
          .collection('jobs')
          .where(
            'employer_id',
            isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '',
          )
          .snapshots();

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _proposalsStream =
      FirebaseFirestore.instance
          .collection('proposals')
          .where(
            'employer_id',
            isEqualTo: FirebaseAuth.instance.currentUser?.uid ?? '',
          )
          .snapshots();

  String _jobState(Map<String, dynamic> job) {
    final state = jobStatus(job);
    return state == 'open' || state == 'matched' ? 'attivo' : 'passato';
  }

  String _candidateState(
    Map<String, dynamic> candidate,
    Map<String, dynamic> jobsById,
  ) {
    final job = jobsById[candidate['job_id']?.toString()] ?? {};
    if (_jobExpired(job)) return 'passato';
    final proposalStatus = norm(candidate['status']);
    if (proposalStatus == 'pending' ||
        proposalStatus == 'in attesa' ||
        proposalStatus == 'pending_review') {
      return 'in attesa';
    }
    if (proposalStatus == 'rejected' ||
        proposalStatus == 'rifiutata' ||
        proposalStatus == 'cancelled' ||
        proposalStatus == 'canceled') {
      return 'passato';
    }
    return _jobState(jobsById[candidate['job_id']?.toString()] ?? {});
  }

  String _compensation(Map<String, dynamic> job) {
    final amount = job['amount'] is num ? (job['amount'] as num) : null;
    if (amount == null) return '';
    final type = norm(job['pay_type']);
    if (type == 'hourly') {
      return 'Compenso lavoratore: € ${amount.toStringAsFixed(2)}/ora';
    }
    if (type == 'performance') {
      return 'Compenso lavoratore: € ${amount.toStringAsFixed(2)} a prestazione';
    }
    return 'Compenso lavoratore: € ${amount.toStringAsFixed(2)}';
  }

  Widget _matchChip(int match) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: kGoldSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$match%',
        style: GoogleFonts.montserrat(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: kNavy,
        ),
      ),
    );
  }

  Widget _item(Map<String, dynamic> candidate, Map<String, dynamic> jobsById) {
    final workerId = candidate['worker_id']?.toString() ?? '';
    final match = (candidate['match'] as num?)?.toInt();
    final job = jobsById[candidate['job_id']?.toString()] ?? {};
    final title = firstText(candidate, [
      'job_title',
      'title',
    ], firstText(job, ['title', 'role']));
    final compensation = _compensation(job);
    final state = _candidateState(candidate, jobsById);
    return WorkerName(
      workerId: workerId,
      fallback: firstText(candidate, ['worker_name'], 'Candidato'),
      builder: (context, name) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: workerId.isEmpty
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => WorkerProfileViewer(workerId: workerId),
                ),
              ),
        child: ItemCard(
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
                    if (title.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Per: $title',
                        style: GoogleFonts.montserrat(
                          fontSize: 13,
                          color: kGrey,
                        ),
                      ),
                    ],
                    if (compensation.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        compensation,
                        style: GoogleFonts.montserrat(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: kNavy,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  pill(
                    state == 'attivo'
                        ? 'Attivo'
                        : state == 'in attesa'
                        ? 'In attesa'
                        : 'Passato',
                    state == 'attivo'
                        ? const Color(0xFFDDF3E6)
                        : state == 'in attesa'
                        ? const Color(0xFFFBEBC8)
                        : kIconBg,
                    state == 'attivo'
                        ? kGreen
                        : state == 'in attesa'
                        ? kGoldDark
                        : kGrey,
                  ),
                  if (match != null) ...[
                    const SizedBox(height: 8),
                    _matchChip(match),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      title: 'Candidati',
      subtitle: 'Tutti i candidati ai tuoi job.',
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _matchesStream,
        builder: (context, matchesSnap) {
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _proposalsStream,
            builder: (context, proposalsSnap) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _jobsStream,
                builder: (context, jobsSnap) {
                  if (matchesSnap.hasError ||
                      proposalsSnap.hasError ||
                      jobsSnap.hasError) {
                    return RefreshIndicator(
                      color: kGold,
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height * .6,
                            child: Center(
                              child: Text(
                                'Errore nel caricamento dei candidati',
                                style: GoogleFonts.montserrat(
                                  fontSize: 13,
                                  color: kGrey,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  if (!matchesSnap.hasData ||
                      !proposalsSnap.hasData ||
                      !jobsSnap.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: kGold),
                    );
                  }
                  final jobsById = <String, Map<String, dynamic>>{
                    for (final d in jobsSnap.data!.docs) d.id: d.data(),
                  };
                  _rejectExpiredProposals(proposalsSnap.data!.docs, jobsById);
                  final allByKey = <String, Map<String, dynamic>>{};
                  for (final d in matchesSnap.data!.docs) {
                    final candidate = {...d.data(), 'id': d.id};
                    final key =
                        '${candidate['worker_id'] ?? d.id}_${candidate['job_id'] ?? ''}';
                    allByKey[key] = candidate;
                  }
                  for (final d in proposalsSnap.data!.docs) {
                    final candidate = {...d.data(), 'id': d.id};
                    final key =
                        '${candidate['worker_id'] ?? d.id}_${candidate['job_id'] ?? ''}';
                    allByKey[key] = {...?allByKey[key], ...candidate};
                  }
                  final candidates = allByKey.values.toList();
                  final selected = _selected == 'Tutti'
                      ? candidates
                      : candidates
                            .where(
                              (c) =>
                                  _candidateState(c, jobsById) ==
                                  (_selected == 'Attivi'
                                      ? 'attivo'
                                      : _selected == 'In attesa'
                                      ? 'in attesa'
                                      : 'passato'),
                            )
                            .toList();
                  selected.sort(
                    (a, b) => ((b['match'] as num?) ?? 0).compareTo(
                      (a['match'] as num?) ?? 0,
                    ),
                  );
                  return Column(
                    children: [
                      FilterChips(
                        options: const [
                          'Tutti',
                          'Attivi',
                          'In attesa',
                          'Passati',
                        ],
                        selected: _selected,
                        onChanged: (value) => setState(() => _selected = value),
                      ),
                      Expanded(
                        child: RefreshIndicator(
                          color: kGold,
                          onRefresh: _refresh,
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                            itemCount: selected.isEmpty ? 1 : selected.length,
                            itemBuilder: (context, i) => selected.isEmpty
                                ? SizedBox(
                                    height:
                                        MediaQuery.sizeOf(context).height * .6,
                                    child: Center(
                                      child: const AppListState(
                                        title:
                                            'Nessun candidato in questo stato',
                                        subtitle:
                                            'Prova a scegliere un altro filtro.',
                                        icon: Icons.people_outline_rounded,
                                      ),
                                    ),
                                  )
                                : _item(selected[i], jobsById),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
