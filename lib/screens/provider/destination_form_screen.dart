import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../models/destination_category.dart';
import '../../providers/auth_provider.dart';
import '../../services/destination_service.dart';
import '../../utils/validators.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/destination_image.dart';

class DestinationFormScreen extends StatefulWidget {
  const DestinationFormScreen({super.key});

  @override
  State<DestinationFormScreen> createState() => _DestinationFormScreenState();
}

class _DestinationFormScreenState extends State<DestinationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = DestinationService();

  final _nameCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _imageCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();

  Destination? _editing; // null = creating
  String? _category;
  bool _initialized = false;
  bool _loading = false;
  String? _error;

  bool get _isEdit => _editing != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Destination) {
      final d = args;
      _editing = d;
      _nameCtrl.text = d.name;
      _countryCtrl.text = d.country;
      _costCtrl.text = _fmt(d.estimatedCost);
      _imageCtrl.text = d.imageUrl;
      _descCtrl.text = d.description;
      _latCtrl.text = _fmt(d.latitude);
      _lngCtrl.text = _fmt(d.longitude);
      _category = DestinationCategory.tryParse(d.category)?.value;
    }
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  @override
  void dispose() {
    for (final c in [
      _nameCtrl, _countryCtrl, _costCtrl, _imageCtrl, _descCtrl, _latCtrl, _lngCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final providerId = context.read<AuthProvider>().user?.uid;
    if (providerId == null) {
      setState(() => _error = 'You are signed out. Please sign in again.');
      return;
    }

    final draft = Destination(
      name: _nameCtrl.text.trim(),
      country: _countryCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      imageUrl: _imageCtrl.text.trim(),
      category: _category!,
      estimatedCost: Validators.parseDecimal(_costCtrl.text)!,
      latitude: Validators.parseDecimal(_latCtrl.text)!,
      longitude: Validators.parseDecimal(_lngCtrl.text)!,
    );

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_isEdit) {
        await _service.update(_editing!.id, draft);
      } else {
        await _service.create(providerId: providerId, draft: draft);
      }
      if (!mounted) return;
      Navigator.pop(context, _isEdit ? 'updated' : 'created');
    } on DestinationFailure catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.message; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final imageOk = Validators.imageUrl(_imageCtrl.text) == null;

    return PopScope(
      canPop: !_loading, // don't leave while saving
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit destination' : 'Add destination'),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AuthTextField(
                    controller: _nameCtrl,
                    label: 'Destination name',
                    icon: Icons.place_outlined,
                    validator: (v) => Validators.textLength(v, min: 2, max: 80),
                    enabled: !_loading,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  AuthTextField(
                    controller: _countryCtrl,
                    label: 'Country',
                    icon: Icons.flag_outlined,
                    validator: (v) => Validators.textLength(v, min: 2, max: 60),
                    enabled: !_loading,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _category,
                    decoration: AuthTextField.decoration(
                      context,
                      label: 'Category',
                      icon: Icons.category_outlined,
                    ),
                    items: [
                      for (final c in DestinationCategory.values)
                        DropdownMenuItem(value: c.value, child: Text(c.label)),
                    ],
                    onChanged:
                    _loading ? null : (v) => setState(() => _category = v),
                    validator: (v) => v == null ? 'Please choose a category.' : null,
                  ),
                  const SizedBox(height: 16),
                  AuthTextField(
                    controller: _costCtrl,
                    label: 'Estimated cost per person (USD)',
                    icon: Icons.attach_money_rounded,
                    validator: Validators.cost,
                    enabled: !_loading,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 16),
                  AuthTextField(
                    controller: _imageCtrl,
                    label: 'Image link (https://…)',
                    icon: Icons.image_outlined,
                    validator: Validators.imageUrl,
                    enabled: !_loading,
                    keyboardType: TextInputType.url,
                    onChanged: (_) => setState(() {}), // refresh the preview
                    helperText:
                    'Paste a direct link to a photo, for example "Copy image address" on Unsplash.',
                  ),
                  if (imageOk) ...[
                    const SizedBox(height: 12),
                    DestinationImage(
                      url: _imageCtrl.text.trim(),
                      width: double.infinity,
                      height: 180,
                      radius: 20,
                    ),
                  ],
                  const SizedBox(height: 16),
                  AuthTextField(
                    controller: _descCtrl,
                    label: 'Description',
                    icon: Icons.notes_rounded,
                    validator: (v) => Validators.textLength(v, min: 20, max: 2000),
                    enabled: !_loading,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    textCapitalization: TextCapitalization.sentences,
                    maxLines: 6,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Location (used to show the weather)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tip: on Google Maps, press and hold on the place; the coordinates appear at the top of the card.',
                    style: TextStyle(
                        fontSize: 12, height: 1.4, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AuthTextField(
                          controller: _latCtrl,
                          label: 'Latitude',
                          icon: Icons.explore_outlined,
                          validator: Validators.latitude,
                          enabled: !_loading,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true, signed: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AuthTextField(
                          controller: _lngCtrl,
                          label: 'Longitude',
                          icon: Icons.explore_outlined,
                          validator: Validators.longitude,
                          enabled: !_loading,
                          textInputAction: TextInputAction.done,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true, signed: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (_error != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline, color: scheme.error),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(_error!,
                                style: TextStyle(color: scheme.onErrorContainer)),
                          ),
                        ],
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _loading ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                      child: _loading
                          ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                          : Text(
                        _isEdit ? 'Save changes' : 'Create destination',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}