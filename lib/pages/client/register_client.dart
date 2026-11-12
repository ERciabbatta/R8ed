import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:r8ed/pages/profile_viewer.dart';
import 'package:r8ed/widgets/authService.dart';

class RegisterClient extends StatefulWidget {
  const RegisterClient({super.key});

  @override
  State<RegisterClient> createState() => _RegisterClientState();
}

class _RegisterClientState extends State<RegisterClient> {
  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);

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
      final targetType = workerId != null
          ? 'worker'
          : data['target_type']?.toString() ?? 'employer';
      if (targetId == null || targetId.isEmpty) {
        throw AuthException('QR code non valido o non associato a un profilo');
      }

      if (!mounted) return;
      setState(() {
        _targetId = targetId;
        _targetType = targetType;
        _targetName = targetType == 'worker'
            ? 'professionista'
            : targetType == 'employer_company'
                ? 'azienda'
                : 'datore di lavoro';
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

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return const Scaffold(
        body: Center(
          child: Text('La scansione QR è disponibile dall’app mobile.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(
          _isFormStep ? 'Registrazione cliente' : 'Scansiona il QR code',
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: _navy,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: _isFormStep ? _registrationForm() : _scanner(),
      ),
    );
  }

  Widget _scanner() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              MobileScanner(
                controller: _scannerController,
                onDetect: _handleScan,
              ),
              IgnorePointer(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    border: Border.all(color: _gold, width: 3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              Positioned(
                bottom: 24,
                left: 24,
                right: 24,
                child: Text(
                  'Inquadra il QR code presente sul profilo del professionista',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.montserrat(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    shadows: const [
                      Shadow(color: Colors.black, blurRadius: 6),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_error != null) _errorMessage(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Prima scansiona il QR code, poi inserisci i tuoi dati per lasciare una recensione.',
            textAlign: TextAlign.center,
            style: GoogleFonts.montserrat(color: _grey, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _registrationForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Profilo scansionato',
            style: GoogleFonts.montserrat(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _grey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _targetName ?? 'Profilo',
            style: GoogleFonts.montserrat(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Registrati per lasciare la recensione',
            style: GoogleFonts.montserrat(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _navy,
            ),
          ),
          const SizedBox(height: 16),
          _field(
            controller: _firstNameController,
            hint: 'Nome',
            icon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 12),
          _field(
            controller: _lastNameController,
            hint: 'Cognome',
            icon: Icons.person_outline_rounded,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            _errorMessage(),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _isRegistering ? null : _register,
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: _navy,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isRegistering
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'Continua alla recensione',
                      style: GoogleFonts.montserrat(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _isRegistering ? null : _restartScan,
              child: const Text('Scansiona un altro QR code'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: _navy),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _navy, width: 1.5),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _errorMessage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        _error!,
        textAlign: TextAlign.center,
        style: GoogleFonts.montserrat(
          color: Colors.red.shade700,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
