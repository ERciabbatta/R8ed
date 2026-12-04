import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/app_feedback.dart';

const _accountReasons = {
  'spam': 'Spam',
  'fake_account': 'Account falso',
  'impersonation': 'Impersonificazione',
  'fraud': 'Truffa o frode',
  'inappropriate_behavior': 'Comportamento inappropriato',
  'harassment': 'Molestie o intimidazioni',
  'offensive_content': 'Contenuti offensivi',
  'misleading_info': 'Informazioni ingannevoli',
  'terms_violation': 'Violazione dei termini',
  'other': 'Altro',
};

const _reviewReasons = {
  'fake_review': 'Recensione falsa',
  'irrelevant': 'Recensione non pertinente',
  'offensive_language': 'Linguaggio offensivo',
  'defamation': 'Contenuti diffamatori',
  'personal_info': 'Informazioni personali',
  'spam': 'Spam',
  'conflict_interest': 'Conflitto di interesse',
  'extortion': 'Ricatto o estorsione',
  'duplicate': 'Recensione duplicata',
  'other': 'Altro',
};

Future<void> submitReport({
  required String targetType,
  required String targetId,
  required String reason,
  String? details,
}) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;

  await FirebaseFirestore.instance
      .collection('reports')
      .doc('${uid}_${targetType}_$targetId')
      .set({
        'reporterId': uid,
        'targetType': targetType,
        'targetId': targetId,
        'reason': reason,
        'details': details ?? '',
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
}

Future<void> showReportSheet(
  BuildContext context, {
  required String targetType,
  required String targetId,
}) async {
  if (FirebaseAuth.instance.currentUser == null) return;

  final reasons = targetType == 'review' ? _reviewReasons : _accountReasons;

  final result = await showModalBottomSheet<Map<String, String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (sheetContext) {
      final detailsController = TextEditingController();
      String? selectedReason;
      bool showError = false;

      return StatefulBuilder(
        builder: (context, setState) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Perché segnali?',
                        style: GoogleFonts.montserrat(
                          color: const Color(0xFF0B1A3A),
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    for (final e in reasons.entries)
                      ListTile(
                        title: Text(
                          e.value,
                          style: GoogleFonts.montserrat(
                            color: const Color(0xFF0B1A3A),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: selectedReason == e.key
                            ? const Icon(
                                Icons.check_circle,
                                color: const Color(0xFFFFB800),
                              )
                            : null,
                        onTap: () {
                          setState(() {
                            selectedReason = e.key;
                            showError = false;
                          });
                        },
                      ),
                    if (selectedReason == 'other') ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: TextField(
                          controller: detailsController,
                          maxLines: 3,
                          maxLength: 500,
                          decoration: InputDecoration(
                            hintText:
                                'Descrivi il motivo della segnalazione...',
                            hintStyle: GoogleFonts.montserrat(
                              color: const Color(0xFF6B7385),
                              fontSize: 13,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: const Color(0xFFEFF2F9),
                            errorText: showError
                                ? 'Inserisci il motivo della segnalazione'
                                : null,
                          ),
                        ),
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            if (selectedReason == null) {
                              setState(() => showError = true);
                              return;
                            }

                            if (selectedReason == 'other' &&
                                detailsController.text.trim().isEmpty) {
                              setState(() => showError = true);
                              return;
                            }

                            Navigator.pop(sheetContext, {
                              'reason': selectedReason!,
                              'details': detailsController.text.trim(),
                            });
                          },
                          child: const Text('Invia segnalazione'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );

  if (result == null) return;

  try {
    await submitReport(
      targetType: targetType,
      targetId: targetId,
      reason: result['reason']!,
      details: result['details'],
    );

    showAppFeedback(
      context,
      'Segnalazione inviata.',
      tone: AppFeedbackTone.success,
    );
  } on FirebaseException catch (e) {
    showAppFeedback(
      context,
      e.code == 'permission-denied'
          ? 'Hai già segnalato questo contenuto.'
          : 'Non è stato possibile inviare la segnalazione. Riprova.',
      tone: AppFeedbackTone.error,
    );
  } catch (_) {
    showAppFeedback(
      context,
      'Non è stato possibile inviare la segnalazione. Riprova.',
      tone: AppFeedbackTone.error,
    );
  }
}

class ReportProfileAction extends StatelessWidget {
  final String targetType;
  final String targetId;

  const ReportProfileAction({
    super.key,
    required this.targetType,
    required this.targetId,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: IconButton(
        onPressed: () => showReportSheet(
          context,
          targetType: targetType,
          targetId: targetId,
        ),
        icon: const Icon(Icons.flag_rounded, size: 24),
        style: IconButton.styleFrom(
          foregroundColor: Colors.red,
          padding: const EdgeInsets.all(8),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}
