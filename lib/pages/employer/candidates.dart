import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ppsv/pages/employer/employer_ui.dart';
import 'package:ppsv/pages/profile_viewer.dart';

class CandidatesEmployer extends StatefulWidget {
  const CandidatesEmployer({super.key});

  @override
  State<CandidatesEmployer> createState() => _CandidatesEmployerState();
}

class _CandidatesEmployerState extends State<CandidatesEmployer> {
  String _selected = 'Attivi';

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

  String _jobState(Map<String, dynamic> job) {
    final status = norm(job['status']);
    return status.isEmpty ||
            status == 'open' ||
            status == 'aperto' ||
            status == 'matched' ||
            status == 'assegnato' ||
            status == 'in corso' ||
            status == 'in_progress'
        ? 'attivo'
        : 'passato';
  }

  Widget _item(
    Map<String, dynamic> candidate,
    Map<String, dynamic> jobsById,
  ) {
    final workerId = candidate['worker_id']?.toString() ?? '';
    final match = (candidate['match'] as num?)?.toInt();
    final job = jobsById[candidate['job_id']?.toString()] ?? {};
    final title = firstText(
      candidate,
      ['job_title', 'title'],
      firstText(job, ['title', 'role']),
    );
    final state = _jobState(job);
    return WorkerName(
      workerId: workerId,
      fallback: firstText(candidate, ['worker_name'], 'Candidato'),
      builder: (context, name) => GestureDetector(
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
              initialsAvatar(name, 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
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
                    if (title.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Per: $title',
                        style: GoogleFonts.montserrat(
                            fontSize: 11, color: kGrey),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  pill(
                    state == 'attivo' ? 'Attivo' : 'Passato',
                    state == 'attivo'
                        ? const Color(0xFFDDF3E6)
                        : kIconBg,
                    state == 'attivo' ? kGreen : kGrey,
                  ),
                  if (match != null) ...[
                    const SizedBox(height: 6),
                    pill('$match%', const Color(0xFFFBEFD0), kNavy),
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
            stream: _jobsStream,
            builder: (context, jobsSnap) {
              if (matchesSnap.hasError || jobsSnap.hasError) {
                return Center(
                  child: Text(
                    'Errore nel caricamento dei candidati',
                    style: GoogleFonts.montserrat(fontSize: 12, color: kGrey),
                  ),
                );
              }
              if (!matchesSnap.hasData || !jobsSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final candidates = matchesSnap.data!.docs
                  .map((d) => {...d.data(), 'id': d.id})
                  .toList();
              final jobsById = <String, Map<String, dynamic>>{
                for (final d in jobsSnap.data!.docs) d.id: d.data(),
              };
              final selected = candidates
                  .where(
                    (c) =>
                        (_jobState(
                          jobsById[c['job_id']?.toString()] ?? {},
                        ) ==
                        (_selected == 'Attivi' ? 'attivo' : 'passato')),
                  )
                  .toList()
                ..sort(
                  (a, b) => ((b['match'] as num?) ?? 0)
                      .compareTo((a['match'] as num?) ?? 0),
                );
              return Column(
                children: [
                  FilterChips(
                    options: const ['Attivi', 'Passati'],
                    selected: _selected,
                    onChanged: (value) => setState(() => _selected = value),
                  ),
                  Expanded(
                    child: selected.isEmpty
                        ? Center(
                            child: Text(
                              _selected == 'Attivi'
                                  ? 'Nessun candidato attivo.'
                                  : 'Nessun candidato passato.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.montserrat(
                                  fontSize: 13, color: kGrey),
                            ),
                          )
                        : ListView.builder(
                            padding:
                                const EdgeInsets.fromLTRB(16, 8, 16, 24),
                            itemCount: selected.length,
                            itemBuilder: (context, i) =>
                                _item(selected[i], jobsById),
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
