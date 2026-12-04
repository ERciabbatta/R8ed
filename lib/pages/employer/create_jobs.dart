import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/widgets/app_feedback.dart';
import 'package:google_places_autocomplete_text_field/google_places_autocomplete_text_field.dart';
import 'package:r8ed/services/job_service.dart';

// Passa la chiave tramite --dart-define, senza inserirla direttamente nel codice.
const String _googlePlacesApiKey = String.fromEnvironment(
  'GOOGLE_PLACES_API_KEY',
);

class CreateJobEmployer extends StatefulWidget {
  const CreateJobEmployer({super.key});

  @override
  State<CreateJobEmployer> createState() => _CreateJobEmployerState();
}

class _CreateJobEmployerState extends State<CreateJobEmployer> {
  // Stessa palette di HomeWorker
  static const _bg = Color(0xFFEFF2F9);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFFFB800);
  static const _goldDark = Color(0xFF7A5C00);
  static const _goldSoft = Color(0xFFFBE7A8);
  static const _grey = Color(0xFF4A5368);
  static const _border = Color(0xFF9AA0B5);
  static const _muted = Color(0xFFB4BED3);

  static const _levels = [
    ('Entry', 'Emergente'),
    ('Pro', 'Esperto'),
    ('Elite', 'Top level'),
  ];
  static const _payTypes = [
    ('Ore', 'Tariffa oraria', 'hourly'),
    ('Prestazione', 'A servizio', 'performance'),
  ];
  static const _payLabels = ['Tariffa oraria', 'Compenso a prestazione'];
  static const _payIcons = [Icons.schedule_rounded, Icons.handshake_outlined];
  static const _days = ['Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom'];
  static const _months = [
    'Gen',
    'Feb',
    'Mar',
    'Apr',
    'Mag',
    'Giu',
    'Lug',
    'Ago',
    'Set',
    'Ott',
    'Nov',
    'Dic',
  ];
  static const _maxPerRole = 99;

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  String? _selectedAddress;
  String? _placeId;
  double? _latitude;
  double? _longitude;
  bool _locationSelected = false;
  final Map<String, int> _roleCounts = {};
  List<String> _availableRoles = [];
  TextEditingController? _rolesCtrl;
  FocusNode? _rolesFocus;
  final _focus = FocusNode();
  final _amountCtrls = [
    TextEditingController(text: '15'),
    TextEditingController(text: '150'),
  ];

  int _level = 1;
  int _pay = 0;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _start = const TimeOfDay(hour: 18, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 23, minute: 0);
  bool _saving = false;

  TextEditingController get _amountCtrl => _amountCtrls[_pay];

  @override
  void initState() {
    super.initState();
    _descCtrl.addListener(() => setState(() {}));
    _locationCtrl.addListener(_onLocationTextChanged);
    for (final c in _amountCtrls) {
      c.addListener(() => setState(() {}));
    }
    _focus.addListener(() {
      if (_focus.hasFocus) {
        _amountCtrl.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _amountCtrl.text.length,
        );
      }
    });
    _loadRoles();
  }

  void _onLocationTextChanged() {
    if (_selectedAddress != null &&
        _locationCtrl.text.trim() != _selectedAddress) {
      setState(() {
        _selectedAddress = null;
        _placeId = null;
        _latitude = null;
        _longitude = null;
        _locationSelected = false;
      });
    }
  }

  Future<void> _loadRoles() async {
    try {
      final roles = await JobService.fetchAvailableRoles();
      if (!mounted) return;
      setState(() => _availableRoles = List<String>.from(roles));
    } catch (e) {
      debugPrint('errore caricamento roles: $e');
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.removeListener(_onLocationTextChanged);
    _locationCtrl.dispose();
    _focus.dispose();
    for (final c in _amountCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  String _fmtTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _fmtDate(DateTime d) =>
      '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}';

  double get _hours {
    var minutes =
        (_end.hour * 60 + _end.minute) - (_start.hour * 60 + _start.minute);
    if (minutes <= 0) minutes += 24 * 60;
    return minutes / 60;
  }

  String _fmtHours(double h) =>
      h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);

  int get _amount => int.tryParse(_amountCtrl.text.trim()) ?? 0;
  int get _requiredWorkers => _roleCounts.values.fold(0, (sum, n) => sum + n);

  int get _total => _pay == 0 ? (_amount * _hours).round() : _amount;

  void _toggleRole(String role) {
    setState(() {
      if (_roleCounts.containsKey(role)) {
        _roleCounts.remove(role);
      } else {
        _roleCounts[role] = 1;
      }
    });
    _rolesCtrl?.clear();
    _rolesFocus?.requestFocus();
  }

  void _changeCount(String role, int delta) {
    final current = _roleCounts[role] ?? 1;
    final next = (current + delta).clamp(1, _maxPerRole).toInt();
    if (next == current) return;
    setState(() => _roleCounts[role] = next);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(now) ? now : _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final s = await showTimePicker(
      context: context,
      initialTime: _start,
      helpText: 'Ora di inizio',
    );
    if (s == null || !mounted) return;
    final e = await showTimePicker(
      context: context,
      initialTime: _end,
      helpText: 'Ora di fine',
    );
    if (e == null) return;
    setState(() {
      _start = s;
      _end = e;
    });
  }

  void _snack(String msg) {
    showAppFeedback(context, msg, tone: AppFeedbackTone.error);
  }

  Future<void> _publish() async {
    final title = _titleCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    if (title.isEmpty) return _snack('Inserisci il titolo del job');
    if (desc.isEmpty) return _snack('Inserisci una descrizione');
    if (!_locationSelected ||
        _selectedAddress == null ||
        _placeId == null ||
        _latitude == null ||
        _longitude == null) {
      return _snack('Seleziona un indirizzo valido dai suggerimenti');
    }
    if (_roleCounts.isEmpty) {
      return _snack('Seleziona almeno una figura richiesta');
    }
    if (_amount <= 0) return _snack('Inserisci un importo valido');
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return _snack('Utente non autenticato');

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('jobs').add({
        'employer_id': uid,
        'title': title,
        'role': title,
        'description': desc,
        // Mantiene location come stringa per compatibilità con le schermate esistenti.
        'location': _selectedAddress,
        'location_data': {
          'formatted_address': _selectedAddress,
          'place_id': _placeId,
          'latitude': _latitude,
          'longitude': _longitude,
        },
        'level': _levels[_level].$1.toLowerCase(),
        'pay_type': _payTypes[_pay].$3,
        'amount': _amount,
        'budget': _total,
        'date': Timestamp.fromDate(
          DateTime(_date.year, _date.month, _date.day),
        ),
        'start': _fmtTime(_start),
        'end': _fmtTime(_end),
        'status': 'open',
        'required_workers': _requiredWorkers,
        'requested_roles': _roleCounts.keys.toList(),
        'role_counts': Map<String, int>.from(_roleCounts),
        'assigned_worker_ids': <String>[],
        'created_at': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack('Non è stato possibile pubblicare il job. Riprova.');
    }
  }

  // ───────────────────────── Building blocks ─────────────────────────

  Widget _logoHeader() {
    return Container(
      width: double.infinity,
      color: _navy,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 80),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: _gold,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Indietro',
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _gold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Crea Job',
              style: GoogleFonts.montserrat(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Trova il professionista giusto per il tuo evento',
              style: GoogleFonts.montserrat(fontSize: 13, color: _muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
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
      child: child,
    );
  }

  Widget _sectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: _navy, size: 30),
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
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: GoogleFonts.montserrat(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: _navy,
      ),
    ),
  );

  BoxDecoration _rowDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _border, width: 1.2),
    );
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.montserrat(fontSize: 13, color: _grey),
    filled: true,
    fillColor: Colors.white,
    counterText: '',
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _border, width: 1.2),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _gold, width: 1.6),
    ),
  );

  // ───────────────────────── Luogo ─────────────────────────

  Widget _locationField() {
    if (_googlePlacesApiKey.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _goldSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _gold),
        ),
        child: Text(
          'Per attivare la ricerca degli indirizzi configura '
          'GOOGLE_PLACES_API_KEY con --dart-define.',
          style: GoogleFonts.montserrat(
            fontSize: 12,
            color: _navy,
            height: 1.4,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GooglePlacesAutoCompleteTextFormField(
          textEditingController: _locationCtrl,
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
          cursorColor: _gold,
          keyboardType: TextInputType.streetAddress,
          textCapitalization: TextCapitalization.words,
          style: GoogleFonts.montserrat(fontSize: 13, color: _navy),
          decoration: _decoration('Cerca via, civico o struttura'),
          predictionBuilder: (prediction) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: _gold,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      prediction.description ?? '',
                      style: GoogleFonts.montserrat(fontSize: 12, color: _navy),
                    ),
                  ),
                ],
              ),
            );
          },
          overlayContainerBuilder: (child) => Material(
            elevation: 4,
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: child,
          ),
          onChanged: (value) {
            if (_selectedAddress != null && value.trim() != _selectedAddress) {
              setState(() {
                _selectedAddress = null;
                _placeId = null;
                _latitude = null;
                _longitude = null;
                _locationSelected = false;
              });
            }
          },
          onSuggestionClicked: (prediction) {
            final address = prediction.description?.trim() ?? '';
            setState(() {
              _selectedAddress = null;
              _placeId = prediction.placeId;
              _latitude = null;
              _longitude = null;
              _locationSelected = false;
            });
            _locationCtrl.text = address;
            _locationCtrl.selection = TextSelection.collapsed(
              offset: _locationCtrl.text.length,
            );
          },
          onPredictionWithCoordinatesReceived: (prediction) {
            final lat = double.tryParse('${prediction.lat}');
            final lng = double.tryParse('${prediction.lng}');
            final formattedAddress = prediction.formattedAddress?.trim();
            final address =
                (formattedAddress != null && formattedAddress.isNotEmpty)
                ? formattedAddress
                : _locationCtrl.text.trim();

            if (lat == null || lng == null || address.isEmpty) return;
            if (!mounted) return;

            setState(() {
              _selectedAddress = address;
              _placeId = prediction.placeId ?? _placeId;
              _latitude = lat;
              _longitude = lng;
              _locationSelected = _placeId != null;
              _locationCtrl.value = TextEditingValue(
                text: address,
                selection: TextSelection.collapsed(offset: address.length),
              );
            });
          },
          onError: (error) {
            debugPrint('Google Places error: $error');
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              _locationSelected
                  ? Icons.check_circle_rounded
                  : Icons.info_outline_rounded,
              size: 15,
              color: _locationSelected ? Colors.green : _grey,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _locationSelected
                    ? 'Indirizzo verificato da Google Maps'
                    : 'Seleziona uno dei risultati per confermare la posizione',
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

  // ───────────────────────── Figure richieste ─────────────────────────

  Widget _stepButton(IconData icon, bool enabled, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: enabled ? _goldSoft : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: enabled ? _gold : _border, width: 1.2),
        ),
        child: Icon(icon, size: 18, color: enabled ? _navy : _muted),
      ),
    );
  }

  Widget _roleRow(String role) {
    final count = _roleCounts[role] ?? 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: _rowDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              role,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.montserrat(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: _navy,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _stepButton(
            Icons.remove_rounded,
            count > 1,
            () => _changeCount(role, -1),
          ),
          SizedBox(
            width: 38,
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: GoogleFonts.montserrat(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _navy,
              ),
            ),
          ),
          _stepButton(
            Icons.add_rounded,
            count < _maxPerRole,
            () => _changeCount(role, 1),
          ),
          const SizedBox(width: 4),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _roleCounts.remove(role)),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: Icon(Icons.close_rounded, size: 20, color: _grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rolesField() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Autocomplete<String>(
          displayStringForOption: (String option) => option,
          optionsBuilder: (TextEditingValue value) {
            final q = value.text.trim().toLowerCase();
            if (q.isEmpty) return _availableRoles;
            return _availableRoles.where(
              (role) => role.toLowerCase().contains(q),
            );
          },
          onSelected: _toggleRole,
          fieldViewBuilder:
              (context, textController, focusNode, onFieldSubmitted) {
                _rolesCtrl = textController;
                _rolesFocus = focusNode;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: textController,
                      focusNode: focusNode,
                      cursorColor: _gold,
                      decoration: _decoration(
                        'Seleziona le figure richieste (es. Cameriere)',
                      ),
                      style: GoogleFonts.montserrat(fontSize: 13, color: _navy),
                    ),
                    if (_roleCounts.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      for (final role in _roleCounts.keys.toList())
                        _roleRow(role),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, top: 2),
                        child: Text(
                          'Totale persone: $_requiredWorkers',
                          style: GoogleFonts.montserrat(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _goldDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
          optionsViewBuilder: (context, onSelected, options) {
            return Align(
              alignment: Alignment.topLeft,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(14),
                color: Colors.white,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: 220,
                    maxWidth: constraints.maxWidth,
                  ),
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    itemCount: options.length,
                    itemBuilder: (context, i) {
                      final option = options.elementAt(i);
                      final isSelected = _roleCounts.containsKey(option);
                      return InkWell(
                        onTap: () => onSelected(option),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  option,
                                  style: GoogleFonts.montserrat(
                                    fontSize: 13,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: _navy,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_rounded,
                                  size: 20,
                                  color: _gold,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ───────────────────────── Livello e compenso ─────────────────────────

  Widget _choice({
    required int index,
    required bool selected,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: EdgeInsets.only(left: index == 0 ? 0 : 8),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? _gold : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? _gold : _border, width: 1.2),
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  style: GoogleFonts.montserrat(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _navy,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  subtitle,
                  style: GoogleFonts.montserrat(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected ? _navy : _grey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _amountCard() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focus.requestFocus(),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: _rowDecoration(),
        child: Row(
          children: [
            Icon(_payIcons[_pay], color: _gold, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _payLabels[_pay],
                maxLines: 2,
                style: GoogleFonts.montserrat(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 132,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: _goldSoft.withOpacity(0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _gold, width: 1.6),
              ),
              child: Row(
                children: [
                  Text(
                    '€',
                    style: GoogleFonts.montserrat(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _goldDark,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextField(
                      key: ValueKey(_pay),
                      controller: _amountCtrl,
                      focusNode: _focus,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      cursorColor: _gold,
                      style: GoogleFonts.montserrat(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                      decoration: InputDecoration(
                        hintText: '0',
                        hintStyle: GoogleFonts.montserrat(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _muted,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  if (_pay == 0)
                    Text(
                      '/h',
                      style: GoogleFonts.montserrat(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _goldDark,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Data e orario ─────────────────────────

  Widget _selector({
    required IconData icon,
    required String text,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: _rowDecoration(),
        child: Row(
          children: [
            Icon(icon, color: _gold, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.montserrat(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _navy,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, color: _navy),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Build ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        child: Column(
          children: [
            _logoHeader(),
            Transform.translate(
              offset: const Offset(0, -56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dettagli
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionHeader(
                            Icons.edit_note_rounded,
                            'Dettagli del job',
                          ),
                          const SizedBox(height: 16),
                          _label('Titolo del job'),
                          TextField(
                            controller: _titleCtrl,
                            cursorColor: _gold,
                            textCapitalization: TextCapitalization.sentences,
                            style: GoogleFonts.montserrat(
                              fontSize: 13,
                              color: _navy,
                            ),
                            decoration: _decoration(
                              'Es. Bartender per evento aziendale',
                            ),
                          ),
                          const SizedBox(height: 18),
                          _label('Descrizione'),
                          TextField(
                            controller: _descCtrl,
                            cursorColor: _gold,
                            maxLength: 500,
                            minLines: 4,
                            maxLines: 6,
                            textCapitalization: TextCapitalization.sentences,
                            style: GoogleFonts.montserrat(
                              fontSize: 13,
                              color: _navy,
                            ),
                            decoration: _decoration('Descrivi cosa cerchi'),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                '${_descCtrl.text.length}/500',
                                style: GoogleFonts.montserrat(
                                  fontSize: 12,
                                  color: _grey,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Luogo e figure
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionHeader(
                            Icons.place_outlined,
                            'Luogo e figure',
                          ),
                          const SizedBox(height: 16),
                          _label('Luogo del lavoro'),
                          _locationField(),
                          const SizedBox(height: 18),
                          _label('Figure richieste'),
                          _rolesField(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Livello e compenso
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionHeader(
                            Icons.payments_outlined,
                            'Livello e compenso',
                          ),
                          const SizedBox(height: 16),
                          _label('Livello professionista'),
                          Row(
                            children: [
                              for (var i = 0; i < _levels.length; i++)
                                _choice(
                                  index: i,
                                  selected: _level == i,
                                  title: _levels[i].$1,
                                  subtitle: _levels[i].$2,
                                  onTap: () => setState(() => _level = i),
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _label('Compenso'),
                          Row(
                            children: [
                              for (var i = 0; i < _payTypes.length; i++)
                                _choice(
                                  index: i,
                                  selected: _pay == i,
                                  title: _payTypes[i].$1,
                                  subtitle: _payTypes[i].$2,
                                  onTap: () => setState(() => _pay = i),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _amountCard(),
                          if (_pay == 0 && _amount > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 8, left: 4),
                              child: Text(
                                'Totale stimato: € $_total (${_fmtHours(_hours)} h)',
                                style: GoogleFonts.montserrat(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _goldDark,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Data e orario
                    _card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionHeader(
                            Icons.event_available_outlined,
                            'Quando',
                          ),
                          const SizedBox(height: 16),
                          _label('Data'),
                          _selector(
                            icon: Icons.calendar_today_outlined,
                            text: _fmtDate(_date),
                            onTap: _pickDate,
                          ),
                          const SizedBox(height: 18),
                          _label('Orario'),
                          _selector(
                            icon: Icons.access_time_rounded,
                            text: '${_fmtTime(_start)} - ${_fmtTime(_end)}',
                            onTap: _pickTime,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // CTA
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _publish,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          disabledBackgroundColor: _goldSoft,
                          foregroundColor: _navy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: _navy,
                                ),
                              )
                            : Text(
                                'Pubblica Job',
                                style: GoogleFonts.montserrat(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
