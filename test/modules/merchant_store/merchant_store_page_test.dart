import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/merchant_store/models/merchant_store.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/merchant_store_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/store_detail_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/widgets/merchant_styles.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

/// CookieRequest palsu: menjawab dari [responses] berdasarkan path URL
/// dan mencatat semua URL yang diminta.
class _FakeRequest extends CookieRequest {
  _FakeRequest(this.responses);

  final Map<String, dynamic> responses;
  final List<Uri> requested = [];

  @override
  Future<dynamic> get(String url) async {
    final uri = Uri.parse(url);
    requested.add(uri);
    return responses[uri.path];
  }
}

Map<String, dynamic> _storeJson({
  int id = 1,
  String name = 'Roti Senja',
  bool isOpen = true,
  double? rating = 4.8,
  double? distance = 0.83,
}) {
  return {
    'id': id,
    'name': name,
    'description': 'Bakery di Beji, Depok',
    'address': 'Jl. Margonda Raya No. 18, Beji, Depok',
    'phone': '081200001024',
    'business_email': 'roti@example.com',
    'opening_time': '10:00',
    'closing_time': '20:00',
    'hours': '10:00 - 20:00',
    'is_open': isOpen,
    'is_active': true,
    'photo': null,
    'latitude': -6.36,
    'longitude': 106.83,
    'distance_km': distance,
    'rating': rating,
    'rating_count': 12,
    'bag_count': 1,
    'wishlisted': false,
  };
}

Widget _app(CookieRequest request, Widget home) {
  return Provider<CookieRequest>.value(
    value: request,
    child: MaterialApp(home: home),
  );
}

void main() {
  group('MerchantFormat', () {
    test('memformat angka gaya Indonesia', () {
      expect(MerchantFormat.rating(4.8), '4,8');
      expect(MerchantFormat.distance(0.83), '0,8 km');
      expect(MerchantFormat.distance(12.4), '12 km');
      expect(MerchantFormat.time('20:00'), '20.00');
      expect(MerchantFormat.rupiah(20000), 'Rp20.000');
      expect(MerchantFormat.rupiah(1250000), 'Rp1.250.000');
      expect(MerchantFormat.rupiah(500), 'Rp500');
    });
  });

  group('MerchantStore.fromJson', () {
    test('membaca data detail beserta paket', () {
      final store = MerchantStore.fromJson({
        ..._storeJson(),
        'can_wishlist': true,
        'user_rating': 5,
        'bags': [
          {
            'id': 'a1b2',
            'name': 'Roti Pilihan',
            'original_price': 40000.0,
            'discounted_price': 20000.0,
            'discount_percent': 50,
            'stock': 4,
            'pickup_start': '18:00',
            'pickup_end': '20:00',
            'store_name': 'Roti Senja',
            'store_id': 1,
          },
        ],
      });
      expect(store.name, 'Roti Senja');
      expect(store.distanceKm, 0.83);
      expect(store.canWishlist, isTrue);
      expect(store.userRating, 5);
      expect(store.bags.single.discountedPrice, 20000);
      expect(store.bags.single.id, 'a1b2');
    });
  });

  group('Direktori toko', () {
    testWidgets('menampilkan kartu toko dari API', (tester) async {
      final request = _FakeRequest({
        '/api/merchant-stores/': [
          _storeJson(),
          _storeJson(id: 2, name: 'Kopi Tutup', isOpen: false, rating: null),
        ],
      });
      await tester.pumpWidget(_app(request, const MerchantStorePage()));
      await tester.pumpAndSettle();

      expect(find.text('Toko terdekat'), findsOneWidget);
      expect(find.text('Roti Senja'), findsOneWidget);
      expect(find.text('4,8★ · 0,8 km'), findsOneWidget);
      expect(find.text('Buka hingga 20.00'), findsOneWidget);
      expect(find.text('Kopi Tutup'), findsOneWidget);
      expect(find.text('Tutup · buka 10.00'), findsOneWidget);

      // Lokasi pencarian default (kampus UI) ikut dikirim untuk hitung jarak.
      final query = request.requested.first.queryParameters;
      expect(query['lat'], '-6.3628');
      expect(query['lng'], '106.8272');
    });

    testWidgets('pencarian mengirim parameter q', (tester) async {
      final request = _FakeRequest({
        '/api/merchant-stores/': [_storeJson()],
      });
      await tester.pumpWidget(_app(request, const MerchantStorePage()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'roti');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(request.requested.last.queryParameters['q'], 'roti');
    });

    testWidgets('menampilkan pesan saat kosong', (tester) async {
      final request = _FakeRequest({'/api/merchant-stores/': []});
      await tester.pumpWidget(_app(request, const MerchantStorePage()));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada toko yang terdaftar.'), findsOneWidget);
    });

    testWidgets('respons tidak valid menampilkan tombol coba lagi',
        (tester) async {
      final request = _FakeRequest({
        '/api/merchant-stores/': {'detail': 'Server sedang sibuk.'},
      });
      await tester.pumpWidget(_app(request, const MerchantStorePage()));
      await tester.pumpAndSettle();

      expect(find.text('Server sedang sibuk.'), findsOneWidget);
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(request.requested, hasLength(2));
    });

    testWidgets('mengetuk kartu membuka detail toko', (tester) async {
      final request = _FakeRequest({
        '/api/merchant-stores/': [_storeJson()],
        '/api/merchant-stores/1/': {..._storeJson(), 'bags': []},
      });
      await tester.pumpWidget(_app(request, const MerchantStorePage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Roti Senja'));
      await tester.pumpAndSettle();

      expect(find.byType(StoreDetailPage), findsOneWidget);
      expect(find.text('Alamat'), findsOneWidget);
    });
  });

  group('Detail toko', () {
    testWidgets('menampilkan info toko dan Surprise Bag', (tester) async {
      final request = _FakeRequest({
        '/api/merchant-stores/1/': {
          ..._storeJson(),
          'bags': [
            {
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
            },
          ],
        },
      });
      await tester.pumpWidget(
        _app(request, const StoreDetailPage(storeId: 1)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Roti Senja'), findsWidgets);
      expect(find.text('Buka · 10.00–20.00'), findsOneWidget);
            // Tamu juga melihat tombol Simpan (diarahkan ke login).
      expect(find.text('Simpan'), findsOneWidget);

      // ListView hanya membangun item yang terlihat, jadi gulir dulu.
      await tester.scrollUntilVisible(
        find.text('081200001024 · roti@example.com'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('081200001024 · roti@example.com'),
        findsOneWidget,
      );

      expect(find.text('Roti Senja'), findsWidgets);
      expect(find.text('Buka · 10.00–20.00'), findsOneWidget);
      // Tamu juga melihat tombol Simpan (diarahkan ke login).
      expect(find.text('Simpan'), findsOneWidget);

      // ListView hanya membangun item yang terlihat, jadi gulir dulu.
      await tester.scrollUntilVisible(
        find.text('081200001024 · roti@example.com'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('081200001024 · roti@example.com'),
        findsOneWidget,
      );

      await tester.scrollUntilVisible(
        find.text('Roti Pilihan Hari Ini'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Surprise Bag tersedia'), findsOneWidget);
      expect(find.text('Surprise Bag tersedia'), findsOneWidget);
      expect(find.text('-50%'), findsOneWidget);
      expect(find.text('Rp20.000'), findsOneWidget);
      expect(find.text('Rp40.000'), findsOneWidget);
      expect(find.text('Sisa 4 · 18.00–20.00'), findsOneWidget);
    });

    testWidgets('toko tidak ditemukan menampilkan pesan server',
        (tester) async {
      final request = _FakeRequest({
        '/api/merchant-stores/99/': {'detail': 'Toko tidak ditemukan.'},
      });
      await tester.pumpWidget(
        _app(request, const StoreDetailPage(storeId: 99)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Toko tidak ditemukan.'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
    });
  });
}