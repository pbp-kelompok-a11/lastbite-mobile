import 'package:flutter/material.dart';

import '../services/device_location.dart';
import '../services/merchant_store_api.dart';
import 'merchant_styles.dart';

/// Membuka lembar "Ubah lokasi pencarian".
/// Mengembalikan lokasi baru, atau null jika ditutup tanpa memilih.
Future<SearchLocation?> showLocationSheet(
  BuildContext context, {
  required MerchantStoreApi api,
  required SearchLocation current,
  required LocationFinder findLocation,
}) {
  return showModalBottomSheet<SearchLocation>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: MerchantStyles.cream,
    builder: (_) => LocationSheet(
      api: api,
      current: current,
      findLocation: findLocation,
    ),
  );
}

/// Isi lembar lokasi: ketik alamat, pakai GPS, atau kembali ke Kampus UI.
class LocationSheet extends StatefulWidget {
  const LocationSheet({
    super.key,
    required this.api,
    required this.current,
    required this.findLocation,
  });

  final MerchantStoreApi api;
  final SearchLocation current;
  final LocationFinder findLocation;

  @override
  State<LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<LocationSheet> {
  final _addressController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _searchAddress() async {
    final address = _addressController.text.trim();
    if (address.length < 3) {
      setState(() {
        _error = 'Masukkan minimal 3 karakter.';
      });
      return;
    }
    await _pick(() => widget.api.geocode(address), 'Alamat gagal dicari.');
  }

  Future<void> _useDeviceLocation() {
    return _pick(widget.findLocation, 'Lokasi perangkat gagal dibaca.');
  }

  /// Menjalankan [find], lalu menutup lembar dengan hasilnya.
  Future<void> _pick(
    Future<SearchLocation> Function() find,
    String fallback,
  ) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final location = await find();
      if (!mounted) return;
      Navigator.of(context).pop(location);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is MerchantStoreApiException
            ? error.message
            : '$fallback Coba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final atKampus = widget.current.isSameAs(SearchLocation.kampusUi);
    return Padding(
      // Geser isi ke atas saat keyboard muncul.
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          MerchantStyles.horizontalPadding,
          0,
          MerchantStyles.horizontalPadding,
          24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ubah lokasi pencarian',
              style: MerchantStyles.heading.copyWith(fontSize: 26),
            ),
            const SizedBox(height: 4),
            Text(
              'Sekarang: ${widget.current.label}',
              style: MerchantStyles.body.copyWith(color: MerchantStyles.muted),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _addressController,
              enabled: !_busy,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchAddress(),
              style: MerchantStyles.body,
              decoration: InputDecoration(
                hintText: 'Ketik alamat, contoh: Margonda Depok',
                prefixIcon: const Icon(
                  Icons.edit_location_alt_outlined,
                  color: MerchantStyles.ink,
                ),
                filled: true,
                fillColor: Colors.white,
                isDense: true,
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
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _busy ? null : _searchAddress,
              style: FilledButton.styleFrom(
                backgroundColor: MerchantStyles.ink,
                foregroundColor: MerchantStyles.cream,
              ),
              child: const Text('Cari alamat'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _useDeviceLocation,
              style: OutlinedButton.styleFrom(
                foregroundColor: MerchantStyles.ink,
                side: const BorderSide(color: MerchantStyles.line),
              ),
              icon: const Icon(Icons.my_location, size: 18),
              label: const Text('Pakai lokasi saya (GPS)'),
            ),
            if (!atKampus)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(SearchLocation.kampusUi),
                style: TextButton.styleFrom(
                  foregroundColor: MerchantStyles.ink,
                ),
                child: const Text('Kembali ke Kampus UI'),
              ),
            if (_busy) ...[
              const SizedBox(height: 12),
              const Center(
                child: CircularProgressIndicator(color: MerchantStyles.ink),
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error,
                textAlign: TextAlign.center,
                style: MerchantStyles.body.copyWith(
                  color: MerchantStyles.closed,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}