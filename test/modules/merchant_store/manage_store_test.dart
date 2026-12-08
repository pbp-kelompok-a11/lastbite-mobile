import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/merchant_store/models/merchant_store.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/manage_store_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/merchant_store_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/store_form_page.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/surprise_bag_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

const _myPath = '/api/merchant-stores/my/';

/// CookieRequest palsu untuk akun merchant.
/// [onPost] dipanggil setelah POST supaya test bisa mengubah
/// respons GET berikutnya (misalnya toko baru sudah dibuat).
class _FakeRequest extends CookieRequest {
  _FakeRequest({
    required this.getResponses,
    this.postResponses = const {},
    this.onPost,
    String role = 'merchant',
  }) {
    loggedIn = true;
    jsonData = {'username': 'penjual', 'role': role};
  }

  final Map<String, dynamic> getResponses;
  final Map<String, dynamic> postResponses;
  final void Function(String path)? onPost;
  final List<String> posted = [];
  final List<Map<String, dynamic>> bodies = [];

  @override
  Future<dynamic> get(String url) async => getResponses[Uri.parse(url).path];

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    final path = Uri.parse(url).path;
    posted.add(path);
    bodies.add(Map<String, dynamic>.from(jsonDecode(data as String) as Map));
    onPost?.call(path);
    return postResponses[path];
  }
}

Map<String, dynamic> _myStore({bool active = true}) {
  return {
    'id': 7,
    'name': 'Roti Senja',
    'description': 'Bakery di Beji',
    'address': 'Jl. Margonda Raya No. 18, Beji, Depok',
    'phone': '081200001024',
    'business_email': 'roti@example.com',
    'opening_time': '10:00',
    'closing_time': '20:00',
    'is_open': true,
    'is_active': active,
    'latitude': -6.37,
    'longitude': 106.83,
    'bag_count': 2,
    'is_owner': true,
  };
}

Widget _app(CookieRequest request, Widget home) {
  return Provider<CookieRequest>.value(
    value: request,
    child: MaterialApp(home: home),
  );
}

/// Layar tinggi supaya semua isi halaman langsung terlihat.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(2400, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  test('format jam toko', () {
    expect(parseStoreTime('09:05'), const TimeOfDay(hour: 9, minute: 5));
    expect(parseStoreTime('salah'), isNull);
    expect(parseStoreTime(null), isNull);
    expect(formatStoreTime(const TimeOfDay(hour: 9, minute: 5)), '09:05');
  });

  testWidgets('merchant melihat tautan Kelola toko di direktori',
      (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      getResponses: {
        '/api/merchant-stores/': [_myStore()],
        _myPath: {'store': _myStore()},
      },
    );
    await tester.pumpWidget(_app(request, const MerchantStorePage()));
    await tester.pumpAndSettle();

    expect(find.text('Buka Wishlist'), findsNothing);
    await tester.tap(find.text('Kelola toko'));
    await tester.pumpAndSettle();

    expect(find.byType(ManageStorePage), findsOneWidget);
    expect(find.text('Aktif · tampil di direktori'), findsOneWidget);
  });

  testWidgets('customer tidak melihat tautan Kelola toko', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      role: 'customer',
      getResponses: {'/api/merchant-stores/': [_myStore()]},
    );
    await tester.pumpWidget(_app(request, const MerchantStorePage()));
    await tester.pumpAndSettle();

    expect(find.text('Kelola toko'), findsNothing);
    expect(find.text('Buka Wishlist'), findsOneWidget);
  });

  testWidgets('merchant tanpa toko membuat profil toko', (tester) async {
    _useTallScreen(tester);
    final getResponses = <String, dynamic>{
      _myPath: {'store': null},
    };
    final request = _FakeRequest(
      getResponses: getResponses,
      postResponses: {
        _myPath: {
          'store': _myStore(),
          'message': 'Profil toko berhasil dibuat.',
          'warning': null,
        },
      },
      onPost: (_) => getResponses[_myPath] = {'store': _myStore()},
    );
    await tester.pumpWidget(_app(request, const ManageStorePage()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Kamu belum punya profil toko'), findsOneWidget);
    await tester.tap(find.text('Buat profil toko'));
    await tester.pumpAndSettle();
    expect(find.byType(StoreFormPage), findsOneWidget);

    await tester.enterText(_field('Nama toko'), 'Roti Senja');
    await tester.enterText(
      _field('Alamat'),
      'Jl. Margonda Raya No. 18, Beji, Depok',
    );
    await tester.enterText(_field('Nomor telepon'), '081200001024');
    await tester.tap(find.text('Buat toko'));
    await tester.pumpAndSettle();

    expect(request.posted, [_myPath]);
    expect(request.bodies.single['name'], 'Roti Senja');
    expect(request.bodies.single['opening_time'], '10:00');
    expect(request.bodies.single['closing_time'], '20:00');

    expect(find.byType(StoreFormPage), findsNothing);
    expect(find.text('Profil toko berhasil dibuat.'), findsOneWidget);
    expect(find.text('Edit profil toko'), findsOneWidget);
  });

  testWidgets('form kosong tidak dikirim', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(getResponses: {});
    await tester.pumpWidget(_app(request, const StoreFormPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buat toko'));
    await tester.pumpAndSettle();

    expect(find.text('Nama toko minimal 3 karakter.'), findsOneWidget);
    expect(find.text('Nomor telepon wajib diisi.'), findsOneWidget);
    expect(request.posted, isEmpty);
  });

  testWidgets('pesan error per kolom dari server tampil di form',
      (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      getResponses: {},
      postResponses: {
        '/api/merchant-stores/my/edit/': {
          'phone': [
            'Nomor telepon tidak valid. Gunakan angka, contoh: 081234567890.',
          ],
        },
      },
    );
    await tester.pumpWidget(_app(
      request,
      StoreFormPage(store: MerchantStore.fromJson(_myStore())),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Edit profil toko'), findsOneWidget);
    expect(find.text('Roti Senja'), findsOneWidget);

    await tester.enterText(_field('Nomor telepon'), 'abc');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    expect(request.posted, ['/api/merchant-stores/my/edit/']);
    expect(request.bodies.single['phone'], 'abc');
    expect(
      find.text(
        'Nomor telepon tidak valid. Gunakan angka, contoh: 081234567890.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Periksa kembali isian yang ditandai merah.'),
      findsOneWidget,
    );
    expect(find.byType(StoreFormPage), findsOneWidget);
  });

  testWidgets('menonaktifkan toko', (tester) async {
    _useTallScreen(tester);
    final getResponses = <String, dynamic>{
      _myPath: {'store': _myStore()},
    };
    final request = _FakeRequest(
      getResponses: getResponses,
      postResponses: {
        '/api/merchant-stores/my/toggle-active/': {
          'is_active': false,
          'message': 'Toko dinonaktifkan dan disembunyikan dari direktori.',
        },
      },
      onPost: (_) => getResponses[_myPath] = {'store': _myStore(active: false)},
    );
    await tester.pumpWidget(_app(request, const ManageStorePage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nonaktifkan toko'));
    await tester.pumpAndSettle();

    expect(request.posted, ['/api/merchant-stores/my/toggle-active/']);
    expect(
      find.text('Toko dinonaktifkan dan disembunyikan dari direktori.'),
      findsOneWidget,
    );
    expect(find.text('Aktifkan toko'), findsOneWidget);
    expect(find.text('Nonaktif · disembunyikan dari direktori'), findsOneWidget);
  });

  testWidgets('menghapus toko setelah konfirmasi', (tester) async {
    _useTallScreen(tester);
    final getResponses = <String, dynamic>{
      _myPath: {'store': _myStore()},
    };
    final request = _FakeRequest(
      getResponses: getResponses,
      postResponses: {
        '/api/merchant-stores/my/delete/': {
          'message': 'Profil toko berhasil dihapus.',
        },
      },
      onPost: (_) => getResponses[_myPath] = {'store': null},
    );
    await tester.pumpWidget(_app(request, const ManageStorePage()));
    await tester.pumpAndSettle();

    // Batal dulu: tidak ada yang dikirim.
    await tester.tap(find.text('Hapus toko'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus toko?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(request.posted, isEmpty);

    await tester.tap(find.text('Hapus toko'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(request.posted, ['/api/merchant-stores/my/delete/']);
    expect(find.text('Profil toko berhasil dihapus.'), findsOneWidget);
    expect(find.text('Buat profil toko'), findsOneWidget);
  });

  testWidgets('Paket di toko membuka modul Surprise Bag', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      getResponses: {
        _myPath: {'store': _myStore()},
      },
    );
    await tester.pumpWidget(_app(request, const ManageStorePage()));
    await tester.pumpAndSettle();

    expect(find.textContaining('2 Surprise Bag aktif'), findsOneWidget);
    await tester.tap(find.text('Paket di toko'));
    await tester.pumpAndSettle();

    expect(find.byType(SurpriseBagPage), findsOneWidget);
  });
}