import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:r8ed/services/job_service.dart';

class CreateServiceCard extends StatefulWidget {
  final String? cardId;
  final Map<String, dynamic>? initialData;

  const CreateServiceCard({
    super.key,
    this.cardId,
    this.initialData,
  });

  @override
  State<CreateServiceCard> createState() => _CreateServiceCardState();
}

class _CreateServiceCardState extends State<CreateServiceCard> {
  static const _bg = Color(0xFFF4F5F8);
  static const _navy = Color(0xFF0B1A3A);
  static const _gold = Color(0xFFE6B84E);
  static const _grey = Color(0xFF7A8499);
  static const _chip = Color(0xFFF0F1F5);

  static const _levels = ['Entry', 'Pro', 'Elite'];
  static const _rates = ['Orario', 'Prestazione', 'Budget'];

  final _amountCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _portfolioCtrl = TextEditingController();
  List<String> _jobs = [];
  bool _loadingRoles = true;
  String? _job;
  String _level = 'Entry';
  String _rate = 'Orario';
  bool _saving = false;

  bool get _isEditing => widget.cardId != null;

  @override
  void initState() {
    super.initState();
    _loadRoles();
    final data = widget.initialData;
    if (data == null) return;
    _job = data['name']?.toString();
    _level = data['level']?.toString() ?? _level;
    _rate = data['rate_type']?.toString() ?? _rate;
    _amountCtrl.text = data['amount']?.toString() ?? '';
    _descriptionCtrl.text = data['description']?.toString() ?? '';
    _portfolioCtrl.text = data['portfolio_url']?.toString() ?? '';
  }

  Future<void> _loadRoles() async {
    try {
      final roles = await JobService.fetchAvailableRoles();
      if (!mounted) return;
      setState(() {
        _jobs = List<String>.from(roles);
        _loadingRoles = false;
      });
    } catch (e) {
      debugPrint('errore caricamento roles: $e');
      if (!mounted) return;
      setState(() => _loadingRoles = false);
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descriptionCtrl.dispose();
    _portfolioCtrl.dispose();
    super.dispose();
  }

  List<String> get _jobOptions {
    final list = List<String>.from(_jobs);
    final current = _job;
    if (current != null && !list.contains(current)) list.add(current);
    return list;
  }

  String get _amountHint {
    switch (_rate) {
      case 'Prestazione':
        return 'Inserisci la tua tariffa a prestazione.';
      case 'Budget':
        return 'Inserisci il tuo budget.';
      default:
        return 'Inserisci la tua tariffa oraria.';
    }
  }

  String get _amountSuffix {
    switch (_rate) {
      case 'Prestazione':
        return '/ prestazione';
      case 'Budget':
        return 'totale';
      default:
        return '/ h';
    }
  }

  Future<void> _submit() async {
    final amount =
    double.tryParse(_amountCtrl.text.trim().replaceAll(',', '.'));
    if (_job == null || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Compila tipo di lavoro e importo')),
      );
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _saving = true);
    try {
      final payload = {
        'worker_id': uid,
        'name': _job,
        'level': _level,
        'rate_type': _rate,
        'amount': amount,
        'description': _descriptionCtrl.text.trim(),
        'portfolio_url': _portfolioCtrl.text.trim(),
        'active': widget.initialData?['active'] != false,
        if (!_isEditing) 'created_at': FieldValue.serverTimestamp(),
      };
      final cards = FirebaseFirestore.instance.collection('service_cards');
      if (_isEditing) {
        await cards.doc(widget.cardId).update(payload);
      } else {
        await cards.add(payload);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore: $e')),
        );
      }
    }
  }

  Widget _label(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.montserrat(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: GoogleFonts.montserrat(fontSize: 12, color: _grey),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _choiceRow({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onChanged,
    required Color selectedColor,
    required Color selectedTextColor,
  }) {
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(options[i]),
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: options[i] == selected ? selectedColor : _chip,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  options[i],
                  style: GoogleFonts.montserrat(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: options[i] == selected ? selectedTextColor : _navy,
                  ),
                ),
              ),
            ),
          ),
          if (i < options.length - 1) const SizedBox(width: 10),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _navy,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left_rounded,
                        color: Colors.white, size: 30),
                  ),
                  Expanded(
                    child: Text(
                      _isEditing ? 'Modifica Service Card' : 'Crea Service Card',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  24,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Tipo di lavoro',
                        'Seleziona la professione che vuoi offrire.'),
                    Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE3E6EE)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: _job,
                          hint: Text(
                            _loadingRoles ? 'Caricamento...' : 'Seleziona',
                            style: GoogleFonts.montserrat(
                                fontSize: 15, color: _grey),
                          ),
                          icon: const Icon(Icons.keyboard_arrow_down_rounded,
                              color: _navy),
                          items: _jobOptions
                              .map(
                                (j) => DropdownMenuItem(
                              value: j,
                              child: Text(
                                j,
                                style: GoogleFonts.montserrat(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: _navy,
                                ),
                              ),
                            ),
                          )
                              .toList(),
                          onChanged: (v) => setState(() => _job = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _label('Livello di esperienza', 'Scegli il tuo livello.'),
                    _choiceRow(
                      options: _levels,
                      selected: _level,
                      onChanged: (v) => setState(() => _level = v),
                      selectedColor: _gold,
                      selectedTextColor: _navy,
                    ),
                    const SizedBox(height: 24),
                    _label('Tipo di tariffa', 'Come vuoi essere retribuito?'),
                    _choiceRow(
                      options: _rates,
                      selected: _rate,
                      onChanged: (v) => setState(() => _rate = v),
                      selectedColor: _navy,
                      selectedTextColor: Colors.white,
                    ),
                    const SizedBox(height: 24),
                    _label('Importo', _amountHint),
                    Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE3E6EE)),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '€',
                            style: GoogleFonts.montserrat(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _gold,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _amountCtrl,
                              keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.,]')),
                              ],
                              style: GoogleFonts.montserrat(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _navy,
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                hintText: '0',
                              ),
                            ),
                          ),
                          Text(
                            _amountSuffix,
                            style: GoogleFonts.montserrat(
                                fontSize: 14, color: _grey),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    _label(
                      'Presentazione',
                      'Descrivi brevemente la tua esperienza in questo ruolo.',
                    ),
                    TextField(
                      controller: _descriptionCtrl,
                      maxLength: 500,
                      maxLines: 4,
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        color: _navy,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Esperienza, specializzazioni e punti di forza',
                        hintStyle: GoogleFonts.montserrat(
                          fontSize: 13,
                          color: _grey,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE3E6EE)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE3E6EE)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _label(
                      'Portfolio online',
                      'Aggiungi un link facoltativo a lavori o referenze.',
                    ),
                    TextField(
                      controller: _portfolioCtrl,
                      keyboardType: TextInputType.url,
                      style: GoogleFonts.montserrat(
                        fontSize: 14,
                        color: _navy,
                      ),
                      decoration: InputDecoration(
                        hintText: 'https://...',
                        hintStyle: GoogleFonts.montserrat(
                          fontSize: 13,
                          color: _grey,
                        ),
                        prefixIcon: const Icon(Icons.link_rounded, color: _gold),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE3E6EE)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE3E6EE)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: _navy,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: _navy),
                        )
                            : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isEditing ? 'Salva modifiche' : 'Continua',
                              style: GoogleFonts.montserrat(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 20),
                          ],
                        ),
                      ),
                    ),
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