import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:r8ed/widgets/app_feedback.dart';
import 'package:r8ed/widgets/app_list_state.dart';

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key, required this.isWorker});

  final bool isWorker;

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  static const _navy = Color(0xFF0B1A3A);
  static const _bg = Color(0xFFEFF2F9);
  static const _grey = Color(0xFF6B7385);
  static const _gold = Color(0xFFFFB800);
  static const _border = Color(0xFFD5D9E4);
  static const _green = Color(0xFF23845B);

  bool get isWorker => widget.isWorker;

  String get _collection => isWorker ? 'private_workers' : 'private_employers';

  List<_DocumentItem> get _items => isWorker
      ? const [
          _DocumentItem(
            keyName: 'cv',
            title: 'Curriculum',
            subtitle: 'Aggiungi il link al tuo curriculum online.',
            icon: Icons.badge_outlined,
            legacyCv: true,
          ),
          _DocumentItem(
            keyName: 'certifications',
            title: 'Certificazioni',
            subtitle: 'Attestati e qualifiche professionali.',
            icon: Icons.workspace_premium_outlined,
          ),
        ]
      : const [
          _DocumentItem(
            keyName: 'company_registration',
            title: 'Visura o documento aziendale',
            subtitle: 'Link alla documentazione dell’azienda.',
            icon: Icons.business_outlined,
          ),
          _DocumentItem(
            keyName: 'certifications',
            title: 'Certificazioni aziendali',
            subtitle: 'Certificazioni o altri documenti utili.',
            icon: Icons.verified_outlined,
          ),
        ];

  @override
  void initState() {
    super.initState();
    _publishPreviouslySavedLinks();
  }

  Future<void> _publishPreviouslySavedLinks() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final privateSnapshot = await FirebaseFirestore.instance
          .collection(_collection)
          .doc(uid)
          .get();
      final profile = privateSnapshot.data() ?? <String, dynamic>{};
      final privateDocuments =
          (profile['documents'] as Map<String, dynamic>?) ?? {};
      final links = <String, String>{};
      for (final item in _items) {
        final value = item.legacyCv
            ? profile['cv_url']
            : privateDocuments[item.keyName];
        if (value is String && value.trim().isNotEmpty) {
          links[item.legacyCv ? 'curriculum' : item.keyName] = value.trim();
        }
      }
      if (links.isEmpty) return;

      final publicCollection = isWorker ? 'workers' : 'employers';
      final publicRef = FirebaseFirestore.instance
          .collection(publicCollection)
          .doc(uid);
      final publicSnapshot = await publicRef.get();
      final published =
          (publicSnapshot.data()?['public_documents']
              as Map<String, dynamic>?) ??
          {};
      final missingLinks = <String, String>{
        for (final entry in links.entries)
          if (published[entry.key] != entry.value) entry.key: entry.value,
      };
      if (missingLinks.isNotEmpty) {
        await publicRef.set({
          'public_documents': missingLinks,
        }, SetOptions(merge: true));
      }
    } catch (_) {
      if (mounted) {
        showAppFeedback(
          context,
          'Non è stato possibile aggiornare il profilo. Riprova.',
          tone: AppFeedbackTone.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final stream = uid == null
        ? null
        : FirebaseFirestore.instance
              .collection(_collection)
              .doc(uid)
              .snapshots();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        title: Text(
          'Documenti',
          style: GoogleFonts.montserrat(fontWeight: FontWeight.w800),
        ),
      ),
      body: stream == null
          ? const Center(child: Text('Accedi per visualizzare i documenti.'))
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: AppListState(
                      title: 'Impossibile caricare i documenti',
                      subtitle: 'Controlla la connessione e riprova.',
                      icon: Icons.cloud_off_outlined,
                      isError: true,
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final profile = snapshot.data!.data() ?? {};
                final documents =
                    (profile['documents'] as Map<String, dynamic>?) ?? {};
                final urls = <String, String>{};
                for (final item in _items) {
                  final value = item.legacyCv
                      ? profile['cv_url']
                      : documents[item.keyName];
                  if (value is String) urls[item.keyName] = value.trim();
                }
                final savedCount = urls.values
                    .where((url) => url.isNotEmpty)
                    .length;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                  children: [
                    _summary(savedCount),
                    const SizedBox(height: 18),
                    Text(
                      'I tuoi documenti',
                      style: GoogleFonts.montserrat(
                        color: _navy,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final item in _items)
                      _documentCard(context, item, urls[item.keyName] ?? ''),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                      ),
                      child: Text(
                        'I link salvati compaiono nel tuo profilo e sono visibili agli utenti con account R8ed che lo consultano. Aggiungi solo documenti che vuoi condividere e controlla anche le impostazioni di accesso su Google Drive o Docs.',
                        style: GoogleFonts.montserrat(
                          color: _grey,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _summary(int savedCount) {
    final total = _items.length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.folder_copy_outlined, color: _gold, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$savedCount di $total documenti aggiunti',
                  style: GoogleFonts.montserrat(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  savedCount == total
                      ? 'La tua raccolta è aggiornata.'
                      : 'Puoi aggiungere o aggiornare i link quando vuoi.',
                  style: GoogleFonts.montserrat(
                    color: const Color(0xFFD7DCE8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _documentCard(BuildContext context, _DocumentItem item, String url) {
    final hasUrl = url.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100B1A3A),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF2F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, color: _navy),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: GoogleFonts.montserrat(
                        color: _navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hasUrl ? 'Link aggiunto' : 'Da aggiungere',
                      style: GoogleFonts.montserrat(
                        color: hasUrl ? _green : _grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                hasUrl
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                color: hasUrl ? _green : _grey,
                size: 21,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              item.subtitle,
              style: GoogleFonts.montserrat(color: _grey, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (hasUrl)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openLink(context, url),
                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                    label: const Text('Apri'),
                  ),
                ),
              if (hasUrl) const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _navy,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _editLink(context, item, url),
                  icon: Icon(hasUrl ? Icons.edit_outlined : Icons.add_link),
                  label: Text(hasUrl ? 'Modifica link' : 'Aggiungi link'),
                ),
              ),
              if (hasUrl) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Rimuovi link',
                  onPressed: () => _removeLink(context, item),
                  icon: const Icon(Icons.delete_outline_rounded, color: _grey),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  bool _isGoogleLink(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https') return false;
    const hosts = [
      'drive.google.com',
      'docs.google.com',
      'drive.usercontent.google.com',
    ];
    return hosts.any((host) => uri.host == host || uri.host.endsWith('.$host'));
  }

  Future<void> _editLink(
    BuildContext context,
    _DocumentItem item,
    String current,
  ) async {
    final controller = TextEditingController(text: current);
    String? error;
    final link = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Link: ${item.title}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Incolla un link Google Drive o Google Docs https.'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: 'https://drive.google.com/...',
                  errorText: error,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annulla'),
            ),
            TextButton(
              onPressed: () {
                final value = controller.text.trim();
                if (!_isGoogleLink(value)) {
                  setDialogState(
                    () => error = 'Inserisci un link Google valido.',
                  );
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              child: const Text('Salva'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (link == null) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final publicKey = item.legacyCv ? 'curriculum' : item.keyName;
    final privateRef = FirebaseFirestore.instance
        .collection(_collection)
        .doc(uid);
    final publicCollection = isWorker ? 'workers' : 'employers';
    final publicRef = FirebaseFirestore.instance
        .collection(publicCollection)
        .doc(uid);
    final batch = FirebaseFirestore.instance.batch();
    batch.set(
      privateRef,
      item.legacyCv
          ? {'cv_url': link}
          : {
              'documents': {item.keyName: link},
            },
      SetOptions(merge: true),
    );
    batch.set(publicRef, {
      'public_documents': {publicKey: link},
    }, SetOptions(merge: true));
    try {
      await batch.commit();
      if (context.mounted) {
        showAppFeedback(
          context,
          'Link salvato nel profilo.',
          tone: AppFeedbackTone.success,
        );
      }
    } catch (_) {
      if (context.mounted) {
        showAppFeedback(
          context,
          'Non è stato possibile salvare il link. Riprova.',
          tone: AppFeedbackTone.error,
        );
      }
    }
  }

  Future<void> _removeLink(BuildContext context, _DocumentItem item) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final publicKey = item.legacyCv ? 'curriculum' : item.keyName;
    try {
      final privateRef = FirebaseFirestore.instance
          .collection(_collection)
          .doc(uid);
      final publicCollection = isWorker ? 'workers' : 'employers';
      final publicRef = FirebaseFirestore.instance
          .collection(publicCollection)
          .doc(uid);
      final batch = FirebaseFirestore.instance.batch();
      batch.update(
        privateRef,
        item.legacyCv
            ? {'cv_url': FieldValue.delete()}
            : {'documents.${item.keyName}': FieldValue.delete()},
      );
      batch.update(publicRef, {
        FieldPath(['public_documents', publicKey]): FieldValue.delete(),
      });
      await batch.commit();
    } catch (_) {
      if (context.mounted) {
        showAppFeedback(
          context,
          'Non è stato possibile rimuovere il link. Riprova.',
          tone: AppFeedbackTone.error,
        );
      }
    }
  }

  Future<void> _openLink(BuildContext context, String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        showAppFeedback(
          context,
          'Non è stato possibile aprire il link.',
          tone: AppFeedbackTone.error,
        );
      }
    }
  }
}

class _DocumentItem {
  const _DocumentItem({
    required this.keyName,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.legacyCv = false,
  });

  final String keyName;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool legacyCv;
}
