import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'merchant_store_api.dart';

/// Fungsi pencari lokasi perangkat. Bisa diganti di test
/// supaya tidak memanggil GPS sungguhan.
typedef LocationFinder = Future<SearchLocation> Function();

Future<SearchLocation> findDeviceLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const MerchantStoreApiException(
      'Layanan lokasi di perangkat sedang mati. Nyalakan GPS lalu coba lagi.',
    );
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw const MerchantStoreApiException(
      'Izin lokasi ditolak. Kamu tetap bisa mengetik alamat.',
    );
  }
  if (permission == LocationPermission.deniedForever) {
    throw const MerchantStoreApiException(
      'Izin lokasi diblokir. Aktifkan lewat pengaturan aplikasi atau browser.',
    );
  }

  try {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return SearchLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      label: 'Lokasi saya',
    );
  } on TimeoutException {
    throw const MerchantStoreApiException(
      'Lokasi belum ditemukan. Coba di tempat terbuka atau ketik alamat.',
    );
  }
}