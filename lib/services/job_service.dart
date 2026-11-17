import 'package:cloud_firestore/cloud_firestore.dart';

class JobService {
  static String _norm(dynamic v) => v?.toString().trim().toLowerCase() ?? '';

  static String jobStatus(Map<String, dynamic> job) {
    final status = _norm(job['status']);
    if (status == 'cancelled' || status == 'canceled' || status == 'annullato') {
      return 'cancelled';
    }
    if (status == 'completed' ||
        status == 'completato' ||
        status == 'closed' ||
        status == 'chiuso') {
      return 'completed';
    }

    final end = jobEndTime(job);
    if (end != null && !end.isAfter(DateTime.now())) return 'completed';

    if (status == 'matched' ||
        status == 'assegnato' ||
        status == 'in corso' ||
        status == 'in_progress') {
      return 'matched';
    }
    return 'open';
  }

  static DateTime? jobEndTime(Map<String, dynamic> job) {
    final rawDate = job['date'];
    DateTime? date;
    if (rawDate is Timestamp) date = rawDate.toDate();
    if (rawDate is DateTime) date = rawDate;
    if (date == null) return null;

    final endText = job['end']?.toString().trim() ?? '';
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(endText);
    if (match == null) {
      return DateTime(date.year, date.month, date.day, 23, 59, 59);
    }

    final end = DateTime(
      date.year,
      date.month,
      date.day,
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
    );
    final startText = job['start']?.toString().trim() ?? '';
    final startMatch = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(startText);
    if (startMatch != null) {
      final startMinutes =
          int.parse(startMatch.group(1)!) * 60 + int.parse(startMatch.group(2)!);
      final endMinutes = end.hour * 60 + end.minute;
      if (endMinutes <= startMinutes) return end.add(const Duration(days: 1));
    }
    return end;
  }

  static int requiredWorkers(Map<String, dynamic> job) {
    final value = job['required_workers'] ??
        job['people_needed'] ??
        job['workers_needed'] ??
        job['slots'];
    final count = value is num ? value.toInt() : int.tryParse('$value') ?? 1;
    return count < 1 ? 1 : count;
  }

  static List<String> assignedWorkerIds(Map<String, dynamic> job) {
    final raw = job['assigned_worker_ids'];
    final ids = raw is List
        ? raw.map((value) => value.toString()).where((value) => value.isNotEmpty)
        : <String>[];
    if (ids.isNotEmpty) return ids.toSet().toList();

    final legacy = job['assigned_worker_id']?.toString() ?? '';
    return legacy.isEmpty ? <String>[] : [legacy];
  }

  static bool jobHasAvailableSlots(Map<String, dynamic> job) {
    final status = jobStatus(job);
    if (status != 'open' && status != 'matched') return false;
    return assignedWorkerIds(job).length < requiredWorkers(job);
  }

  static Future<void> syncJobStatus(
      DocumentReference<Map<String, dynamic>> ref,
      Map<String, dynamic> job,
      ) async {
    final next = jobStatus(job);
    final current = _norm(job['status']);
    if (next != 'completed' ||
        current == 'completed' ||
        current == 'completato' ||
        current == 'closed' ||
        current == 'chiuso' ||
        current == 'cancelled' ||
        current == 'canceled' ||
        current == 'annullato') {
      return;
    }
    await ref.update({
      'status': 'completed',
      'completed_at': FieldValue.serverTimestamp(),
    });
  }

  static Future<List<String>> fetchAvailableRoles() async {
    final db = FirebaseFirestore.instance;
    final rolesSnap = await db.collection('roles').get();

    final roles = rolesSnap.docs
        .map((doc) => doc.data()['name']?.toString().trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();

    roles.sort();
    return roles;
  }

  static final Map<String, List<Map<String, dynamic>>> _cardCache = {};
  static final Map<String, int?> _compatibilityCache = {};

  static String _compatibilityKey(String workerId, String jobId) {
    return '$workerId|$jobId';
  }

  static Future<List<Map<String, dynamic>>> _loadCards(String workerId) async {
    final cached = _cardCache[workerId];
    if (cached != null) return cached;

    final db = FirebaseFirestore.instance;
    final cardsSnap = await db
        .collection('service_cards')
        .where('worker_id', isEqualTo: workerId)
        .get();
    final cards = cardsSnap.docs
        .map((d) => d.data())
        .where((c) => c['active'] != false)
        .toList();
    _cardCache[workerId] = cards;
    return cards;
  }

  static Set<String> _jobRoles(Map<String, dynamic> job) {
    final rawRoles = job['requested_roles'];
    if (rawRoles is List) {
      return rawRoles.map(_norm).where((r) => r.isNotEmpty).toSet();
    }
    final single = _norm(job['role'] ?? job['title']);
    return single.isEmpty ? <String>{} : {single};
  }

  static int? _matchWithCards(
      Map<String, dynamic> job,
      List<Map<String, dynamic>> cards,
      ) {
    final roles = _jobRoles(job);
    if (roles.isEmpty) return null;

    final matching = cards.where((c) => roles.contains(_norm(c['name']))).toList();
    if (matching.isEmpty) return null;

    final jobLevel = _norm(job['level']);
    final sameLevel =
        jobLevel.isEmpty || matching.any((c) => _norm(c['level']) == jobLevel);

    return sameLevel ? 100 : 70;
  }

  static Future<int?> getCompatibilityMatch(
      String workerId,
      Map<String, dynamic> job,
      ) async {
    final jobId = job['id']?.toString() ?? '';
    if (jobId.isEmpty) {
      final cards = await _loadCards(workerId);
      return _matchWithCards(job, cards);
    }

    final key = _compatibilityKey(workerId, jobId);
    if (_compatibilityCache.containsKey(key)) return _compatibilityCache[key];

    final cards = await _loadCards(workerId);
    final result = _matchWithCards(job, cards);
    _compatibilityCache[key] = result;
    return result;
  }

  static Future<List<Map<String, dynamic>>> getCompatibleJobs(String uid) async {
    final cards = await _loadCards(uid);
    final db = FirebaseFirestore.instance;
    final jobsSnap = await db.collection('jobs').limit(50).get();

    final result = <Map<String, dynamic>>[];
    for (final d in jobsSnap.docs) {
      final job = d.data();
      if (!jobHasAvailableSlots(job)) continue;

      final key = _compatibilityKey(uid, d.id);
      final int? match;
      if (_compatibilityCache.containsKey(key)) {
        match = _compatibilityCache[key];
      } else {
        match = _matchWithCards(job, cards);
        _compatibilityCache[key] = match;
      }

      if (match == null) continue;

      result.add({...job, 'id': d.id, 'match': match});
    }
    result.sort((a, b) {
      final aMatch = (a['match'] as int?) ?? 0;
      final bMatch = (b['match'] as int?) ?? 0;
      return bMatch.compareTo(aMatch);
    });
    return result;
  }
}