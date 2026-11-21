import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/pages/privacy_policy.dart';
import 'package:r8ed/pages/terms_and_condition.dart';
import 'package:r8ed/services/consent_service.dart';
import 'package:r8ed/widgets/authService.dart';
import 'package:google_places_autocomplete_text_field/google_places_autocomplete_text_field.dart';

const String _googlePlacesApiKey =
String.fromEnvironment('GOOGLE_PLACES_API_KEY');

class RegisterEmployer extends StatefulWidget {
  final Map<String, dynamic> userData;

  const RegisterEmployer({super.key, this.userData = const {}});

  @override
  State<RegisterEmployer> createState() => _RegisterEmployerState();
}

class _RegisterEmployerState extends State<RegisterEmployer> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _birthController = TextEditingController();
  final _phoneController = TextEditingController();
  final _companyController = TextEditingController();
  final _companyPhoneController = TextEditingController();
  final _vatController = TextEditingController();
  final _addressController = TextEditingController();

  String? _selectedAddress;
  String? _placeId;
  double? _latitude;
  double? _longitude;

  bool _locationSelected = false;
  DateTime? _birthDate;
  bool _anonymous = false;
  bool _obscure = true;
  bool _loading = false;
  bool _acceptedTerms = false;

  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _line = Color(0xFFE3E6EE);

  @override
  void initState() {
    super.initState();

    _emailController = TextEditingController(
      text: widget.userData['email'] as String? ?? '',
    );

    _passwordController = TextEditingController(
      text: widget.userData['password'] as String? ?? '',
    );

    _addressController.addListener(_onAddressChanged);
  }

  @override
  void dispose() {
    _addressController.removeListener(_onAddressChanged);

    _emailController.dispose();
    _passwordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _birthController.dispose();
    _phoneController.dispose();
    _companyController.dispose();
    _companyPhoneController.dispose();
    _vatController.dispose();
    _addressController.dispose();

    super.dispose();
  }

  void _onAddressChanged() {
    if (!_locationSelected) return;

    if (_addressController.text.trim() != _selectedAddress) {
      setState(() {
        _selectedAddress = null;
        _placeId = null;
        _latitude = null;
        _longitude = null;
        _locationSelected = false;
      });
    }
  }

  void _clearLocationData() {
    _selectedAddress = null;
    _placeId = null;
    _latitude = null;
    _longitude = null;
    _locationSelected = false;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Future<void> _pickBirthDate() async {
    FocusScope.of(context).unfocus();

    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ??
          DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _navy,
              onPrimary: Colors.white,
              onSurface: _navy,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _birthDate = picked;
        _birthController.text = _formatDate(picked);
      });
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _addressField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GooglePlacesAutoCompleteTextFormField(
          textEditingController: _addressController,
          config: GoogleApiConfig(
            apiKey: _googlePlacesApiKey,
            countries: const ['it'],
            languageCode: 'it',
            debounceTime: 500,
            fetchPlaceDetailsWithCoordinates: true,
          ),
          minInputLength: 3,
          maxHeight: 220,
          keepFocusAfterSuggestionSelection: true,
          cursorColor: _navy,
          keyboardType: TextInputType.streetAddress,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Indirizzo',
            hintStyle: GoogleFonts.montserrat(
              fontSize: 14,
              color: _grey,
            ),
            prefixIcon: const Icon(
              Icons.location_on_outlined,
              color: _navy,
              size: 20,
            ),
            suffixIcon: _locationSelected
                ? const Icon(
              Icons.verified_rounded,
              color: Colors.green,
              size: 21,
            )
                : const Icon(
              Icons.search_rounded,
              color: _grey,
              size: 20,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _navy,
                width: 1.5,
              ),
            ),
          ),
          style: GoogleFonts.montserrat(
            fontSize: 14,
            color: _navy,
          ),
          onSuggestionClicked: (prediction) {
            setState(() {
              _clearLocationData();
              _placeId = prediction.placeId;
            });
          },
          onPredictionWithCoordinatesReceived: (prediction) {
            final lat = double.tryParse('${prediction.lat}');
            final lng = double.tryParse('${prediction.lng}');
            final formattedAddress =
            prediction.formattedAddress?.trim();

            if (lat == null ||
                lng == null ||
                formattedAddress == null ||
                formattedAddress.isEmpty ||
                prediction.placeId == null ||
                prediction.placeId!.isEmpty) {
              setState(_clearLocationData);
              return;
            }

            setState(() {
              _selectedAddress = formattedAddress;
              _placeId = prediction.placeId;
              _latitude = lat;
              _longitude = lng;
              _locationSelected = true;

              if (_addressController.text.trim() != formattedAddress) {
                _addressController.removeListener(_onAddressChanged);
                _addressController.text = formattedAddress;
                _addressController.addListener(_onAddressChanged);
              }
            });
          },
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(
              _locationSelected
                  ? Icons.check_circle_outline
                  : Icons.info_outline,
              size: 14,
              color: _locationSelected ? Colors.green : _grey,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _locationSelected
                    ? 'Indirizzo verificato tramite Google Maps'
                    : 'Seleziona un indirizzo tra i suggerimenti',
                style: GoogleFonts.montserrat(
                  fontSize: 11,
                  color: _locationSelected ? Colors.green : _grey,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final company = _companyController.text.trim();
    final companyPhone = _companyPhoneController.text.trim();
    final vat = _vatController.text.trim();
    final address = _addressController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError('Inserisci email e password');
      return;
    }

    if (company.isEmpty || vat.isEmpty || address.isEmpty) {
      _showError('Compila tutti i campi');
      return;
    }

    if (companyPhone.isEmpty) {
      _showError('Inserisci il numero di telefono dell\'azienda');
      return;
    }

    if (_firstNameController.text.trim().isEmpty ||
        _lastNameController.text.trim().isEmpty) {
      _showError('Inserisci nome e cognome');
      return;
    }

    if (_birthDate == null) {
      _showError('Inserisci la data di nascita');
      return;
    }

    if (_phoneController.text.trim().isEmpty) {
      _showError('Inserisci il numero di telefono');
      return;
    }

    if (vat.contains('/')) {
      _showError('Partita IVA non valida');
      return;
    }

    if (!_locationSelected ||
        _selectedAddress == null ||
        _placeId == null ||
        _latitude == null ||
        _longitude == null ||
        address != _selectedAddress) {
      _showError(
        'Seleziona un indirizzo valido dai suggerimenti di Google Maps',
      );
      return;
    }

    if (!_acceptedTerms) {
      _showError('Accetta Termini e Condizioni e Privacy Policy per continuare');
      return;
    }

    if (_googlePlacesApiKey.isEmpty) {
      _showError('Configurazione Google Places mancante');
      return;
    }

    setState(() => _loading = true);

    try {
      await AuthService().registerEmployer(
        email: email,
        password: password,
        company: company,
        companyPhone: companyPhone,
        vatNumber: vat,
        address: _selectedAddress!,
        anonymous: _anonymous,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        phone: _phoneController.text.trim(),
        birthDate: _birthDate!,
      );

      await ConsentService.record(role: 'employer');

      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      _showError('Registrazione completata, ora accedi');

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/login',
            (route) => route.isFirst,
      );
    } catch (e) {
      if (!mounted) return;
      _showError(AuthService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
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
          TextSpan(
            text: '8',
            style: base.copyWith(color: _gold),
          ),
          const TextSpan(text: 'ed'),
        ],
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
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0B1A3A),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _navy, size: 22),
              const SizedBox(width: 10),
              Text(
                title,
                style: GoogleFonts.montserrat(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 32),
              child: Text(
                subtitle,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  color: _grey,
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _field({
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool password = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization =
        TextCapitalization.none,
  }) {
    return TextField(
      controller: controller,
      obscureText: password && _obscure,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      cursorColor: _navy,
      style: GoogleFonts.montserrat(
        fontSize: 14,
        color: _navy,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.montserrat(
          fontSize: 14,
          color: _grey,
        ),
        prefixIcon: Icon(
          icon,
          color: _navy,
          size: 20,
        ),
        suffixIcon: password
            ? IconButton(
          onPressed: () {
            setState(() => _obscure = !_obscure);
          },
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            color: _navy,
            size: 20,
          ),
        )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: _navy,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _anonymousSwitch() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Annuncio anonimo',
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Nascondi il nome dell\'azienda negli annunci',
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  color: _grey,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: _anonymous,
          onChanged: (value) {
            setState(() => _anonymous = value);
          },
          thumbColor: const WidgetStatePropertyAll(Colors.white),
          trackColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                ? _navy
                : _line,
          ),
          trackOutlineColor:
          const WidgetStatePropertyAll(Colors.transparent),
        ),
      ],
    );
  }

  Widget _termsCheckbox() {
    final base = GoogleFonts.montserrat(
      fontSize: 12,
      height: 1.4,
      color: _grey,
    );
    final link = base.copyWith(
      color: _navy,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: _acceptedTerms,
            onChanged: (value) {
              setState(() => _acceptedTerms = value ?? false);
            },
            activeColor: _navy,
            checkColor: Colors.white,
            side: const BorderSide(color: _grey, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Wrap(
              children: [
                Text('Ho letto e accetto i ', style: base),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const TermsAndCondition(),
                    ),
                  ),
                  child: Text('Termini e Condizioni', style: link),
                ),
                Text(' e la ', style: base),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PrivacyPolicy(),
                    ),
                  ),
                  child: Text('Privacy Policy', style: link),
                ),
              ],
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
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: _navy,
                        size: 24,
                      ),
                    ),
                  ),
                  _logo(),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Crea il tuo profilo azienda',
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Trova i migliori talenti per far crescere\nil tuo business.',
                textAlign: TextAlign.center,
                style: GoogleFonts.montserrat(
                  fontSize: 12,
                  height: 1.4,
                  color: _grey,
                ),
              ),
              const SizedBox(height: 22),

              _card(
                icon: Icons.mail_outline_rounded,
                title: 'Account',
                children: [
                  _field(
                    hint: 'Email',
                    icon: Icons.mail_outline_rounded,
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    hint: 'Password',
                    icon: Icons.lock_outline_rounded,
                    controller: _passwordController,
                    password: true,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              _card(
                icon: Icons.apartment_rounded,
                title: 'Dati Azienda',
                subtitle: 'Le informazioni della tua attività.',
                children: [
                  _field(
                    hint: 'Compagnia / Ragione sociale',
                    icon: Icons.apartment_rounded,
                    controller: _companyController,
                    keyboardType: TextInputType.name,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    hint: 'P.IVA',
                    icon: Icons.description_outlined,
                    controller: _vatController,
                    textCapitalization: TextCapitalization.characters,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    hint: 'Telefono azienda',
                    icon: Icons.phone_in_talk_outlined,
                    controller: _companyPhoneController,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  _addressField(),
                  const SizedBox(height: 18),
                  _anonymousSwitch(),
                ],
              ),

              const SizedBox(height: 16),

              _card(
                icon: Icons.person_outline_rounded,
                title: 'Dati del datore di lavoro',
                subtitle: 'Le tue informazioni personali.',
                children: [
                  _field(
                    hint: 'Nome',
                    icon: Icons.person_outline_rounded,
                    controller: _firstNameController,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  _field(
                    hint: 'Cognome',
                    icon: Icons.person_outline_rounded,
                    controller: _lastNameController,
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: _pickBirthDate,
                    child: AbsorbPointer(
                      child: _field(
                        hint: 'Data di nascita',
                        icon: Icons.calendar_today_outlined,
                        controller: _birthController,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _field(
                    hint: 'Numero di telefono',
                    icon: Icons.phone_outlined,
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),

              const SizedBox(height: 20),

              _termsCheckbox(),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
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
                  child: _loading
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: _navy,
                    ),
                  )
                      : Text(
                    'Crea account',
                    style: GoogleFonts.montserrat(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _navy,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Hai già un account? ',
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      color: _grey,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacementNamed(
                        context,
                        '/login',
                      );
                    },
                    child: Text(
                      'Accedi',
                      style: GoogleFonts.montserrat(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _navy,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}