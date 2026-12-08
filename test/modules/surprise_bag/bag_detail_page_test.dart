import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/order/screens/reservation_page.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/bag_detail_page.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/surprise_bag_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

const _id = '3f2a9c1e-7b4d-4e8a-9f10-2c5d8e6a1b07';

Map<String, dynamic> _bagJson({
  int stock = 4,
  bool wishlisted = false,
  bool canOrder = true,
}) =>
    {
      'id': _id,
      'name': 'Roti Pilihan Hari Ini',
      'description': 'Campuran roti manis dan gurih.',
      'category': 'bakery',
      'category_label': 'Bakery & Pastry',
      'original_price': 40000.0,
      'discounted_price': 20000.0,
      'discount_percent': 50,
      'stock': stock,
      'pickup_start': '18:00',
      'pickup_end': '20:00',
      'image_url': null,
      'store_name': 'Roti Senja',
      'store_id': 3,
      'is_active': true,
      'is_available': stock > 0,
      'is_wishlisted': wishlisted,
      'distance_km': null,
      'is_owner': false,
      'can_wishlist': true,
      'can_order': canOrder && stock > 0,
    };

/// CookieRequest palsu: membalas berdasarkan path URL.
class _FakeRequest extends CookieRequest {
  _FakeRequest({
    String? role,
    Map<String, dynamic>? detail,
    this.wishlistReply,
    this.failDetail = false,
  }) : detail = detail ?? _bagJson() {
    if (role != null) {
      loggedIn = true;
      jsonData = {'username': 'tester', 'role': role};
    }
  }

  Map<String, dynamic> detail;
  final Object? wishlistReply;
  bool failDetail;
  final List<String> gets = [];
  final List<(String, Map<String, dynamic>)> posts = [];

  @override
  Future<dynamic> get(String url) async {
    final path = Uri.parse(url).path;
    gets.add(path);
    if (path.endsWith('/catalog/')) {
      return {
        'count': 1,
        'page': 1,
        'page_size': 12,
        'total_pages': 1,
        'results': [detail],
      };
    }
    if (path.endsWith('/options/')) return {'detail': '-'};
    if (failDetail) throw Exception('offline');
    return detail;
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    final path = Uri.parse(url).path;
    posts.add((path, jsonDecode(data as String) as Map<String, dynamic>));
    if (path == '/api/orders/') {
      detail = _bagJson(stock: 3);
      return {
        'id': 'a1b2c3d4-0000-4000-8000-000000000001',
        'food_name': 'Roti Pilihan Hari Ini',
        'customer_name': 'tester',
        'merchant_name': 'Roti Senja',
        'store_id': 3,
        'quantity': 1,
        'total_price': '20000.00',
        'status': 'pending',
        'pickup_date': '2026-12-08',
        'pickup_start': '18:00:00',
        'pickup_end': '20:00:00',
      };
    }
    return wishlistReply;
  }

  int get detailGets =>
      gets.where((path) => path == '/api/surprise-bags/$_id/').length;
}

Future<void> _pump(
  WidgetTester tester,
  CookieRequest request, {
  Widget home = const BagDetailPage(bagId: _id),
  Size size = const Size(800, 1600),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    Provider<CookieRequest>.value(
      value: request,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _action(String label) => find.descendant(
      of: find.byKey(const Key('detail-action')),
      matching: find.text(label),
    );

void main() {
  testWidgets('Guest melihat detail lengkap dan diajak masuk', (tester) async {
    await _pump(tester, _FakeRequest());

    expect(find.text('Roti Pilihan Hari Ini'), findsOneWidget);
    expect(find.text('Roti Senja · Bakery & Pastry'), findsOneWidget);
    expect(find.text('Rp20.000'), findsOneWidget);
    expect(find.text('Rp40.000'), findsOneWidget);
    expect(find.text('−50%'), findsOneWidget);
    expect(find.text('Pickup hari ini · 18.00–20.00'), findsOneWidget);
    expect(
      find.text('Sisa 4 paket · Ambil langsung di Roti Senja'),
      findsOneWidget,
    );
    expect(find.text('Campuran roti manis dan gurih.'), findsOneWidget);
    expect(find.text('Lihat toko'), findsOneWidget);
    expect(find.text('Simpan'), findsNothing);
    expect(_action('Masuk untuk reservasi'), findsOneWidget);
  });

  testWidgets('Customer menyimpan ke wishlist secara optimistic',
      (tester) async {
    final request = _FakeRequest(
      role: 'customer',
      wishlistReply: {'wishlisted': true, 'message': 'Paket disimpan.'},
    );
    await _pump(tester, request);

    await tester.tap(find.text('Simpan'));
    await tester.pump();
    expect(find.text('Hapus dari favorit'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(request.posts.single.$1, '/api/surprise-bags/$_id/wishlist/');
    expect(find.text('Hapus dari favorit'), findsOneWidget);
    expect(find.text('Paket disimpan.'), findsOneWidget);
  });

  testWidgets('Wishlist dikembalikan jika server menolak', (tester) async {
    await _pump(
      tester,
      _FakeRequest(
        role: 'customer',
        wishlistReply: {'detail': 'Fitur ini khusus untuk akun Customer.'},
      ),
    );

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Simpan'), findsOneWidget);
    expect(find.text('Fitur ini khusus untuk akun Customer.'), findsOneWidget);
  });

  testWidgets('Reservasi lewat modul Order lalu stok dimuat ulang',
      (tester) async {
    final request = _FakeRequest(role: 'customer');
    await _pump(tester, request);
    expect(request.detailGets, 1);

    await tester.tap(_action('Reservasi · Rp20.000'));
    await tester.pumpAndSettle();
    expect(find.byType(ReservationConfirmationPage), findsOneWidget);

    await tester.tap(find.text('Konfirmasi reservasi'));
    await tester.pumpAndSettle();

    final order =
        request.posts.singleWhere((post) => post.$1 == '/api/orders/');
    expect(order.$2['surprise_bag'], _id);
    expect(order.$2['quantity'], 1);
    expect(find.byType(BagDetailPage), findsOneWidget);
    expect(find.text('Reservasi berhasil dibuat.'), findsOneWidget);
    expect(find.text('Lihat pesanan'), findsOneWidget);
    expect(request.detailGets, 2); // detail diminta ulang
    expect(
      find.text('Sisa 3 paket · Ambil langsung di Roti Senja'),
      findsOneWidget,
    );
  });

  testWidgets('Paket habis tidak bisa direservasi', (tester) async {
    await _pump(
      tester,
      _FakeRequest(role: 'customer', detail: _bagJson(stock: 0)),
    );

    expect(find.text('Paket habis untuk hari ini'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('detail-action')),
    );
    expect(button.onPressed, isNull);
    expect(_action('Stok habis'), findsOneWidget);
  });

  testWidgets('Merchant tidak melihat wishlist dan tombol reservasi',
      (tester) async {
    await _pump(tester, _FakeRequest(role: 'merchant'));

    expect(find.text('Roti Pilihan Hari Ini'), findsOneWidget);
    expect(find.text('Simpan'), findsNothing);
    expect(find.byKey(const Key('detail-action')), findsNothing);
  });

  testWidgets('Gagal memuat menampilkan Coba lagi', (tester) async {
    final request = _FakeRequest(failDetail: true);
    await _pump(tester, request);
    expect(find.text('Detail paket gagal dimuat.'), findsOneWidget);

    request.failDetail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Roti Pilihan Hari Ini'), findsOneWidget);
  });

  testWidgets('Kartu katalog membuka detail dan wishlist ikut tersinkron',
      (tester) async {
    final request = _FakeRequest(
      role: 'customer',
      wishlistReply: {'wishlisted': true, 'message': 'Paket disimpan.'},
    );
    await _pump(tester, request, home: const SurpriseBagPage());
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);

    await tester.tap(find.text('Roti Pilihan Hari Ini'));
    await tester.pumpAndSettle();
    expect(find.byType(BagDetailPage), findsOneWidget);

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.byType(SurpriseBagPage), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('Layar kecil + huruf 2x tidak overflow', (tester) async {
    await _pump(
      tester,
      _FakeRequest(role: 'customer'),
      size: const Size(320, 640),
      textScale: 2,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -800));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}