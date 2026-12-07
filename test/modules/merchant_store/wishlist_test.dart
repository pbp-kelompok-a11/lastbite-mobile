import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/merchant_store_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/store_detail_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/wishlist_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

/// CookieRequest palsu untuk akun yang sedang login dengan [role] tertentu.
class _FakeRequest extends CookieRequest {
  _FakeRequest({
    this.getResponses = const {},
    this.postResponses = const {},
    String? role,
  }) {
    if (role != null) {
      loggedIn = true;
      jsonData = {'username': 'tester', 'role': role};
    }
  }

  final Map<String, dynamic> getResponses;
  final Map<String, dynamic> postResponses;
  final List<String> posted = [];

  @override
  Future<dynamic> get(String url) async => getResponses[Uri.parse(url).path];

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    final path = Uri.parse(url).path;
    posted.add(path);
    return postResponses[path];
  }
}

Map<String, dynamic> _storeJson({bool canWishlist = true, bool wishlisted = false}) {
  return {
    'id': 1,
    'name': 'Roti Senja',
    'description': 'Bakery di Beji, Depok',
    'address': 'Jl. Margonda Raya No. 18, Beji, Depok',
    'phone': '081200001024',
    'business_email': '',
    'opening_time': '10:00',
    'closing_time': '20:00',
    'is_open': true,
    'distance_km': 0.83,
    'rating': 4.8,
    'rating_count': 12,
    'bag_count': 1,
    'wishlisted': wishlisted,
    'can_wishlist': canWishlist,
    'bags': [],
  };
}

const _bagJson = {
  'id': 'a1b2',
  'name': 'Roti Pilihan Hari Ini',
  'original_price': 40000.0,
  'discounted_price': 20000.0,
  'discount_percent': 50,
  'stock': 4,
  'pickup_start': '18:00',
  'pickup_end': '20:00',
  'store_name': 'Roti Senja',
  'store_id': 1,
};

Widget _app(CookieRequest request, Widget home) {
  return Provider<CookieRequest>.value(
    value: request,
    child: MaterialApp(home: home),
  );
}

void main() {
  testWidgets('customer menyimpan toko dari halaman detail', (tester) async {
    final request = _FakeRequest(
      role: 'customer',
      getResponses: {'/api/merchant-stores/1/': _storeJson()},
      postResponses: {
        '/api/merchant-stores/1/wishlist/': {
          'wishlisted': true,
          'message': 'Toko ditambahkan ke Wishlist.',
        },
      },
    );
    await tester.pumpWidget(_app(request, const StoreDetailPage(storeId: 1)));
    await tester.pumpAndSettle();

    expect(find.text('Simpan'), findsOneWidget);
    expect(find.text('Buka Wishlist'), findsOneWidget);

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(request.posted, ['/api/merchant-stores/1/wishlist/']);
    expect(find.text('Tersimpan'), findsOneWidget);
    // Subjudul berubah sesuai frame "Detail toko · Tersimpan"
    // dan SnackBar menampilkan pesan yang sama dari server.
    expect(find.text('Toko ditambahkan ke Wishlist.'), findsNWidgets(2));
  });

  testWidgets('gagal menyimpan menampilkan pesan server', (tester) async {
    final request = _FakeRequest(
      role: 'customer',
      getResponses: {'/api/merchant-stores/1/': _storeJson()},
      postResponses: {
        '/api/merchant-stores/1/wishlist/': {
          'detail': 'Toko ini sedang tidak aktif.',
        },
      },
    );
    await tester.pumpWidget(_app(request, const StoreDetailPage(storeId: 1)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Toko ini sedang tidak aktif.'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
  });

  testWidgets('merchant tidak melihat tombol Simpan', (tester) async {
    final request = _FakeRequest(
      role: 'merchant',
      getResponses: {
        '/api/merchant-stores/1/': _storeJson(canWishlist: false),
      },
    );
    await tester.pumpWidget(_app(request, const StoreDetailPage(storeId: 1)));
    await tester.pumpAndSettle();

    expect(find.text('Simpan'), findsNothing);
    expect(find.text('Buka Wishlist'), findsNothing);
  });

  testWidgets('halaman Wishlist menampilkan tab Toko dan Surprise Bag',
      (tester) async {
    final request = _FakeRequest(
      role: 'customer',
      getResponses: {
        '/api/merchant-stores/wishlist/': {
          'stores': [_storeJson(wishlisted: true)],
          'bags': [_bagJson],
        },
      },
    );
    await tester.pumpWidget(_app(request, const WishlistPage()));
    await tester.pumpAndSettle();

    expect(find.text('Toko · 1'), findsOneWidget);
    expect(find.text('Surprise Bag · 1'), findsOneWidget);
    expect(find.text('Roti Senja'), findsOneWidget);
    expect(find.text('1 Surprise Bag tersedia'), findsOneWidget);

    await tester.tap(find.text('Surprise Bag · 1'));
    await tester.pumpAndSettle();

    expect(find.text('Paket dalam Wishlist bergantung pada stok.'),
        findsOneWidget);
    expect(find.text('Roti Pilihan Hari Ini'), findsOneWidget);
    expect(find.text('Rp20.000'), findsOneWidget);
  });

  testWidgets('Wishlist kosong menampilkan pesan', (tester) async {
    final request = _FakeRequest(
      role: 'customer',
      getResponses: {
        '/api/merchant-stores/wishlist/': {'stores': [], 'bags': []},
      },
    );
    await tester.pumpWidget(_app(request, const WishlistPage()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Belum ada toko yang kamu simpan'),
        findsOneWidget);
  });

  testWidgets('tautan Buka Wishlist hanya untuk customer', (tester) async {
    final listResponse = {
      '/api/merchant-stores/': [_storeJson()],
      '/api/merchant-stores/wishlist/': {'stores': [], 'bags': []},
    };

    await tester.pumpWidget(_app(
      _FakeRequest(getResponses: listResponse),
      const MerchantStorePage(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Buka Wishlist'), findsNothing);

    await tester.pumpWidget(_app(
      _FakeRequest(getResponses: listResponse, role: 'customer'),
      const MerchantStorePage(key: ValueKey('customer')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Buka Wishlist'), findsOneWidget);

    await tester.tap(find.text('Buka Wishlist'));
    await tester.pumpAndSettle();
    expect(find.byType(WishlistPage), findsOneWidget);
  });

  test('data kosong untuk postJson tetap JSON valid', () {
    expect(jsonEncode(<String, Object>{}), '{}');
  });
}