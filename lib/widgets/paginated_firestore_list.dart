import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:r8ed/widgets/app_list_state.dart';

class PaginatedFirestoreList extends StatefulWidget {
  final Query<Map<String, dynamic>> query;
  final String emptyText;
  final int pageSize;
  final EdgeInsetsGeometry padding;
  final bool Function(Map<String, dynamic>)? where;
  final int Function(Map<String, dynamic>, Map<String, dynamic>)? sort;
  final Widget Function(BuildContext, Map<String, dynamic>) itemBuilder;
  final Color progressColor;
  final Color errorColor;
  final bool refreshEnabled;

  const PaginatedFirestoreList({
    super.key,
    required this.query,
    required this.emptyText,
    required this.itemBuilder,
    this.pageSize = 30,
    this.padding = const EdgeInsets.all(16),
    this.where,
    this.sort,
    this.progressColor = const Color(0xFFFFB800),
    this.errorColor = const Color(0xFF6B7385),
    this.refreshEnabled = true,
  });

  @override
  State<PaginatedFirestoreList> createState() => _PaginatedFirestoreListState();
}

class _PaginatedFirestoreListState extends State<PaginatedFirestoreList> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  final Map<String, QueryDocumentSnapshot<Map<String, dynamic>>> _firstPage =
      {};
  final Map<String, QueryDocumentSnapshot<Map<String, dynamic>>> _olderPages =
      {};
  QueryDocumentSnapshot<Map<String, dynamic>>? _cursor;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _subscription = widget.query
        .limit(widget.pageSize)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;
            setState(() {
              for (final doc in snapshot.docs) {
                _firstPage[doc.id] = doc;
              }
              _cursor ??= snapshot.docs.isEmpty ? null : snapshot.docs.last;
              if (_olderPages.isEmpty) {
                _hasMore = snapshot.docs.length == widget.pageSize;
              }
              _loading = false;
              _error = null;
            });
          },
          onError: (Object error) {
            if (!mounted) return;
            setState(() {
              _error = error;
              _loading = false;
            });
          },
        );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _cursor == null) return;
    setState(() {
      _loadingMore = true;
      _error = null;
    });
    try {
      final snapshot = await widget.query
          .startAfterDocument(_cursor!)
          .limit(widget.pageSize)
          .get();
      if (!mounted) return;
      setState(() {
        for (final doc in snapshot.docs) {
          _olderPages[doc.id] = doc;
        }
        _cursor = snapshot.docs.isEmpty ? _cursor : snapshot.docs.last;
        _hasMore = snapshot.docs.length == widget.pageSize;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loadingMore = false;
      });
    }
  }

  Future<void> _refresh() async {
    final snapshot = await widget.query
        .limit(widget.pageSize)
        .get(const GetOptions(source: Source.server));
    if (!mounted) return;
    setState(() {
      _firstPage
        ..clear()
        ..addEntries(snapshot.docs.map((doc) => MapEntry(doc.id, doc)));
      _olderPages.clear();
      _cursor = snapshot.docs.isEmpty ? null : snapshot.docs.last;
      _hasMore = snapshot.docs.length == widget.pageSize;
      _loading = false;
      _loadingMore = false;
      _error = null;
    });
  }

  List<Map<String, dynamic>> _items() {
    final docs = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{
      ..._olderPages,
      ..._firstPage,
    }.values;
    var items = docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
    if (widget.where != null) items = items.where(widget.where!).toList();
    if (widget.sort != null) items.sort(widget.sort!);
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _items();
    final list = ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: widget.padding,
      itemCount: items.isEmpty && (_loading || _error != null || !_hasMore)
          ? 1
          : items.length + (_hasMore || _loadingMore || _error != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (items.isEmpty) {
          if (_loading) {
            return SizedBox(
              height: MediaQuery.sizeOf(context).height * .6,
              child: Center(
                child: CircularProgressIndicator(color: widget.progressColor),
              ),
            );
          }
          if (_error != null) {
            return SizedBox(
              height: MediaQuery.sizeOf(context).height * .6,
              child: Center(
                child: AppListState(
                  title: 'Impossibile caricare gli elementi',
                  subtitle: 'Controlla la connessione e riprova.',
                  icon: Icons.cloud_off_outlined,
                  isError: true,
                  actionLabel: 'Riprova',
                  onAction: _loadMore,
                ),
              ),
            );
          }
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * .6,
            child: Center(
              child: AppListState(
                title: widget.emptyText,
                icon: Icons.inbox_outlined,
              ),
            ),
          );
        }
        if (index < items.length)
          return widget.itemBuilder(context, items[index]);
        if (_loadingMore) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: CircularProgressIndicator(color: widget.progressColor),
            ),
          );
        }
        return Center(
          child: TextButton.icon(
            onPressed: _loadMore,
            icon: Icon(_error == null ? Icons.expand_more : Icons.refresh),
            label: Text(_error == null ? 'Carica precedenti' : 'Riprova'),
            style: TextButton.styleFrom(foregroundColor: widget.errorColor),
          ),
        );
      },
    );
    if (!widget.refreshEnabled) return list;
    return RefreshIndicator(
      color: widget.progressColor,
      onRefresh: _refresh,
      child: list,
    );
  }
}

class LivePaginatedMessageList extends StatefulWidget {
  final Query<Map<String, dynamic>> query;
  final Widget Function(BuildContext, Map<String, dynamic>) itemBuilder;
  final String emptyText;
  final EdgeInsetsGeometry padding;
  final int pageSize;
  final Color progressColor;

  const LivePaginatedMessageList({
    super.key,
    required this.query,
    required this.itemBuilder,
    this.emptyText = '',
    this.padding = const EdgeInsets.all(16),
    this.pageSize = 50,
    this.progressColor = const Color(0xFFFFB800),
  });

  @override
  State<LivePaginatedMessageList> createState() =>
      _LivePaginatedMessageListState();
}

class _LivePaginatedMessageListState extends State<LivePaginatedMessageList> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _subscription;
  final Map<String, QueryDocumentSnapshot<Map<String, dynamic>>> _messages = {};
  QueryDocumentSnapshot<Map<String, dynamic>>? _cursor;
  bool _hasOlder = true;
  bool _loadingInitial = true;
  bool _loadingOlder = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _subscription = widget.query
        .limit(widget.pageSize)
        .snapshots()
        .listen(
          (snapshot) {
            if (!mounted) return;
            setState(() {
              for (final doc in snapshot.docs) {
                _messages[doc.id] = doc;
              }
              final firstSnapshot = _cursor == null;
              _cursor ??= snapshot.docs.isEmpty ? null : snapshot.docs.last;
              if (firstSnapshot) {
                _hasOlder = snapshot.docs.length == widget.pageSize;
              }
              _loadingInitial = false;
              _error = null;
            });
          },
          onError: (Object error) {
            if (!mounted) return;
            setState(() {
              _error = error;
              _loadingInitial = false;
            });
          },
        );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _orderedMessages() {
    final docs = _messages.values.toList();
    docs.sort((a, b) {
      final aTime = a.data()['created_at'];
      final bTime = b.data()['created_at'];
      if (aTime is Timestamp && bTime is Timestamp) {
        final order = bTime.compareTo(aTime);
        if (order != 0) return order;
      } else if (aTime is Timestamp) {
        return -1;
      } else if (bTime is Timestamp) {
        return 1;
      }
      return b.id.compareTo(a.id);
    });
    return docs;
  }

  Future<void> _loadOlder() async {
    if (_loadingOlder || !_hasOlder || _cursor == null) return;
    setState(() {
      _loadingOlder = true;
      _error = null;
    });
    try {
      final snapshot = await widget.query
          .startAfterDocument(_cursor!)
          .limit(widget.pageSize)
          .get();
      if (!mounted) return;
      setState(() {
        for (final doc in snapshot.docs) {
          _messages[doc.id] = doc;
        }
        if (snapshot.docs.isNotEmpty) _cursor = snapshot.docs.last;
        _hasOlder = snapshot.docs.length == widget.pageSize;
        _loadingOlder = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loadingOlder = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final docs = _orderedMessages();
    if (_loadingInitial && docs.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: widget.progressColor),
      );
    }
    if (_error != null && docs.isEmpty) {
      return const Center(
        child: AppListState(
          title: 'Impossibile caricare i messaggi',
          subtitle: 'Controlla la connessione e riprova.',
          icon: Icons.cloud_off_outlined,
          isError: true,
        ),
      );
    }
    if (docs.isEmpty && !_hasOlder) {
      return Center(
        child: AppListState(
          title: widget.emptyText,
          icon: Icons.chat_bubble_outline_rounded,
        ),
      );
    }
    return ListView.builder(
      reverse: true,
      padding: widget.padding,
      itemCount: docs.length + (_hasOlder ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < docs.length) {
          final doc = docs[index];
          return widget.itemBuilder(context, {...doc.data(), 'id': doc.id});
        }
        if (_loadingOlder) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: CircularProgressIndicator(color: widget.progressColor),
            ),
          );
        }
        return Center(
          child: TextButton.icon(
            onPressed: _loadOlder,
            icon: Icon(_error == null ? Icons.expand_less : Icons.refresh),
            label: Text(
              _error == null ? 'Carica messaggi precedenti' : 'Riprova',
            ),
          ),
        );
      },
    );
  }
}
