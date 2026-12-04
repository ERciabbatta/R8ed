import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/app_feedback.dart';

/// Edit contact details of the signed-in account.
///
/// Works for every role:
/// - worker / customer: personal phone (users/{uid}.phone)
/// - employer: personal phone (users/{uid}.phone) and
///   company phone (employers/{uid}.company_phone)
///
/// The email is shown read-only: changing it requires re-authentication.
class ContactDetailsPage extends StatefulWidget {
  const ContactDetailsPage({super.key});

  @override
  State<ContactDetailsPage> createState() => _ContactDetailsPageState();
}

class _ContactDetailsPageState extends State<ContactDetailsPage> {
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _border = Color(0xFF9AA0B5);
  static const _chip = Color(0xFFE3E6EE);

  final _db = FirebaseFirestore.instance;
  final _phoneController = TextEditingController();
  final _companyPhoneController = TextEditingController();
  final _emailController = TextEditingController();

  late final User? _user = FirebaseAuth.instance.currentUser;

  bool _loading = true;
  bool _saving = false;
  bool _isEmployer = false;
  String _email = '';
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _companyPhoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  String _first(Map<String, dynamic> data, List<String> keys) {
    for (final k in keys) {
      final v = data[k]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  Future<void> _load() async {
    final user = _user;
    if (user == null) {
      setState(() {
        _loading = false;
        _loadError = 'Utente non autenticato';
      });
      return;
    }

    try {
      final userSnap = await _db.collection('users').doc(user.uid).get();
      final privateSnap = await _db
          .collection('private_users')
          .doc(user.uid)
          .get();
      final userData = userSnap.data() ?? <String, dynamic>{};
      final privateData = privateSnap.data() ?? <String, dynamic>{};
      final isEmployer = userData['role'] == 'employer';

      var companyPhone = '';
      if (isEmployer) {
        final employerSnap = await _db
            .collection('employers')
            .doc(user.uid)
            .get();
        companyPhone = _first(employerSnap.data() ?? <String, dynamic>{}, [
          'company_phone',
          'phone',
          'phone_number',
          'telefono',
        ]);
      }

      if (!mounted) return;
      setState(() {
        _isEmployer = isEmployer;
        _email = _first(privateData, ['email']).isNotEmpty
            ? _first(privateData, ['email'])
            : (user.email ?? '');
        _emailController.text = _email;
        _phoneController.text = _first(privateData, [
          'phone',
          'phone_number',
          'telefono',
        ]);
        _companyPhoneController.text = companyPhone;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Impossibile caricare i dati. Riprova.';
      });
    }
  }

  String? _validatePhone(String value, String label) {
    if (value.isEmpty) return 'Inserisci $label';
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final allowed = RegExp(r'^\+?[0-9 ()\-]+$');
    if (!allowed.hasMatch(value) || digits.length < 6 || digits.length > 15) {
      return 'Numero di telefono non valido';
    }
    return null;
  }

  void _showMessage(String message, {bool error = false}) {
    showAppFeedback(
      context,
      message,
      tone: error ? AppFeedbackTone.error : AppFeedbackTone.success,
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final user = _user;
    if (user == null) return;

    final phone = _phoneController.text.trim();
    final companyPhone = _companyPhoneController.text.trim();

    final phoneError = _validatePhone(phone, 'il numero di telefono');
    if (phoneError != null) {
      _showMessage(phoneError, error: true);
      return;
    }
    if (_isEmployer) {
      final companyError = _validatePhone(
        companyPhone,
        'il telefono dell\'azienda',
      );
      if (companyError != null) {
        _showMessage(companyError, error: true);
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final batch = _db.batch();
      batch.set(_db.collection('private_users').doc(user.uid), {
        'phone': phone,
      }, SetOptions(merge: true));
      if (_isEmployer) {
        batch.set(_db.collection('employers').doc(user.uid), {
          'company_phone': companyPhone,
        }, SetOptions(merge: true));
      }
      await batch.commit();
      if (!mounted) return;
      _showMessage('Dati di contatto aggiornati');
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showMessage(
        e.code == 'permission-denied'
            ? 'Non è possibile aggiornare questi dati con il tuo account.'
            : 'Non è stato possibile aggiornare i dati. Riprova.',
        error: true,
      );
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        'Non è stato possibile aggiornare i dati. Riprova.',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      color: _navy,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            Expanded(
              child: Text(
                'Dati di contatto',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.montserrat(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      ),
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _navy, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.montserrat(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Text(
                subtitle,
                style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
              ),
            ),
          ],
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 2),
      child: Text(
        text,
        style: GoogleFonts.montserrat(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: _grey,
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    TextInputType? keyboardType,
    bool readOnly = false,
  }) {
    OutlineInputBorder border(Color color, [double width = 1.2]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextField(
          controller: controller,
          readOnly: readOnly,
          enabled: !readOnly,
          keyboardType: keyboardType,
          cursorColor: _navy,
          style: GoogleFonts.montserrat(
            fontSize: 15,
            color: readOnly ? _grey : _navy,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.montserrat(fontSize: 15, color: _grey),
            filled: true,
            fillColor: readOnly ? _chip : Colors.white,
            prefixIcon: Icon(icon, color: readOnly ? _grey : _navy, size: 22),
            suffixIcon: readOnly
                ? const Icon(Icons.lock_outline_rounded, color: _grey, size: 18)
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            disabledBorder: border(_border),
            enabledBorder: border(_border),
            focusedBorder: border(_navy, 1.6),
          ),
        ),
      ],
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _gold));
    }
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _loadError!,
            textAlign: TextAlign.center,
            style: GoogleFonts.montserrat(fontSize: 13, color: _grey),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        _card(
          icon: Icons.person_outline_rounded,
          title: 'Contatti personali',
          subtitle: 'Come possono contattarti gli altri utenti.',
          children: [
            _field(
              label: 'Numero di telefono',
              hint: 'Numero di telefono',
              icon: Icons.phone_outlined,
              controller: _phoneController,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 14),
            _field(
              label: 'Email',
              hint: 'Email',
              icon: Icons.mail_outline_rounded,
              controller: _emailController,
              readOnly: true,
            ),
            const SizedBox(height: 8),
            Text(
              'L\'email è legata al tuo accesso e non può essere modificata da qui.',
              style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
            ),
          ],
        ),
        if (_isEmployer) ...[
          const SizedBox(height: 18),
          _card(
            icon: Icons.apartment_rounded,
            title: 'Contatti azienda',
            subtitle: 'Visibili nel profilo della tua azienda.',
            children: [
              _field(
                label: 'Telefono azienda',
                hint: 'Telefono azienda',
                icon: Icons.phone_in_talk_outlined,
                controller: _companyPhoneController,
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ],
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: _navy,
              disabledBackgroundColor: _gold,
              elevation: 0,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: _navy,
                    ),
                  )
                : Text(
                    'Salva modifiche',
                    style: GoogleFonts.montserrat(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _header(),
          Expanded(child: _body()),
        ],
      ),
    );
  }
}
