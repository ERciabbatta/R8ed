import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:r8ed/pages/profile_viewer.dart';
import 'package:r8ed/services/authService.dart';

class RegisterClient extends StatefulWidget {
  const RegisterClient({super.key});

  @override
  State<RegisterClient> createState() => _RegisterClientState();
}

class _RegisterClientState extends State<RegisterClient> {
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _grey = Color(0xFF6B7385);
  static const _line = Color(0xFFA3A8BA);

  final _scannerController = MobileScannerController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  bool _isProcessingScan = false;
  bool _isRegistering = false;
  String? _targetId;
  String? _targetType;
  String? _targetName;
  String? _error;

  bool get _isFormStep => _targetId != null;

  @override
  void dispose() {
    _scannerController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _handleScan(BarcodeCapture capture) async {
    if (_isProcessingScan) return;
    final code = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .whereType<String>()
        .firstWhere(
          (value) => value.isNotEmpty,
      orElse: () => '',
    );
    if (code.isEmpty || code.contains('/')) return;

    _isProcessingScan = true;
    await _scannerController.stop();
    try {
      final qr = await FirebaseFirestore.instance
          .collection('qr_codes')
          .doc(code)
          .get();
      final data = qr.data() ?? <String, dynamic>{};
      final workerId = data['worker_id'] as String?;
      final employerId = data['employer_id'] as String?;
      final targetId = workerId ?? employerId;
      final targetType = workerId != null ? 'worker' : 'employer';
      if (targetId == null || targetId.isEmpty) {
        throw AuthException('QR code non valido o non associato a un profilo');
      }

      if (!mounted) return;
      setState(() {
        _targetId = targetId;
        _targetType = targetType;
        _targetName = targetType == 'worker' ? 'professionista' : 'azienda';
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is AuthException
            ? e.message
            : 'Impossibile leggere il QR code. Riprova.';
      });
      _isProcessingScan = false;
      await _scannerController.start();
    }
  }

  Future<void> _register() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    if (firstName.isEmpty || lastName.isEmpty) {
      setState(() => _error = 'Inserisci nome e cognome');
      return;
    }
    final targetId = _targetId;
    final targetType = _targetType;
    if (targetId == null || targetType == null) return;

    setState(() {
      _isRegistering = true;
      _error = null;
    });
    try {
      await AuthService().registerAnonymousCustomer(
        firstName: firstName,
        lastName: lastName,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => targetType == 'worker'
              ? WorkerProfileViewer(workerId: targetId)
              : EmployerProfileViewer(employerId: targetId),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isRegistering = false;
        _error = AuthService.errorMessage(e);
      });
    }
  }

  void _restartScan() {
    setState(() {
      _targetId = null;
      _targetType = null;
      _targetName = null;
      _error = null;
      _isProcessingScan = false;
    });
    _scannerController.start();
  }

  Widget _logo() {
    final base = GoogleFonts.montserrat(
      fontSize: 44,
      fontWeight: FontWeight.w800,
      color: _navy,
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

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: _navy,
                size: 22,
              ),
            ),
          ),
          _logo(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Column(
            children: [
              _header(),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'La scansione QR è disponibile dall\'app mobile.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        color: _navy,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: _isFormStep ? _registrationForm() : _scanner(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scanner() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: Text(
            'Scansiona il QR code',
            style: GoogleFonts.montserrat(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
          child: Text(
            'Inquadra il QR code presente sul profilo del professionista.',
            style: GoogleFonts.montserrat(
              fontSize: 12.5,
              height: 1.4,
              color: _grey,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  MobileScanner(
                    controller: _scannerController,
                    onDetect: _handleScan,
                  ),
                  IgnorePointer(
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        border: Border.all(color: _gold, width: 3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: _errorMessage(),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Center(
            child: Text(
              'Prima scansiona il QR code, poi inserisci i tuoi dati per lasciare una recensione.',
              textAlign: TextAlign.center,
              style: GoogleFonts.montserrat(color: _grey, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140B1A3A),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2, left: 4),
                child: Icon(Icons.person_rounded, color: _navy, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'I tuoi dati',
                      style: GoogleFonts.montserrat(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                      ),
                    ),
                    Text(
                      'Raccontaci di te.',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        color: _grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _registrationForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Registrati per lasciare la recensione',
            style: GoogleFonts.montserrat(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Hai scansionato il profilo di un ${_targetName ?? 'profilo'}.',
            style: GoogleFonts.montserrat(
              fontSize: 12.5,
              height: 1.4,
              color: _grey,
            ),
          ),
          const SizedBox(height: 22),
          _card(
            children: [
              _field(
                controller: _firstNameController,
                label: 'Nome',
                hint: 'Il tuo nome',
              ),
              const SizedBox(height: 14),
              _field(
                controller: _lastNameController,
                label: 'Cognome',
                hint: 'Il tuo cognome',
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _errorMessage(),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton(
              onPressed: _isRegistering ? null : _register,
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: _navy,
                disabledBackgroundColor: _gold,
                elevation: 0,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isRegistering
                  ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _navy,
                ),
              )
                  : Text(
                'Continua alla recensione',
                style: GoogleFonts.montserrat(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: GestureDetector(
              onTap: _isRegistering ? null : _restartScan,
              child: Text(
                'Scansiona un altro QR code',
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  OutlineInputBorder _border(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      keyboardType: TextInputType.name,
      cursorColor: _navy,
      style: GoogleFonts.montserrat(fontSize: 15, color: _navy),
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: GoogleFonts.montserrat(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: _navy,
        ),
        floatingLabelStyle: GoogleFonts.montserrat(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: _navy,
        ),
        hintText: hint,
        hintStyle: GoogleFonts.montserrat(fontSize: 15, color: _navy),
        contentPadding:
        const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        enabledBorder: _border(_line, 1.5),
        focusedBorder: _border(_navy, 1.8),
      ),
    );
  }

  Widget _errorMessage() {
    return Text(
      _error!,
      textAlign: TextAlign.center,
      style: GoogleFonts.montserrat(
        color: Colors.red.shade700,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}