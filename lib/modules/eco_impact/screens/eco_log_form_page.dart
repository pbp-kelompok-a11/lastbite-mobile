import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../models/impact_log.dart';
import '../services/eco_impact_service.dart';
import '../widgets/eco_impact_theme.dart';

/// Halaman formulir untuk menambah catatan manual baru atau mengubah catatan lama.
class EcoLogFormPage extends StatefulWidget {
  final ImpactLog? existingLog;

  const EcoLogFormPage({super.key, this.existingLog});

  @override
  State<EcoLogFormPage> createState() => _EcoLogFormPageState();
}

class _EcoLogFormPageState extends State<EcoLogFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _foodNameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _originalPriceController;
  late final TextEditingController _discountedPriceController;
  late final TextEditingController _notesController;

  bool _isSubmitting = false;

  bool get _isEdit => widget.existingLog != null;

  @override
  void initState() {
    super.initState();
    final log = widget.existingLog;
    _foodNameController = TextEditingController(text: log?.foodName ?? '');
    _quantityController =
        TextEditingController(text: (log?.quantity ?? 1).toString());
    _originalPriceController = TextEditingController(
      text: log != null ? log.originalPrice.toStringAsFixed(0) : '',
    );
    _discountedPriceController = TextEditingController(
      text: log != null ? log.discountedPrice.toStringAsFixed(0) : '',
    );
    _notesController = TextEditingController(text: log?.notes ?? '');
  }

  @override
  void dispose() {
    _foodNameController.dispose();
    _quantityController.dispose();
    _originalPriceController.dispose();
    _discountedPriceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  /// Memvalidasi form lalu mengirim payload ke endpoint create/edit DRF.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final int quantity = int.parse(_quantityController.text.trim());
    final double originalPrice =
        double.parse(_originalPriceController.text.trim());
    final double discountedPrice =
        double.parse(_discountedPriceController.text.trim());

    setState(() => _isSubmitting = true);
    try {
      final request = context.read<CookieRequest>();
      final service = EcoImpactService(request);

      final ImpactLog savedLog = _isEdit
          ? await service.editLog(
              id: widget.existingLog!.id,
              foodName: _foodNameController.text,
              quantity: quantity,
              originalPrice: originalPrice,
              discountedPrice: discountedPrice,
              notes: _notesController.text,
            )
          : await service.createLog(
              foodName: _foodNameController.text,
              quantity: quantity,
              originalPrice: originalPrice,
              discountedPrice: discountedPrice,
              notes: _notesController.text,
            );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Perubahan catatan berhasil disimpan.'
                : 'Catatan penyelamatan berhasil ditambahkan.',
          ),
        ),
      );
      Navigator.pop(context, savedLog);
    } on EcoImpactException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Terjadi kesalahan saat menyimpan data.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String title = _isEdit ? 'Edit catatan' : 'Tambah catatan';
    final String subtitle = _isEdit
        ? '${widget.existingLog!.foodName} · ${widget.existingLog!.formattedDate}'
        : 'Catat makanan yang kamu selamatkan di luar LastBite.';

    return Scaffold(
      backgroundColor: EcoImpactTheme.pageBackground,
      appBar: AppBar(
        backgroundColor: EcoImpactTheme.pageBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: EcoImpactTheme.textPrimary,
          ),
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
        ),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: EcoImpactTheme.softGreen,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Text(
            'Eco Impact',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: EcoImpactTheme.primaryGreen,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Text(title, style: EcoImpactTheme.displayTitle),
              const SizedBox(height: 4),
              Text(subtitle, style: EcoImpactTheme.bodyMuted),
              const SizedBox(height: 20),
              TextFormField(
                controller: _foodNameController,
                decoration: AppTheme.input(
                  label: 'Nama makanan',
                  hint: 'Contoh: Roti rapat kampus',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Nama makanan wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _quantityController,
                keyboardType: TextInputType.number,
                decoration: AppTheme.input(
                  label: 'Jumlah porsi',
                  hint: 'Minimal 1',
                ),
                validator: (val) {
                  final parsed = int.tryParse((val ?? '').trim());
                  if (parsed == null || parsed < 1) {
                    return 'Jumlah porsi minimal 1.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _originalPriceController,
                      keyboardType: TextInputType.number,
                      decoration: AppTheme.input(
                        label: 'Harga normal (Rp)',
                        hint: '15000',
                      ),
                      validator: (val) {
                        final parsed = double.tryParse((val ?? '').trim());
                        if (parsed == null || parsed < 0) {
                          return 'Harga tidak valid.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _discountedPriceController,
                      keyboardType: TextInputType.number,
                      decoration: AppTheme.input(
                        label: 'Harga dibayar (Rp)',
                        hint: '5000',
                      ),
                      validator: (val) {
                        final parsed = double.tryParse((val ?? '').trim());
                        if (parsed == null || parsed < 0) {
                          return 'Harga tidak valid.';
                        }
                        final orig = double.tryParse(
                          _originalPriceController.text.trim(),
                        );
                        if (orig != null && parsed > orig) {
                          return 'Melebihi harga normal.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notesController,
                maxLines: 3,
                decoration: AppTheme.input(
                  label: 'Catatan - opsional',
                  hint: 'Contoh: Roti sisa rapat kampus',
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: EcoImpactTheme.cardDecoration(
                  color: EcoImpactTheme.softGreen,
                  borderColor: EcoImpactTheme.softGreenBorder,
                ),
                child: Text(
                  'Dampak dan penghematan dihitung berdasarkan jumlah dan selisih harga.',
                  style: EcoImpactTheme.bodyMuted.copyWith(
                    color: EcoImpactTheme.primaryGreen,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: EcoImpactTheme.primaryGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isEdit ? 'Simpan perubahan' : 'Simpan catatan',
                          style: const TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}