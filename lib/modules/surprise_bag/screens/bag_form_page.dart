import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_header.dart';
import '../../merchant_store/services/photo_picker.dart';
import '../models/bag_form_data.dart';
import '../models/catalog_filters.dart';
import '../models/surprise_bag.dart';
import '../services/surprise_bag_api.dart';
import '../widgets/bag_catalog_card.dart';
import '../widgets/bag_status.dart';
import '../widgets/bag_styles.dart';

/// Batas yang sama dengan model Django.
const _maxNameLength = 100;
const _maxStock = 2147483647;

/// Form Buat Surprise Bag (jika [bag] null) atau Edit Surprise Bag.
///
/// Saat edit, server hanya menerima foto, harga diskon, stok, jam pickup,
/// dan status tampil (sama dengan form edit di website). Nama, kategori,
/// deskripsi, dan harga normal ditampilkan tetapi tidak bisa diubah.
/// Saat berhasil, halaman ditutup dengan [BagSaveResult].
class BagFormPage extends StatefulWidget {
  const BagFormPage({super.key, this.bag, this.pickPhoto = pickStorePhoto});

  final SurpriseBag? bag;

  /// Pemilih foto dari galeri. Test mengganti ini dengan foto palsu.
  final PhotoPicker pickPhoto;

  @override
  State<BagFormPage> createState() => _BagFormPageState();
}

class _BagFormPageState extends State<BagFormPage> {
  final _formKey = GlobalKey<FormState>();

  /// Harga diskon dicek ulang sendiri saat harga normal berubah, tanpa
  /// menandai merah kolom lain yang belum disentuh.
  final _discountKey = GlobalKey<FormFieldState<String>>();
  late final SurpriseBagApi _api;

  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _originalPrice;
  late final TextEditingController _discountedPrice;
  late final TextEditingController _stock;
  late String _category;
  late TimeOfDay _pickupStart;
  late TimeOfDay _pickupEnd;
  late bool _isActive;

  /// Foto baru yang belum dikirim. null berarti foto tidak diubah.
  PickedPhoto? _photo;

  bool _saving = false;
  bool _dirty = false;
  String? _error;

  /// Pesan error per kolom dari server, contoh {'discounted_price': '...'}.
  Map<String, String> _fieldErrors = const {};

  bool get _isEdit => widget.bag != null;

  @override
  void initState() {
    super.initState();
    _api = SurpriseBagApi(context.read<CookieRequest>());
    final bag = widget.bag;
    _name = TextEditingController(text: bag?.name ?? '');
    _description = TextEditingController(text: bag?.description ?? '');
    _originalPrice = TextEditingController(
      text: bag == null ? '' : '${bag.originalPrice.round()}',
    );
    _discountedPrice = TextEditingController(
      text: bag == null ? '' : '${bag.discountedPrice.round()}',
    );
    _stock = TextEditingController(text: '${bag?.stock ?? 1}');
    _category = bag?.category.isNotEmpty == true ? bag!.category : 'mixed';
    _pickupStart =
        parseBagTime(bag?.pickupStart) ?? const TimeOfDay(hour: 18, minute: 0);
    _pickupEnd =
        parseBagTime(bag?.pickupEnd) ?? const TimeOfDay(hour: 20, minute: 0);
    _isActive = bag?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _originalPrice.dispose();
    _discountedPrice.dispose();
    _stock.dispose();
    super.dispose();
  }

  // ---------------- Isian ----------------

  /// Setiap perubahan menandai form "kotor" dan menghapus error server
  /// milik kolom itu (error klien dicek ulang oleh autovalidate).
  void _changed([String? serverKey]) {
    setState(() {
      _dirty = true;
      if (serverKey != null && _fieldErrors.containsKey(serverKey)) {
        _fieldErrors = {..._fieldErrors}..remove(serverKey);
      }
    });
  }

  Future<void> _pickTime({required bool start}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: start ? _pickupStart : _pickupEnd,
      helpText: start ? 'Pickup mulai' : 'Pickup selesai',
      builder: (context, child) => MediaQuery(
        // Format 24 jam seperti di website.
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _pickupStart = picked;
      } else {
        _pickupEnd = picked;
      }
      _dirty = true;
      _fieldErrors = {..._fieldErrors}
        ..remove('pickup_start')
        ..remove('pickup_end');
    });
  }

  Future<void> _choosePhoto() async {
    PickedPhoto? picked;
    String? error;
    try {
      picked = await widget.pickPhoto();
    } catch (_) {
      error = 'Foto gagal dibuka. Coba pilih foto lain.';
    }
    if (!mounted) return;
    if (picked == null && error == null) return; // Pengguna membatalkan.
    if (picked != null && picked.isTooLarge) {
      picked = null;
      error = 'Foto terlalu besar. Pilih foto lain (maksimal sekitar 1,8 MB).';
    }
    final chosen = picked;
    final message = error;
    setState(() {
      if (chosen != null) {
        _photo = chosen;
        _dirty = true;
      }
      final errors = {..._fieldErrors}..remove('photo');
      if (message != null) errors['photo'] = message;
      _fieldErrors = errors;
    });
  }

  // ---------------- Validasi klien ----------------

  int? _int(TextEditingController controller) =>
      int.tryParse(controller.text.trim());

  String? _validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) return 'Nama paket wajib diisi.';
    if (name.length < 3) return 'Nama paket minimal 3 karakter.';
    return null;
  }

  String? _validateDescription(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Ceritakan isi paket kira-kira apa saja.';
    if (text.length < 10) return 'Deskripsi minimal 10 karakter.';
    return null;
  }

  String? _validateOriginalPrice(String? value) {
    final price = int.tryParse((value ?? '').trim());
    if (price == null) return 'Harga normal wajib diisi.';
    if (price < 1000) return 'Harga normal minimal Rp1.000.';
    return null;
  }

  String? _validateDiscountedPrice(String? value) {
    final price = int.tryParse((value ?? '').trim());
    if (price == null) return 'Harga diskon wajib diisi.';
    if (price < 1) return 'Harga diskon harus lebih dari Rp0.';
    return validateDiscount(_originalValue, price);
  }

  String? _validateStock(String? value) {
    final stock = int.tryParse((value ?? '').trim());
    if (stock == null) return 'Stok wajib diisi.';
    if (stock < 0) return 'Stok tidak boleh negatif.';
    if (stock > _maxStock) return 'Stok terlalu besar.';
    return null;
  }

  /// Saat edit, harga normal tidak bisa diubah jadi diambil dari paket.
  int? get _originalValue =>
      _isEdit ? widget.bag!.originalPrice.round() : _int(_originalPrice);

  String? get _pickupError => validatePickupRange(
      formatBagTime(_pickupStart), formatBagTime(_pickupEnd));

  // ---------------- Simpan ----------------

  Future<void> _submit() async {
    if (_saving) return; // cegah kirim dua kali
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _fieldErrors = const {};
    });
    final fieldsValid = _formKey.currentState?.validate() ?? false;
    final pickupError = _pickupError;
    if (!fieldsValid || pickupError != null) {
      setState(() {
        if (pickupError != null) _fieldErrors = {'pickup_end': pickupError};
        _error = 'Periksa kembali isian yang ditandai merah.';
      });
      return;
    }

    final photo = _photo?.toDataUrl();
    final data = _isEdit
        ? BagFormData(
            discountedPrice: _int(_discountedPrice),
            stock: _int(_stock),
            pickupStart: formatBagTime(_pickupStart),
            pickupEnd: formatBagTime(_pickupEnd),
            isActive: _isActive,
            photoDataUrl: photo,
          )
        : BagFormData(
            name: _name.text,
            description: _description.text,
            category: _category,
            originalPrice: _int(_originalPrice),
            discountedPrice: _int(_discountedPrice),
            stock: _int(_stock),
            pickupStart: formatBagTime(_pickupStart),
            pickupEnd: formatBagTime(_pickupEnd),
            isActive: _isActive,
            photoDataUrl: photo,
          );

    setState(() => _saving = true);
    try {
      final result = _isEdit
          ? await _api.updateBag(widget.bag!.id, data)
          : await _api.createBag(data);
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (error is SurpriseBagFormException) {
          _fieldErrors = error.fieldErrors;
          _error = error.message;
        } else if (error is SurpriseBagApiException) {
          _error = error.message;
        } else {
          _error =
              'Surprise Bag gagal disimpan. Periksa koneksi lalu coba lagi.';
        }
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_error!)));
    }
  }

  /// Keluar saat isian belum disimpan butuh konfirmasi.
  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buang perubahan?'),
        content: const Text('Isian yang belum disimpan akan hilang.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Lanjut mengisi'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BagStyles.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  // ---------------- Tampilan ----------------

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _confirmLeave();
      },
      child: Scaffold(
        backgroundColor: BagStyles.cream,
        appBar: AppHeader(
          title: 'Surprise Bag',
          showAccount: false,
          enabled: !_saving,
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: BagStyles.maxWidth),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                // ListView: saat keyboard muncul, Scaffold mengecilkan body
                // dan isian tetap bisa digulir (tidak overflow).
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    BagStyles.horizontalPadding,
                    16,
                    BagStyles.horizontalPadding,
                    32,
                  ),
                  children: [
                    Text(
                      _isEdit ? 'Edit Surprise Bag' : 'Tambah Surprise Bag',
                      style: BagStyles.heading.copyWith(
                        fontSize: 34,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isEdit
                          ? 'Ubah harga diskon, stok, jam pickup, atau foto.'
                          : 'Paket surplus akan tampil di katalog untuk pembeli.',
                      style: BagStyles.body.copyWith(color: BagStyles.muted),
                    ),
                    const SizedBox(height: 16),
                    _PhotoField(
                      photo: _photo,
                      currentUrl: widget.bag?.imageUrl,
                      error: _fieldErrors['photo'],
                      onChoose: _saving ? null : _choosePhoto,
                      onUndo: _saving || _photo == null
                          ? null
                          : () => setState(() => _photo = null),
                    ),
                    const SizedBox(height: 16),
                    if (_isEdit)
                      _LockedInfo(bag: widget.bag!)
                    else ...[
                      _field(
                        key: const Key('form-name'),
                        controller: _name,
                        label: 'Nama paket',
                        hint: 'Contoh: Paket Roti Manis Sore',
                        serverKey: 'name',
                        maxLength: _maxNameLength,
                        validator: _validateName,
                      ),
                      _CategoryField(
                        value: _category,
                        error: _fieldErrors['category'],
                        onChanged: _saving
                            ? null
                            : (value) {
                                _category = value;
                                _changed('category');
                              },
                      ),
                      const SizedBox(height: 12),
                      _field(
                        key: const Key('form-description'),
                        controller: _description,
                        label: 'Deskripsi',
                        hint: 'Isi paket kira-kira apa saja?',
                        serverKey: 'description',
                        maxLines: 3,
                        validator: _validateDescription,
                      ),
                      _field(
                        key: const Key('form-original-price'),
                        controller: _originalPrice,
                        label: 'Harga normal (Rp)',
                        hint: '40000',
                        serverKey: 'original_price',
                        numeric: true,
                        validator: _validateOriginalPrice,
                        // Harga diskon ikut dicek ulang saat harga normal berubah.
                        onChanged: (_) {
                          _changed('original_price');
                          if (_discountedPrice.text.isNotEmpty) {
                            _discountKey.currentState?.validate();
                          }
                        },
                      ),
                    ],
                    _field(
                      key: _discountKey,
                      controller: _discountedPrice,
                      label: 'Harga diskon (Rp)',
                      hint: '20000',
                      serverKey: 'discounted_price',
                      numeric: true,
                      helper: _discountHint(),
                      validator: _validateDiscountedPrice,
                    ),
                    _field(
                      key: const Key('form-stock'),
                      controller: _stock,
                      label: 'Kuota stok',
                      hint: '5',
                      serverKey: 'stock',
                      numeric: true,
                      validator: _validateStock,
                    ),
                    _PickupFields(
                      start: _pickupStart,
                      end: _pickupEnd,
                      startError: _fieldErrors['pickup_start'],
                      endError: _fieldErrors['pickup_end'],
                      onPickStart:
                          _saving ? null : () => _pickTime(start: true),
                      onPickEnd: _saving ? null : () => _pickTime(start: false),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      key: const Key('form-active'),
                      contentPadding: EdgeInsets.zero,
                      value: _isActive,
                      activeTrackColor: BagStyles.green,
                      title: Text(
                        'Tampilkan di katalog',
                        style: BagStyles.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Matikan jika paket belum siap dijual.',
                        style: BagStyles.body.copyWith(
                          color: BagStyles.muted,
                          fontSize: 12,
                        ),
                      ),
                      onChanged: _saving
                          ? null
                          : (value) {
                              _isActive = value;
                              _changed('is_active');
                            },
                    ),
                    const SizedBox(height: 16),
                    if (error != null) ...[
                      Text(
                        error,
                        textAlign: TextAlign.center,
                        style: BagStyles.body.copyWith(
                          color: BagStyles.danger,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    FilledButton(
                      key: const Key('form-submit'),
                      onPressed: _saving ? null : _submit,
                      style: BagStyles.primaryButton,
                      child: _saving
                          ? const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Flexible(child: Text('Menyimpan...')),
                              ],
                            )
                          : Text(
                              _isEdit ? 'Simpan perubahan' : 'Tambah paket',
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// "Diskon 50% dari Rp40.000" agar merchant tahu sebelum menyimpan.
  String _discountHint() {
    final original = _originalValue;
    final discounted = _int(_discountedPrice);
    final base = 'Diskon harus 30–50% dari harga normal.';
    if (original == null || discounted == null || original <= 0) return base;
    return 'Diskon ${discountPercent(original, discounted)}% dari '
        '${formatRupiah(original)}. $base';
  }

  Widget _field({
    required Key key,
    required TextEditingController controller,
    required String label,
    required String hint,
    required String serverKey,
    String? helper,
    int maxLines = 1,
    int? maxLength,
    bool numeric = false,
    FormFieldValidator<String>? validator,
    ValueChanged<String>? onChanged,
  }) {
    final decoration = BagStyles.input(hint: hint);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: key,
        controller: controller,
        enabled: !_saving,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: numeric ? TextInputType.number : null,
        textInputAction:
            maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
        inputFormatters: numeric
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ]
            : null,
        validator: validator,
        onChanged: onChanged ?? (_) => _changed(serverKey),
        style: BagStyles.body.copyWith(fontSize: 14),
        decoration: decoration.copyWith(
          labelText: label,
          helperText: helper,
          helperMaxLines: 3,
          errorText: _fieldErrors[serverKey],
          errorMaxLines: 3,
          isDense: false,
        ),
      ),
    );
  }
}

/// Data yang tidak bisa diubah saat edit (sesuai aturan website).
class _LockedInfo extends StatelessWidget {
  const _LockedInfo({required this.bag});

  final SurpriseBag bag;

  @override
  Widget build(BuildContext context) {
    final muted = BagStyles.body.copyWith(color: BagStyles.muted, fontSize: 12);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BagStyles.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            bag.name,
            style: BagStyles.body.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${bag.categoryLabel} · Harga normal '
            '${formatRupiah(bag.originalPrice)}',
            style: muted,
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_outline, size: 16, color: BagStyles.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Nama, kategori, deskripsi, dan harga normal tidak bisa '
                  'diubah setelah paket dibuat.',
                  style: muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryField extends StatelessWidget {
  const _CategoryField({
    required this.value,
    required this.onChanged,
    this.error,
  });

  final String value;
  final ValueChanged<String>? onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final message = error;
    final change = onChanged;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kategori',
          style: BagStyles.body.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in BagOptions.fallback.categories)
              BagPill(
                label: '${choice.emoji} ${choice.label}',
                selected: choice.value == value,
                onTap: change == null ? null : () => change(choice.value),
              ),
          ],
        ),
        if (message != null) ...[
          const SizedBox(height: 4),
          Text(
            message,
            style: BagStyles.body.copyWith(
              color: BagStyles.danger,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}

class _PickupFields extends StatelessWidget {
  const _PickupFields({
    required this.start,
    required this.end,
    required this.onPickStart,
    required this.onPickEnd,
    this.startError,
    this.endError,
  });

  final TimeOfDay start;
  final TimeOfDay end;
  final VoidCallback? onPickStart;
  final VoidCallback? onPickEnd;
  final String? startError;
  final String? endError;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _TimeField(
            fieldKey: const Key('form-pickup-start'),
            label: 'Pickup mulai',
            value: start,
            error: startError,
            onTap: onPickStart,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TimeField(
            fieldKey: const Key('form-pickup-end'),
            label: 'Pickup selesai',
            value: end,
            error: endError,
            onTap: onPickEnd,
          ),
        ),
      ],
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.onTap,
    this.error,
  });

  final Key fieldKey;
  final String label;
  final TimeOfDay value;
  final VoidCallback? onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: fieldKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: BagStyles.input().copyWith(
          labelText: label,
          errorText: error,
          errorMaxLines: 3,
          isDense: false,
          suffixIcon: const Icon(Icons.schedule, color: BagStyles.ink),
        ),
        child: Text(
          formatBagTime(value).replaceAll(':', '.'),
          style: BagStyles.body.copyWith(fontSize: 15),
        ),
      ),
    );
  }
}

/// Pratinjau foto paket dan tombol "Pilih foto" / "Ganti foto".
class _PhotoField extends StatelessWidget {
  const _PhotoField({
    required this.photo,
    required this.currentUrl,
    required this.error,
    required this.onChoose,
    required this.onUndo,
  });

  /// Foto baru yang dipilih (belum dikirim).
  final PickedPhoto? photo;

  /// Foto yang sekarang tersimpan di server.
  final String? currentUrl;
  final String? error;
  final VoidCallback? onChoose;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final picked = photo;
    final url = currentUrl;
    final hasPhoto = picked != null || (url != null && url.isNotEmpty);
    final message = error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Foto paket (opsional)',
          style: BagStyles.body.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        picked == null
            ? BagPhoto(url: url, height: 160, radius: 17)
            : ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.memory(
                  picked.bytes,
                  width: double.infinity,
                  height: 160,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 160,
                    color: BagStyles.pill,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: BagStyles.ink,
                    ),
                  ),
                ),
              ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              onPressed: onChoose,
              style: OutlinedButton.styleFrom(
                foregroundColor: BagStyles.ink,
                side: const BorderSide(color: BagStyles.line),
              ),
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: Text(hasPhoto ? 'Ganti foto' : 'Pilih foto'),
            ),
            if (picked != null)
              TextButton(
                onPressed: onUndo,
                style: TextButton.styleFrom(foregroundColor: BagStyles.ink),
                child: const Text('Batalkan foto baru'),
              ),
          ],
        ),
        Text(
          picked == null
              ? 'JPG, PNG, atau WEBP. Foto dikecilkan otomatis sebelum dikirim.'
              : 'Foto baru tersimpan setelah kamu menekan tombol simpan.',
          style: BagStyles.body.copyWith(color: BagStyles.muted, fontSize: 12),
        ),
        if (message != null) ...[
          const SizedBox(height: 4),
          Text(
            message,
            style: BagStyles.body.copyWith(
              color: BagStyles.danger,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}

/// "18:00" -> TimeOfDay(18, 0). null jika formatnya salah.
TimeOfDay? parseBagTime(String? value) {
  final parts = (value ?? '').split(':');
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

/// TimeOfDay(9, 5) -> "09:05" (format yang diterima Django).
String formatBagTime(TimeOfDay time) {
  final hour = time.hour.toString().padLeft(2, '0');
  final minute = time.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
