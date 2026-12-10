import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/app_feedback.dart';

class NotificationPreferencesPage extends StatefulWidget {
  const NotificationPreferencesPage({required this.isWorker, super.key});

  final bool isWorker;

  @override
  State<NotificationPreferencesPage> createState() =>
      _NotificationPreferencesPageState();
}

class _NotificationPreferencesPageState
    extends State<NotificationPreferencesPage> {
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _line = Color(0xFFD5D9E4);
  static const _muted = Color(0xFFB4BED3);
  static const _border = Color(0xFF9AA0B5);

  static const _preferences = <(String, String, String, IconData)>[
    (
      'match',
      'Match',
      'Nuove opportunità in linea con il tuo profilo.',
      Icons.auto_awesome_rounded,
    ),
    (
      'jobs',
      'Lavori e candidature',
      'Aggiornamenti su candidature, assegnazioni e lavori.',
      Icons.work_outline_rounded,
    ),
    (
      'reviews',
      'Recensioni',
      'Aggiornamenti sulle recensioni ricevute.',
      Icons.star_outline_rounded,
    ),
    (
      'system',
      'Sistema e documenti',
      'Comunicazioni di servizio e aggiornamenti sui documenti.',
      Icons.info_outline_rounded,
    ),
    (
      'messages',
      'Messaggi',
      'Avvisi quando ricevi un nuovo messaggio.',
      Icons.chat_bubble_outline_rounded,
    ),
  ];

  final Map<String, bool> _values = {
    'push_enabled': true,
    for (final (key, _, _, _) in _preferences) key: true,
  };
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  DocumentReference<Map<String, dynamic>>? get _userDocument {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('private_users').doc(uid);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final document = _userDocument;
    if (document == null) {
      setState(() {
        _loading = false;
        _loadError = 'Utente non autenticato';
      });
      return;
    }

    try {
      final snapshot = await document.get();
      final preferences =
          snapshot.data()?['notification_preferences'] as Map<String, dynamic>?;
      if (!mounted) return;
      setState(() {
        for (final key in _values.keys) {
          final value = preferences?[key];
          if (value is bool) _values[key] = value;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Impossibile caricare le preferenze. Riprova.';
      });
    }
  }

  Future<void> _save(String key, bool value) async {
    final document = _userDocument;
    if (document == null) {
      showAppFeedback(
        context,
        'Utente non autenticato',
        tone: AppFeedbackTone.error,
      );
      return;
    }

    final previous = _values[key]!;
    setState(() {
      _values[key] = value;
      _saving = true;
    });

    try {
      await document.update({'notification_preferences.$key': value});
      if (!mounted) return;
      showAppFeedback(context, 'Preferenze aggiornate');
    } on FirebaseException catch (error) {
      if (!mounted) return;
      setState(() => _values[key] = previous);
      showAppFeedback(
        context,
        error.code == 'permission-denied'
            ? 'Non è possibile aggiornare le preferenze con questo account.'
            : 'Non è stato possibile aggiornare le preferenze. Riprova.',
        tone: AppFeedbackTone.error,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _values[key] = previous);
      showAppFeedback(
        context,
        'Non è stato possibile aggiornare le preferenze. Riprova.',
        tone: AppFeedbackTone.error,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 38,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      height: 1,
    );
    return RichText(
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'R'),
          TextSpan(text: '8', style: base.copyWith(color: _gold)),
          const TextSpan(text: 'ed'),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 24, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: _muted,
                    size: 34,
                  ),
                ),
                const Spacer(),
                _logo(),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 4),
              child: Text(
                'Preferenze notifiche',
                style: GoogleFonts.montserrat(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _switchRow({
    required String title,
    required String description,
    required IconData icon,
    required String keyName,
  }) {
    return SwitchListTile(
      value: _values[keyName] ?? true,
      onChanged: _saving ? null : (value) => _save(keyName, value),
      activeTrackColor: _navy,
      inactiveTrackColor: const Color(0xFFD5D9E4),
      secondary: Icon(icon, color: _navy, size: 24),
      title: Text(
        title,
        style: GoogleFonts.montserrat(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: _navy,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          description,
          style: GoogleFonts.montserrat(
            fontSize: 12,
            color: _grey,
            height: 1.35,
          ),
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    );
  }

  Widget _group(List<Widget> children) {
    return Container(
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
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              const Divider(height: 1, indent: 58, endIndent: 18, color: _line),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _preferences
        .where((preference) => widget.isWorker || preference.$1 != 'match')
        .toList();

    return Scaffold(
      backgroundColor: _navy,
      body: Column(
        children: [
          _header(context),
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
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: _gold),
                      )
                    : _loadError != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _loadError!,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.montserrat(
                              color: _grey,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
                            child: Text(
                              'Scegli quali notifiche push ricevere. Le notifiche nell’app resteranno disponibili.',
                              style: GoogleFonts.montserrat(
                                fontSize: 13,
                                color: _grey,
                                height: 1.45,
                              ),
                            ),
                          ),
                          _group([
                            _switchRow(
                              title: 'Notifiche push',
                              description: 'Attiva o disattiva tutti gli avvisi.',
                              icon: Icons.notifications_active_outlined,
                              keyName: 'push_enabled',
                            ),
                          ]),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
                            child: Text(
                              'Categorie',
                              style: GoogleFonts.montserrat(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: _navy,
                              ),
                            ),
                          ),
                          _group([
                            for (var i = 0; i < categories.length; i++) ...[
                              _switchRow(
                                title: categories[i].$2,
                                description: categories[i].$1 == 'jobs' &&
                                        !widget.isWorker
                                    ? 'Nuove candidature e aggiornamenti sui lavori pubblicati.'
                                    : categories[i].$3,
                                icon: categories[i].$4,
                                keyName: categories[i].$1,
                              ),
                              if (i != categories.length - 1)
                                const Divider(
                                  height: 1,
                                  indent: 58,
                                  endIndent: 18,
                                  color: _line,
                                ),
                            ],
                          ]),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
