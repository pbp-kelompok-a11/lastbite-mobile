import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/home/models/featured_bag.dart';
import 'package:lastbite_mobile/home/screens/home_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/manage_store_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/wishlist_page.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/surprise_bag_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

/// CookieRequest palsu: menjawab GET berdasarkan path URL.
/// [role] null berarti Guest.
class _FakeRequest extends CookieRequest {
  _FakeRequest(this.responses, {String? role, String username = 'Nadia'}) {
    if (role != null) {
      loggedIn = true;
      jsonData = {'username': username, 'role': role};
    }
  }

  final Map<String, dynamic> responses;
  final List<String> requested = [];

  @override
  Future<dynamic> get(String url) async {
    final path = Uri.parse(url).path;
    requested.add(path);
    return responses[path];
  }
}

Map<String, dynamic> _bag(String name, int stock) {
  return {
    'id': 'bag-$name',
    'name': name,
    'description': '',
    'category': 'bakery',
    'original_price': '40000.00',
    'discounted_price': '20000.00',
    'stock': stock,
    'pickup_start': '18:00:00',
    'pickup_end': '20:00:00',
    'merchant_name': 'Roti Senja',
    'image_src': '',
  };
}

Map<String, dynamic> _myStore() {
  return {
    'id': 7,
    'name': 'Roti Senja',
    'address': 'Jl. Margonda Raya No. 18, Beji, Depok',
    'opening_time': '10:00',
    'closing_time': '20:00',
    'is_open': true,
    'is_active': true,
    'bag_count': 3,
  };
}

Widget _app(CookieRequest request) {
  return Provider<CookieRequest>.value(
    value: request,
    child: const MaterialApp(home: HomePage()),
  );
}

/// Layar tinggi supaya seluruh isi Beranda langsung terlihat.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(2400, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  group('helper Beranda', () {
    test('sapaan mengikuti jam', () {
      expect(homeGreeting(DateTime(2026, 12, 8, 7)), 'Selamat pagi');
      expect(homeGreeting(DateTime(2026, 12, 8, 12)), 'Selamat siang');
      expect(homeGreeting(DateTime(2026, 12, 8, 16)), 'Selamat sore');
      expect(homeGreeting(DateTime(2026, 12, 8, 21)), 'Selamat malam');
    });

    test('alamat dipersingkat', () {
      expect(
        shortAddress('Jl. Margonda Raya No. 18, Beji, Depok, Jawa Barat'),
        'Beji, Depok',
      );
      expect(shortAddress('Jl. RA Kartini'), 'Jl. RA Kartini');
    });

    test('paket dari API dibaca dengan benar', () {
      final bag = FeaturedBag.fromJson({
        ..._bag('Roti Pilihan', 4),
        'image_src': '/media/bags/roti.jpg',
      });
      expect(bag.discountedPrice, 20000);
      expect(bag.discountPercent, 50);
      expect(bag.pickupStart, '18:00');
      expect(bag.imageUrl, endsWith('/media/bags/roti.jpg'));
      expect(bag.imageUrl, startsWith('http'));
    });
  });

  testWidgets('Guest melihat kartu sambutan dan paket dengan stok terbanyak',
      (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest({
      '/api/surprise-bags/': [
        _bag('Roti Sedikit', 1),
        _bag('Roti Banyak', 9),
        _bag('Roti Habis', 0),
      ],
    });
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.text('Good food deserves a second chance.'), findsOneWidget);
    expect(find.text('Jelajahi Surprise Bag'), findsOneWidget);
    expect(find.text('Cari toko terdekat'), findsOneWidget);
    expect(find.byTooltip('Menu akun dan modul'), findsOneWidget);

    // Diurutkan dari stok terbanyak; paket tanpa stok tidak tampil.
    final banyak = tester.getTopLeft(find.text('Roti Banyak'));
    final sedikit = tester.getTopLeft(find.text('Roti Sedikit'));
    expect(banyak.dy, lessThan(sedikit.dy));
    expect(find.text('Roti Habis'), findsNothing);
    expect(find.text('-50%'), findsNWidgets(2));
    expect(find.text('Rp20.000'), findsNWidgets(2));
    expect(find.text('Sisa 9 · 18.00–20.00'), findsOneWidget);

    // Menu bawah Guest.
    expect(find.text('Pesanan'), findsNothing);
    await tester.tap(find.text('Jelajahi Surprise Bag'));
    await tester.pumpAndSettle();
    expect(find.byType(SurpriseBagPage), findsOneWidget);
  });

  testWidgets('paket gagal dimuat menampilkan tombol coba lagi',
      (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest({
      '/api/surprise-bags/': {'detail': 'Server sibuk.'},
    });
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.text('Paket pilihan belum bisa dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(
      request.requested.where((path) => path == '/api/surprise-bags/'),
      hasLength(2),
    );
  });

  testWidgets('Customer disapa dengan nama dan bisa membuka Wishlist',
      (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      {
        '/api/surprise-bags/': [_bag('Roti Pilihan Hari Ini', 4)],
        '/api/merchant-stores/wishlist/': {'stores': [], 'bags': []},
      },
      role: 'customer',
    );
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nadia.'), findsOneWidget);
    expect(find.text('Toko terdekat'), findsOneWidget);
    expect(find.text('Roti Pilihan Hari Ini'), findsOneWidget);
    for (final label in ['Paket', 'Pesanan', 'Komunitas', 'Dampak']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Wishlist'));
    await tester.pumpAndSettle();
    expect(find.byType(WishlistPage), findsOneWidget);
  });

  testWidgets(
      'Merchant melihat sapaan dan paket pilihan sebelum ringkasan toko',
      (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      {
        '/api/surprise-bags/': [_bag('Roti Pilihan Hari Ini', 4)],
        '/api/merchant-stores/my/': {'store': _myStore()},
        '/api/orders/': [
          {'status': 'pending'},
          {'status': 'pending'},
          {'status': 'completed'},
        ],
      },
      role: 'merchant',
      username: 'merchant_dengan_username_panjang',
    )..jsonData['nama_lengkap'] = 'Adi Pratama';
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.textContaining('Adi Pratama.'), findsOneWidget);
    expect(
        find.textContaining('merchant_dengan_username_panjang'), findsNothing);
    expect(find.text('Toko terdekat'), findsOneWidget);
    expect(find.text('Wishlist'), findsNothing);
    expect(find.text('Paket pilihan hari ini'), findsOneWidget);
    expect(find.text('Roti Pilihan Hari Ini'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Paket pilihan hari ini')).dy,
      lessThan(tester.getTopLeft(find.text('Ringkasan toko')).dy),
    );
    expect(find.text('Buka hingga 20.00'), findsOneWidget);
    expect(find.text('Roti Senja · Beji, Depok'), findsOneWidget);
    expect(find.text('2 reservasi menunggu persiapan'), findsOneWidget);
    expect(find.text('3 paket aktif'), findsOneWidget);
    for (final label in ['Toko', 'My Bags', 'Pesanan', 'Komunitas']) {
      expect(find.text(label), findsWidgets);
    }

    await tester.tap(find.text('Kelola toko'));
    await tester.pumpAndSettle();
    expect(find.byType(ManageStorePage), findsOneWidget);
  });

  testWidgets('Merchant tanpa toko diajak membuat profil toko', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      {
        '/api/surprise-bags/': [],
        '/api/merchant-stores/my/': {'store': null},
        '/api/orders/': [],
      },
      role: 'merchant',
      username: 'penjual',
    );
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.textContaining('penjual.'), findsOneWidget);
    expect(find.text('Belum ada profil toko'), findsOneWidget);
    expect(find.text('Belum ada reservasi baru'), findsOneWidget);
  });
}
