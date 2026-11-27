import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:r8ed/services/job_service.dart';

// Compatibility wrappers for existing UI call sites. The rules live in one
// place so the worker listing and the rest of the app interpret jobs equally.
String jobStatus(Map<String, dynamic> job) => JobService.jobStatus(job);

DateTime? jobEndTime(Map<String, dynamic> job) => JobService.jobEndTime(job);

int requiredWorkers(Map<String, dynamic> job) =>
    JobService.requiredWorkers(job);

List<String> assignedWorkerIds(Map<String, dynamic> job) =>
    JobService.assignedWorkerIds(job);

bool jobHasAvailableSlots(Map<String, dynamic> job) =>
    JobService.jobHasAvailableSlots(job);

Future<void> syncJobStatus(
  DocumentReference<Map<String, dynamic>> ref,
  Map<String, dynamic> job,
) => JobService.syncJobStatus(ref, job);
