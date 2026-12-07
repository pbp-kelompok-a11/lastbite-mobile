import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/merchant_store_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/services/merchant_store_api.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

/// CookieRequest palsu yang mencatat setiap URL GET.
class _FakeRequest extends CookieRequest {
  _FakeRequest(this.responses);

  final Map<String, dynamic> responses;
  final List<Uri> requested = [];

  /// Permintaan terakhir ke daftar toko.
  Uri get lastListRequest =>
      requested.lastWhere((uri) => uri.path == '/api/merchant-stores/');

  @override
  Future<dynamic> get(String url) async {
    final uri = Uri.parse(url);
    requested.add(uri);
    return responses[uri.path];
  }
}

Map<String, dynamic> _storeJson() {
  return {
    'id': 1,
    'name': 'Roti Senja',
    'address': 'Jl. Margonda Raya No. 18, Beji, Depok',
    'opening_time': '10:00',
    'closing_time': '20:00',
    'is_open': true,
    'latitude': -6.37,
    'longitude': 106.83,
    'distance_km': 0.83,
    'rating': 4.8,
    'rating_count': 12,
  };
}

const _margonda = {
  'lat': -6.3701,
  'lng': 106.8323,
  'display_name':
      'Jalan Margonda Raya, Pondok Cina, Beji, Depok, Jawa Barat, 16424, Indonesia',
};

Future<SearchLocation> _fakeGps() async {
  return const SearchLocation(
    latitude: -6.2,
    longitude: 106.8,
    label: 'Lokasi saya',
  );
}

Future<SearchLocation> _deniedGps() async {
  throw const MerchantStoreApiException(
    'Izin lokasi ditolak. Kamu tetap bisa mengetik alamat.',
  );
}

Widget _app(CookieRequest request, Widget home) {
  return Provider<CookieRequest>.value(
    value: request,
    child: MaterialApp(home: home),
  );
}

void main() {
  test('nama tempat Nominatim dipersingkat', () {
    expect(
      shortPlaceName(_margonda['display_name']! as String, fallback: 'x'),
      'Jalan Margonda Raya, Pondok Cina, Beji',
    );
    expect(shortPlaceName('', fallback: 'Margonda'), 'Margonda');
  });

  testWidgets('awal pencarian memakai titik Kampus UI', (tester) async {
    final request = _FakeRequest({'/api/merchant-stores/': [_storeJson()]});
    await tester.pumpWidget(_app(request, const MerchantStorePage()));
    await tester.pumpAndSettle();

    expect(find.text('Lokasi pencarian · Kampus UI, Depok'), findsOneWidget);
    final query = request.lastListRequest.queryParameters;
    expect(query['lat'], '-6.3628');
    expect(query['lng'], '106.8272');
    expect(query.containsKey('radius'), isFalse);
  });

  testWidgets('pil radius dan Buka sekarang dikirim ke server',
      (tester) async {
    final request = _FakeRequest({'/api/merchant-stores/': [_storeJson()]});
    await tester.pumpWidget(_app(request, const MerchantStorePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('3 km'));
    await tester.pumpAndSettle();
    expect(request.lastListRequest.queryParameters['radius'], '3');

    await tester.tap(find.text('Buka sekarang'));
    await tester.pumpAndSettle();
    expect(request.lastListRequest.queryParameters['open'], '1');
    expect(request.lastListRequest.queryParameters['radius'], '3');

    await tester.tap(find.text('Semua jarak'));
    await tester.pumpAndSettle();
    expect(
      request.lastListRequest.queryParameters.containsKey('radius'),
      isFalse,
    );
  });

  testWidgets('tidak ada toko dalam radius menampilkan saran',
      (tester) async {
    final request = _FakeRequest({'/api/merchant-stores/': []});
    await tester.pumpWidget(_app(request, const MerchantStorePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('1 km'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tidak ada toko dalam radius 1 km. Coba perbesar radius.'),
      findsOneWidget,
    );
  });

  testWidgets('mengetik alamat mengganti lokasi pencarian', (tester) async {
    final request = _FakeRequest({
      '/api/merchant-stores/': [_storeJson()],
      '/api/merchant-stores/geocode/': _margonda,
    });
    await tester.pumpWidget(_app(request, const MerchantStorePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    expect(find.text('Ubah lokasi pencarian'), findsOneWidget);
    expect(find.text('Sekarang: Kampus UI, Depok'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Margonda Depok');
    await tester.tap(find.text('Cari alamat'));
    await tester.pumpAndSettle();

    final geocode = request.requested.lastWhere(
      (uri) => uri.path == '/api/merchant-stores/geocode/',
    );
    expect(geocode.queryParameters['q'], 'Margonda Depok');
    expect(find.text('Ubah lokasi pencarian'), findsNothing);
    expect(
      find.text('Lokasi pencarian · Jalan Margonda Raya, Pondok Cina, Beji'),
      findsOneWidget,
    );
    expect(request.lastListRequest.queryParameters['lat'], '-6.3701');
  });

  testWidgets('alamat tidak ditemukan menampilkan pesan server',
      (tester) async {
    final request = _FakeRequest({
      '/api/merchant-stores/': [_storeJson()],
      '/api/merchant-stores/geocode/': {
        'detail': 'Lokasi tidak ditemukan. Coba kata kunci yang lebih spesifik.',
      },
    });
    await tester.pumpWidget(_app(request, const MerchantStorePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'zzzz');
    await tester.tap(find.text('Cari alamat'));
    await tester.pumpAndSettle();

    expect(
      find.text('Lokasi tidak ditemukan. Coba kata kunci yang lebih spesifik.'),
      findsOneWidget,
    );
    expect(find.text('Ubah lokasi pencarian'), findsOneWidget);
  });

  testWidgets('alamat terlalu pendek tidak dikirim', (tester) async {
    final request = _FakeRequest({'/api/merchant-stores/': [_storeJson()]});
    await tester.pumpWidget(_app(request, const MerchantStorePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'ab');
    await tester.tap(find.text('Cari alamat'));
    await tester.pumpAndSettle();

    expect(find.text('Masukkan minimal 3 karakter.'), findsOneWidget);
    expect(
      request.requested.where((uri) => uri.path.endsWith('/geocode/')),
      isEmpty,
    );
  });

  testWidgets('GPS mengganti lokasi lalu bisa kembali ke Kampus UI',
      (tester) async {
    final request = _FakeRequest({'/api/merchant-stores/': [_storeJson()]});
    await tester.pumpWidget(
      _app(request, const MerchantStorePage(findLocation: _fakeGps)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    // Sudah di Kampus UI, jadi tombol kembali tidak perlu tampil.
    expect(find.text('Kembali ke Kampus UI'), findsNothing);

    await tester.tap(find.text('Pakai lokasi saya (GPS)'));
    await tester.pumpAndSettle();
    expect(find.text('Lokasi pencarian · Lokasi saya'), findsOneWidget);
    expect(request.lastListRequest.queryParameters['lat'], '-6.2');

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kembali ke Kampus UI'));
    await tester.pumpAndSettle();
    expect(find.text('Lokasi pencarian · Kampus UI, Depok'), findsOneWidget);
  });

  testWidgets('izin GPS ditolak menampilkan pesan', (tester) async {
    final request = _FakeRequest({'/api/merchant-stores/': [_storeJson()]});
    await tester.pumpWidget(
      _app(request, const MerchantStorePage(findLocation: _deniedGps)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pakai lokasi saya (GPS)'));
    await tester.pumpAndSettle();

    expect(
      find.text('Izin lokasi ditolak. Kamu tetap bisa mengetik alamat.'),
      findsOneWidget,
    );
    expect(find.text('Lokasi pencarian · Kampus UI, Depok'), findsOneWidget);
  });
}