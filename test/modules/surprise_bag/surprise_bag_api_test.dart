import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/surprise_bag/models/bag_form_data.dart';
import 'package:lastbite_mobile/modules/surprise_bag/models/catalog_filters.dart';
import 'package:lastbite_mobile/modules/surprise_bag/models/surprise_bag.dart';
import 'package:lastbite_mobile/modules/surprise_bag/services/surprise_bag_api.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

/// CookieRequest palsu: mencatat URL & body, lalu membalas [reply].
class _FakeRequest extends CookieRequest {
  _FakeRequest(this.reply);

  final Object? reply;
  final List<String> urls = [];
  final List<Map<String, dynamic>> bodies = [];

  @override
  Future<dynamic> get(String url) async {
    urls.add(url);
    return reply;
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    urls.add(url);
    bodies.add(jsonDecode(data as String) as Map<String, dynamic>);
    return reply;
  }
}

const _bagJson = {
  'id': '3f2a9c1e-7b4d-4e8a-9f10-2c5d8e6a1b07',
  'name': 'Roti Pilihan Hari Ini',
  'description': 'Pilihan roti surplus',
  'category': 'bakery',
  'category_label': 'Bakery & Pastry',
  'original_price': 40000.0,
  'discounted_price': 20000.0,
  'discount_percent': 50,
  'stock': 4,
  'pickup_start': '18:00',
  'pickup_end': '20:00',
  'image_url': null,
  'store_name': 'Roti Senja',
  'store_id': 3,
  'is_active': true,
  'is_available': true,
  'is_wishlisted': false,
  'distance_km': null,
};

void main() {
  group('Model SurpriseBag', () {
    test('fromJson membaca semua field dari API', () {
      final bag = SurpriseBag.fromJson({
        ..._bagJson,
        'is_owner': true,
        'can_order': false,
      });
      expect(bag.id, '3f2a9c1e-7b4d-4e8a-9f10-2c5d8e6a1b07');
      expect(bag.discountedPrice, 20000);
      expect(bag.discountPercent, 50);
      expect(bag.storeName, 'Roti Senja');
      expect(bag.storeId, 3);
      expect(bag.imageUrl, isNull);
      expect(bag.pickupLabel, '18.00–20.00');
      expect(bag.isOwner, isTrue);
      expect(bag.canWishlist, isFalse); // tidak dikirim -> default false
    });

    test('copyWith menghitung ulang ketersediaan', () {
      final bag = SurpriseBag.fromJson({..._bagJson, 'can_order': true});
      final soldOut = bag.copyWith(stock: 0);
      expect(soldOut.isAvailable, isFalse);
      expect(soldOut.canOrder, isFalse);
      expect(soldOut.isSoldOut, isTrue);
      expect(bag.copyWith(isWishlisted: true).isWishlisted, isTrue);
    });

    test('formatRupiah memakai titik ribuan', () {
      expect(formatRupiah(20000), 'Rp20.000');
      expect(formatRupiah(1250000.0), 'Rp1.250.000');
      expect(formatRupiah(500), 'Rp500');
    });

    test('SurpriseBagPage membaca envelope paginasi', () {
      final page = SurpriseBagPage.fromJson({
        'count': 30,
        'page': 2,
        'page_size': 12,
        'total_pages': 3,
        'results': [_bagJson],
      });
      expect(page.results.single.name, 'Roti Pilihan Hari Ini');
      expect(page.hasNext, isTrue);
      expect(page.hasPrevious, isTrue);
    });
  });

  group('CatalogFilters', () {
    test('nilai default tidak ikut ke query string', () {
      expect(const CatalogFilters().toQuery(), isEmpty);
    });

    test('filter aktif dikirim dengan nama parameter Django', () {
      const filters = CatalogFilters(
        query: '  roti ',
        category: 'bakery',
        minPrice: 10000,
        maxPrice: 30000,
        includeSoldOut: true,
        sort: 'price_asc',
      );
      expect(filters.toQuery(), {
        'q': 'roti',
        'category': 'bakery',
        'min_price': '10000',
        'max_price': '30000',
        'stock': 'all',
        'sort': 'price_asc',
      });
      expect(filters.activeSheetFilters, 3);
      expect(filters.copyWith(clearMinPrice: true).minPrice, isNull);
    });
  });

  group('Validasi form', () {
    test('diskon harus 30–50%', () {
      expect(validateDiscount(40000, 20000), isNull);
      expect(validateDiscount(40000, 28000), isNull); // tepat 30%
      expect(validateDiscount(40000, 36000), contains('10%'));
      expect(validateDiscount(40000, 10000), contains('75%'));
      expect(validateDiscount(40000, 40000), contains('lebih murah'));
      expect(discountPercent(36000, 24000), 33);
    });

    test('jam selesai pickup harus setelah jam mulai', () {
      expect(validatePickupRange('18:00', '20:00'), isNull);
      expect(validatePickupRange('20:00', '18:00'), isNotNull);
      expect(validatePickupRange('18:00', '18:00'), isNotNull);
    });

    test('BagFormData hanya mengirim field yang diisi', () {
      const data = BagFormData(discountedPrice: 24000, stock: 9);
      expect(data.toJson(), {'discounted_price': 24000, 'stock': 9});
    });
  });

  group('SurpriseBagApi', () {
    test('fetchCatalog mengirim filter dan nomor halaman', () async {
      final request = _FakeRequest({
        'count': 1,
        'page': 2,
        'page_size': 12,
        'total_pages': 2,
        'results': [_bagJson],
      });
      final page = await SurpriseBagApi(request).fetchCatalog(
        filters: const CatalogFilters(category: 'bakery'),
        page: 2,
      );
      final uri = Uri.parse(request.urls.single);
      expect(uri.path, '/api/surprise-bags/catalog/');
      expect(uri.queryParameters, {'category': 'bakery', 'page': '2'});
      expect(page.results.single.id, _bagJson['id']);
    });

    test('pesan detail dari Django diteruskan saat gagal', () async {
      final api = SurpriseBagApi(
        _FakeRequest({'detail': 'Surprise Bag tidak ditemukan.'}),
      );
      expect(
        api.fetchDetail('x'),
        throwsA(isA<SurpriseBagApiException>().having(
          (e) => e.message,
          'message',
          'Surprise Bag tidak ditemukan.',
        )),
      );
    });

    test('createBag mengirim JSON dan membaca hasilnya', () async {
      final request = _FakeRequest({'bag': _bagJson, 'message': 'Berhasil.'});
      final result = await SurpriseBagApi(request).createBag(const BagFormData(
        name: ' Roti ',
        category: 'bakery',
        originalPrice: 40000,
        discountedPrice: 20000,
      ));
      expect(request.urls.single, endsWith('/api/surprise-bags/'));
      expect(request.bodies.single['name'], 'Roti');
      expect(result.bag.name, 'Roti Pilihan Hari Ini');
      expect(result.message, 'Berhasil.');
    });

    test('error validasi DRF menjadi error per kolom', () async {
      final api = SurpriseBagApi(_FakeRequest({
        'discounted_price': ['Diskon harus di antara 30–50% (sekarang 10%).'],
        'pickup_end': ['Jam selesai pickup harus setelah jam mulai.'],
      }));
      try {
        await api.updateBag('id', const BagFormData(discountedPrice: 36000));
        fail('Seharusnya melempar SurpriseBagFormException');
      } on SurpriseBagFormException catch (error) {
        expect(error.fieldErrors.keys, containsAll(['discounted_price', 'pickup_end']));
        expect(error.message, contains('Periksa kembali'));
      }
    });

    test('satu error langsung jadi pesan utama', () async {
      final request = _FakeRequest({'stock': ['Stok tidak boleh negatif.']});
      expect(
        SurpriseBagApi(request).updateStock('id', delta: -9),
        throwsA(isA<SurpriseBagFormException>().having(
          (e) => e.message,
          'message',
          'Stok tidak boleh negatif.',
        )),
      );
      await Future<void>.delayed(Duration.zero);
      expect(request.bodies.single, {'delta': -9});
    });

    test('toggleWishlist dan deleteBag membaca respons khususnya', () async {
      final wishlist = await SurpriseBagApi(
        _FakeRequest({'wishlisted': true, 'message': 'Disimpan.'}),
      ).toggleWishlist('id');
      expect(wishlist.wishlisted, isTrue);

      final deleted = await SurpriseBagApi(_FakeRequest({
        'deleted': false,
        'deactivated': true,
        'message': 'Dinonaktifkan.',
      })).deleteBag('id');
      expect(deleted.deactivated, isTrue);
    });

    test('fetchMyBags mengirim status dan membaca list', () async {
      final request = _FakeRequest([_bagJson]);
      final bags = await SurpriseBagApi(request).fetchMyBags(status: 'inactive');
      expect(Uri.parse(request.urls.single).queryParameters, {'status': 'inactive'});
      expect(bags, hasLength(1));
    });

    test('fetchOptions memakai data server', () async {
      final options = await SurpriseBagApi(_FakeRequest({
        'categories': [
          {'value': 'bakery', 'label': 'Bakery & Pastry', 'emoji': '🥐'},
        ],
        'sort_options': [
          {'value': 'newest', 'label': 'Terbaru'},
        ],
        'discount_range': {'min': 30, 'max': 50},
      })).fetchOptions();
      expect(options.categoryLabel('bakery'), 'Bakery & Pastry');
      expect(options.sortLabel('newest'), 'Terbaru');
    });
  });
}