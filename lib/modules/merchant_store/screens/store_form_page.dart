import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/merchant_store.dart';
import '../models/store_form_data.dart';
import '../services/merchant_store_api.dart';
import '../widgets/merchant_app_bar.dart';
import '../widgets/merchant_styles.dart';

/// Form Buat toko (jika [store] null) atau Edit toko.
/// Saat berhasil, halaman ditutup dengan [StoreSaveResult].
class StoreFormPage extends StatefulWidget {
  const StoreFormPage({super.key, this.store});

  final MerchantStore? store;

  @override
  State<StoreFormPage> createState() => _StoreFormPageState();
}

class _StoreFormPageState extends State<StoreFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final MerchantStoreApi _api;
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late TimeOfDay _opening;
  late TimeOfDay _closing;

  bool _saving = false;
  String? _error;

  /// Pesan error per kolom dari server, contoh {'phone': '...'}.
  Map<String, String> _fieldErrors = const {};

  bool get _isEdit => widget.store != null;

  @override
  void initState() {
    super.initState();
    _api = MerchantStoreApi(context.read<CookieRequest>());
    final store = widget.store;
    _name = TextEditingController(text: store?.name ?? '');
    _description = TextEditingController(text: store?.description ?? '');
    _address = TextEditingController(text: store?.address ?? '');
    _phone = TextEditingController(text: store?.phone ?? '');
    _email = TextEditingController(text: store?.businessEmail ?? '');
    _opening = parseStoreTime(store?.openingTime) ??
        const TimeOfDay(hour: 10, minute: 0);
    _closing = parseStoreTime(store?.closingTime) ??
        const TimeOfDay(hour: 20, minute: 0);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool opening}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: opening ? _opening : _closing,
      helpText: opening ? 'Pilih jam buka' : 'Pilih jam tutup',
      builder: (context, child) => MediaQuery(
        // Pakai format 24 jam seperti di website.
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (opening) {
        _opening = picked;
      } else {
        _closing = picked;
      }
      _fieldErrors = const {};
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_opening == _closing) {
      setState(() {
        _fieldErrors = const {
          'closing_time': 'Jam tutup tidak boleh sama dengan jam buka.',
        };
      });
      return;
    }

    final data = StoreFormData(
      name: _name.text.trim(),
      description: _description.text.trim(),
      address: _address.text.trim(),
      phone: _phone.text.trim(),
      businessEmail: _email.text.trim(),
      openingTime: formatStoreTime(_opening),
      closingTime: formatStoreTime(_closing),
    );

    setState(() {
      _saving = true;
    });
    try {
      final result = _isEdit
          ? await _api.updateStore(data)
          : await _api.createStore(data);
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (error is MerchantStoreFormException) {
          _fieldErrors = error.fieldErrors;
          _error = error.message;
        } else if (error is MerchantStoreApiException) {
          _error = error.message;
        } else {
          _error = 'Toko gagal disimpan. Periksa koneksi lalu coba lagi.';
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      backgroundColor: MerchantStyles.cream,
      appBar: buildMerchantAppBar(context, showMenu: false),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: MerchantStyles.maxWidth),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  MerchantStyles.horizontalPadding,
                  16,
                  MerchantStyles.horizontalPadding,
                  32,
                ),
                children: [
                  Text(
                    _isEdit ? 'Edit profil toko' : 'Buat profil toko',
                    style: MerchantStyles.heading.copyWith(
                      fontSize: 34,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Data ini tampil di direktori, peta, dan detail toko.',
                    style: MerchantStyles.body.copyWith(
                      color: MerchantStyles.muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _field(
                    controller: _name,
                    label: 'Nama toko',
                    hint: 'Contoh: Bakers Corner UI',
                    serverKey: 'name',
                    validator: (value) => (value ?? '').trim().length < 3
                        ? 'Nama toko minimal 3 karakter.'
                        : null,
                  ),
                  _field(
                    controller: _description,
                    label: 'Deskripsi (opsional)',
                    hint: 'Ceritakan singkat tentang tokomu',
                    serverKey: 'description',
                    maxLines: 3,
                  ),
                  _field(
                    controller: _address,
                    label: 'Alamat',
                    hint: 'Contoh: Jl. Margonda Raya No. 100, Pondok Cina, Depok',
                    helper:
                        'Tulis selengkap mungkin. Titik peta dicari otomatis dari alamat ini.',
                    serverKey: 'address',
                    maxLines: 2,
                    validator: (value) => (value ?? '').trim().length < 10
                        ? 'Alamat terlalu pendek. Tulis alamat selengkap mungkin.'
                        : null,
                  ),
                  _field(
                    controller: _phone,
                    label: 'Nomor telepon',
                    hint: '081234567890',
                    serverKey: 'phone',
                    keyboardType: TextInputType.phone,
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? 'Nomor telepon wajib diisi.'
                        : null,
                  ),
                  _field(
                    controller: _email,
                    label: 'Email bisnis (opsional)',
                    hint: 'toko@contoh.com',
                    serverKey: 'business_email',
                    keyboardType: TextInputType.emailAddress,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _TimeField(
                          label: 'Jam buka',
                          value: _opening,
                          error: _fieldErrors['opening_time'],
                          onTap: _saving ? null : () => _pickTime(opening: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TimeField(
                          label: 'Jam tutup',
                          value: _closing,
                          error: _fieldErrors['closing_time'],
                          onTap:
                              _saving ? null : () => _pickTime(opening: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (error != null) ...[
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: MerchantStyles.body.copyWith(
                        color: MerchantStyles.closed,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: MerchantStyles.ink,
                      foregroundColor: MerchantStyles.cream,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(
                      _saving
                          ? 'Menyimpan...'
                          : _isEdit
                              ? 'Simpan perubahan'
                              : 'Buat toko',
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

  Widget _field({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String serverKey,
    String? helper,
    int maxLines = 1,
    TextInputType? keyboardType,
    FormFieldValidator<String>? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        enabled: !_saving,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
        style: MerchantStyles.body,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: helper,
          helperMaxLines: 2,
          errorText: _fieldErrors[serverKey],
          errorMaxLines: 3,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: MerchantStyles.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: MerchantStyles.line),
          ),
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onTap,
    this.error,
  });

  final String label;
  final TimeOfDay value;
  final VoidCallback? onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          errorMaxLines: 3,
          filled: true,
          fillColor: Colors.white,
          suffixIcon: const Icon(Icons.schedule, color: MerchantStyles.ink),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: MerchantStyles.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: MerchantStyles.line),
          ),
        ),
        child: Text(
          MerchantFormat.time(formatStoreTime(value)),
          style: MerchantStyles.body.copyWith(fontSize: 15),
        ),
      ),
    );
  }
}

/// "10:00" -> TimeOfDay(10, 0). Mengembalikan null jika formatnya salah.
TimeOfDay? parseStoreTime(String? value) {
  final parts = (value ?? '').split(':');
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

/// TimeOfDay(9, 5) -> "09:05" (format yang diterima Django).
String formatStoreTime(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}