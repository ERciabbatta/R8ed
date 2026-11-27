import 'package:cloud_firestore/cloud_firestore.dart';

class JobQueryPage {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> documents;
  final QueryDocumentSnapshot<Map<String, dynamic>>? lastDocument;
  final bool hasMore;

  const JobQueryPage({
    required this.documents,
    required this.lastDocument,
    required this.hasMore,
  });
}

class JobService {
  static const int defaultPageSize = 30;
  static const List<String> _searchableStatuses = [
    'open',
    'matched',
    'assegnato',
    'in corso',
    'in_progress',
  ];

  static String _norm(dynamic value) =>
      value?.toString().trim().toLowerCase() ?? '';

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
    final rolesSnap = await FirebaseFirestore.instance.collection('roles').get();
    final roles = rolesSnap.docs
        .map((doc) => doc.data()['name']?.toString().trim() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
    roles.sort();
    return roles;
  }

  static Future<List<Map<String, dynamic>>> fetchActiveServiceCards(
    String workerId,
  ) async {
    final cardsSnap = await FirebaseFirestore.instance
        .collection('service_cards')
        .where('worker_id', isEqualTo: workerId)
        .get();
    return cardsSnap.docs
        .map((doc) => doc.data())
        .where((card) => card['active'] != false)
        .toList();
  }

  /// Returns 100 for a role and level match, or 70 for a role match at
  /// another level. This is shared by the home preview and the full listing.
  static int? compatibilityMatchFromCards(
    Map<String, dynamic> job,
    List<Map<String, dynamic>> cards,
  ) {
    final rawRoles = job['requested_roles'];
    final roles = rawRoles is List
        ? rawRoles.map(_norm).where((role) => role.isNotEmpty).toSet()
        : <String>{};
    if (roles.isEmpty) {
      final fallbackRole = _norm(job['role'] ?? job['title']);
      if (fallbackRole.isNotEmpty) roles.add(fallbackRole);
    }
    if (roles.isEmpty) return null;

    final matching = cards
        .where((card) => roles.contains(_norm(card['name'])))
        .toList();
    if (matching.isEmpty) return null;

    final jobLevel = _norm(job['level']);
    final sameLevel = jobLevel.isEmpty ||
        matching.any((card) => _norm(card['level']) == jobLevel);
    return sameLevel ? 100 : 70;
  }

  static Future<int?> getCompatibilityMatch(
    String workerId,
    Map<String, dynamic> job,
  ) async {
    final cards = await fetchActiveServiceCards(workerId);
    return compatibilityMatchFromCards(job, cards);
  }

  static Future<JobQueryPage> fetchCompatibleJobCandidates({
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
    int pageSize = defaultPageSize,
  }) async {
    Query<Map<String, dynamic>> query = FirebaseFirestore.instance
        .collection('jobs')
        .where('status', whereIn: _searchableStatuses)
        .orderBy('created_at', descending: true)
        .limit(pageSize);
    if (startAfter != null) query = query.startAfterDocument(startAfter);

    final snapshot = await query.get();
    final documents = snapshot.docs;
    return JobQueryPage(
      documents: documents,
      lastDocument: documents.isEmpty ? null : documents.last,
      hasMore: documents.length == pageSize,
    );
  }

  static Future<List<Map<String, dynamic>>> getCompatibleJobs(
    String workerId, {
    int previewCount = 3,
  }) async {
    final cards = await fetchActiveServiceCards(workerId);
    if (cards.isEmpty || previewCount <= 0) return [];

    final result = <Map<String, dynamic>>[];
    QueryDocumentSnapshot<Map<String, dynamic>>? cursor;
    var hasMore = true;

    // The home only needs a small preview; fetch further pages only when
    // earlier candidates have no available slots or do not match this worker.
    while (hasMore && result.length < previewCount) {
      final page = await fetchCompatibleJobCandidates(startAfter: cursor);
      cursor = page.lastDocument;
      hasMore = page.hasMore;

      for (final doc in page.documents) {
        final job = doc.data();
        if (!jobHasAvailableSlots(job)) continue;
        final match = compatibilityMatchFromCards(job, cards);
        if (match == null) continue;
        result.add({...job, 'id': doc.id, 'match': match});
      }
    }

    result.sort((a, b) {
      final matchOrder = ((b['match'] as num?) ?? 0)
          .compareTo((a['match'] as num?) ?? 0);
      if (matchOrder != 0) return matchOrder;
      final aCreated = a['created_at'];
      final bCreated = b['created_at'];
      final aMillis = aCreated is Timestamp ? aCreated.millisecondsSinceEpoch : 0;
      final bMillis = bCreated is Timestamp ? bCreated.millisecondsSinceEpoch : 0;
      return bMillis.compareTo(aMillis);
    });
    return result.take(previewCount).toList();
  }
}
