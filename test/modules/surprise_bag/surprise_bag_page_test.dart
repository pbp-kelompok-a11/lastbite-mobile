import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/surprise_bag_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

/// CookieRequest palsu untuk halaman katalog. Membalas GET berdasarkan
/// path + nomor halaman, dan POST wishlist dengan [wishlistReply].
class _FakeRequest extends CookieRequest {
  _FakeRequest({
    this.pages = const {},
    this.wishlistReply,
    this.failCatalog = false,
    String? role,
  }) {
    if (role != null) {
      loggedIn = true;
      jsonData = {'username': 'tester', 'role': role};
    }
  }

  /// Nomor halaman -> daftar paket.
  final Map<int, List<Map<String, dynamic>>> pages;
  final Object? wishlistReply;
  bool failCatalog;
  final List<Uri> requested = [];
  final List<String> posted = [];

  @override
  Future<dynamic> get(String url) async {
    final uri = Uri.parse(url);
    requested.add(uri);
    if (uri.path.endsWith('/options/')) return {'detail': 'tidak dipakai'};
    if (failCatalog) throw Exception('offline');
    final page = int.tryParse(uri.queryParameters['page'] ?? '') ?? 1;
    final total = pages.isEmpty ? 1 : pages.length;
    return {
      'count': pages.values.fold<int>(0, (sum, list) => sum + list.length),
      'page': page,
      'page_size': 12,
      'total_pages': total,
      'results': pages[page] ?? const [],
    };
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    posted.add(Uri.parse(url).path);
    jsonDecode(data as String);
    return wishlistReply;
  }

  Iterable<Uri> get catalogRequests =>
      requested.where((uri) => uri.path.endsWith('/catalog/'));
}

Map<String, dynamic> _bag(String id, String name, {int stock = 4}) => {
      'id': id,
      'name': name,
      'description': '',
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
      'store_id': 1,
      'is_active': true,
      'is_available': stock > 0,
      'is_wishlisted': false,
      'distance_km': null,
    };

Future<void> _pumpPage(WidgetTester tester, CookieRequest request) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    Provider<CookieRequest>.value(
      value: request,
      child: const MaterialApp(home: SurpriseBagPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Guest melihat katalog tanpa tombol wishlist', (tester) async {
    final request = _FakeRequest(pages: {
      1: [
        _bag('a', 'Roti Pilihan Hari Ini'),
        _bag('b', 'Bento Sore', stock: 0)
      ],
    });
    await _pumpPage(tester, request);

    expect(find.text('Cari paket surplus dan jadwal pickup.'), findsOneWidget);
    expect(find.text('Roti Pilihan Hari Ini'), findsOneWidget);
    expect(find.text('Rp20.000'), findsNWidgets(2));
    expect(find.text('Sisa 4 · 18.00–20.00'), findsOneWidget);
    expect(find.text('Habis · 18.00–20.00'), findsOneWidget);
    expect(find.text('−50%'), findsNWidgets(2));
    expect(find.byIcon(Icons.favorite_border), findsNothing);
    expect(find.text('Direktori toko'), findsOneWidget);
    expect(find.text('2 paket'), findsOneWidget);
  });

  testWidgets('Wishlist Customer langsung berubah (optimistic)',
      (tester) async {
    final request = _FakeRequest(
      role: 'customer',
      pages: {
        1: [_bag('a', 'Roti Pilihan Hari Ini')]
      },
      wishlistReply: {'wishlisted': true, 'message': 'Disimpan ke wishlist.'},
    );
    await _pumpPage(tester, request);
    expect(find.text('Paket surplus dari toko di sekitarmu.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    await tester.pumpAndSettle();

    expect(request.posted.single, '/api/surprise-bags/a/wishlist/');
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.text('Disimpan ke wishlist.'), findsOneWidget);
  });

  testWidgets('Wishlist dikembalikan jika server menolak', (tester) async {
    final request = _FakeRequest(
      role: 'customer',
      pages: {
        1: [_bag('a', 'Roti Pilihan Hari Ini')]
      },
      wishlistReply: {'detail': 'Surprise Bag tidak ditemukan.'},
    );
    await _pumpPage(tester, request);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.favorite), findsNothing);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.text('Surprise Bag tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('Pencarian di-debounce sebelum meminta ke server',
      (tester) async {
    final request = _FakeRequest(pages: {
      1: [_bag('a', 'Roti')]
    });
    await _pumpPage(tester, request);
    expect(request.catalogRequests, hasLength(1));

    await tester.enterText(find.byKey(const Key('catalog-search')), 'ro');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byKey(const Key('catalog-search')), 'roti');
    await tester.pump(const Duration(milliseconds: 200));
    expect(request.catalogRequests, hasLength(1)); // belum dikirim

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(request.catalogRequests, hasLength(2)); // hanya satu permintaan
    expect(request.catalogRequests.last.queryParameters['q'], 'roti');
  });

  testWidgets('Halaman berikutnya menambah paket di bawah daftar',
      (tester) async {
    final request = _FakeRequest(pages: {
      1: [_bag('a', 'Roti Pagi')],
      2: [_bag('b', 'Bento Sore')],
    });
    await _pumpPage(tester, request);
    expect(find.text('Bento Sore'), findsNothing);

    await tester.tap(find.text('Halaman berikutnya →'));
    await tester.pumpAndSettle();

    expect(request.catalogRequests.last.queryParameters['page'], '2');
    expect(find.text('Roti Pagi'), findsOneWidget);
    expect(find.text('Bento Sore'), findsOneWidget);
    expect(find.text('Halaman berikutnya →'), findsNothing);
  });

  testWidgets('Gagal memuat menampilkan pesan dan tombol Coba lagi',
      (tester) async {
    final request = _FakeRequest(
      pages: {
        1: [_bag('a', 'Roti Pagi')]
      },
      failCatalog: true,
    );
    await _pumpPage(tester, request);
    expect(find.textContaining('Katalog gagal dimuat'), findsOneWidget);

    request.failCatalog = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Roti Pagi'), findsOneWidget);
  });

  testWidgets('Filter harga divalidasi lalu dikirim ke server', (tester) async {
    final request = _FakeRequest(pages: {
      1: [_bag('a', 'Roti Pagi')]
    });
    await _pumpPage(tester, request);

    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('filter-min-price')), '30000');
    await tester.enterText(find.byKey(const Key('filter-max-price')), '10000');
    await tester.tap(find.text('Terapkan filter'));
    await tester.pumpAndSettle();
    expect(find.text('Harga maks. harus ≥ harga min.'), findsOneWidget);
    expect(request.catalogRequests, hasLength(1)); // tidak terkirim

    await tester.enterText(find.byKey(const Key('filter-max-price')), '50000');
    await tester.tap(find.text('Semua aktif'));
    await tester.tap(find.text('Terapkan filter'));
    await tester.pumpAndSettle();

    final query = request.catalogRequests.last.queryParameters;
    expect(query['min_price'], '30000');
    expect(query['max_price'], '50000');
    expect(query['stock'], 'all');
    expect(find.text('Filter (3)'), findsOneWidget);
  });

  testWidgets('Katalog kosong menampilkan pesan', (tester) async {
    await _pumpPage(tester, _FakeRequest());
    expect(
      find.text('Belum ada Surprise Bag yang tersedia saat ini.'),
      findsOneWidget,
    );
  });

  testWidgets('Layar kecil + huruf 2x tidak overflow (kartu & filter)',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final request = _FakeRequest(
      role: 'customer',
      pages: {
        1: [
          _bag('a', 'Paket Roti Pilihan Hari Ini dengan Nama Sangat Panjang'),
          _bag('b', 'Bento Sore', stock: 0),
        ],
        2: [_bag('c', 'Kue Basah')],
      },
    );
    await tester.pumpWidget(
      Provider<CookieRequest>.value(
        value: request,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
            ),
            child: child!,
          ),
          home: const SurpriseBagPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Halaman berikutnya →'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Kembali ke atas, lalu geser baris chip sampai chip Filter terlihat.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Filter Surprise Bag'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}