import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/my_bags_page.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/surprise_bag_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _bag(
  String id,
  String name, {
  int stock = 4,
  bool active = true,
}) =>
    {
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
      'store_id': 3,
      'is_active': active,
      'is_available': active && stock > 0,
      'is_wishlisted': false,
      'distance_km': null,
    };

/// Server palsu untuk endpoint merchant. Menyimpan stok & status paket
/// supaya respons mengikuti perubahan sebelumnya.
class _FakeRequest extends CookieRequest {
  _FakeRequest({
    required List<Map<String, dynamic>> bags,
    String role = 'merchant',
    this.deleteReply,
    this.failWrites = false,
  }) : bags = {for (final bag in bags) bag['id'] as String: bag} {
    loggedIn = true;
    jsonData = {'username': 'toko', 'role': role};
  }

  final Map<String, Map<String, dynamic>> bags;
  final Object? deleteReply;
  bool failWrites;

  /// Jika diisi, respons stok ditahan sampai completer diselesaikan test.
  List<Completer<void>>? heldStock;

  final List<Uri> gets = [];
  final List<(String, Map<String, dynamic>)> posts = [];

  @override
  Future<dynamic> get(String url) async {
    final uri = Uri.parse(url);
    gets.add(uri);
    if (uri.path.endsWith('/catalog/')) {
      return {
        'count': 0,
        'page': 1,
        'page_size': 12,
        'total_pages': 1,
        'results': [],
      };
    }
    final status = uri.queryParameters['status'];
    return bags.values
        .where((bag) => switch (status) {
              'active' => bag['is_active'] == true,
              'inactive' => bag['is_active'] == false,
              _ => true,
            })
        .toList();
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    final path = Uri.parse(url).path;
    final body = jsonDecode(data as String) as Map<String, dynamic>;
    posts.add((path, body));
    final id = path.split('/')[3];
    final bag = bags[id]!;

    if (path.endsWith('/stock/')) {
      final hold = heldStock;
      if (hold != null) {
        final completer = Completer<void>();
        hold.add(completer);
        await completer.future;
      }
      if (failWrites) {
        return {
          'stock': ['Stok tidak boleh negatif.'],
        };
      }
      bag['stock'] = (bag['stock'] as int) + (body['delta'] as int);
      return {
        'bag': {...bag},
        'message': 'Stok diperbarui.'
      };
    }
    if (path.endsWith('/toggle-active/')) {
      if (failWrites) return {'detail': 'Surprise Bag tidak ditemukan.'};
      bag['is_active'] = body['is_active'];
      return {
        'bag': {...bag},
        'message': body['is_active'] == true
            ? 'Paket ditampilkan di katalog.'
            : 'Paket disembunyikan dari katalog.',
      };
    }
    return deleteReply;
  }

  List<String> postedTo(String suffix) => [
        for (final post in posts)
          if (post.$1.endsWith(suffix)) post.$1,
      ];
}

Future<void> _pump(
  WidgetTester tester,
  CookieRequest request, {
  Widget home = const SurpriseBagPage(),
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

void main() {
  testWidgets('Merchant membuka modul dan melihat My Bags', (tester) async {
    final request = _FakeRequest(bags: [
      _bag('a', 'Roti Pilihan'),
      _bag('b', 'Bento Sore', stock: 0, active: false),
    ]);
    await _pump(tester, request);

    expect(find.byType(MyBagsPage), findsOneWidget);
    expect(find.text('My Bags'), findsOneWidget);
    expect(find.text('Aktif · Kuota 4'), findsOneWidget);
    expect(find.text('Nonaktif · Kuota 0'), findsOneWidget);
    expect(find.text('Rp20.000 · 18.00–20.00'), findsNWidgets(2));
    expect(find.text('Kelola toko'), findsOneWidget);
    expect(request.gets.single.path, '/api/surprise-bags/mine/');
  });

  testWidgets('Customer tetap melihat katalog', (tester) async {
    await _pump(tester, _FakeRequest(bags: const [], role: 'customer'));
    expect(find.byType(BagCatalogPage), findsOneWidget);
    expect(find.byType(MyBagsPage), findsNothing);
  });

  testWidgets('Chip status meminta ulang dengan ?status=', (tester) async {
    final request = _FakeRequest(bags: [
      _bag('a', 'Roti Pilihan'),
      _bag('b', 'Bento Sore', active: false),
    ]);
    await _pump(tester, request);

    await tester.tap(find.text('Nonaktif'));
    await tester.pumpAndSettle();

    expect(request.gets.last.queryParameters, {'status': 'inactive'});
    expect(find.text('Bento Sore'), findsOneWidget);
    expect(find.text('Roti Pilihan'), findsNothing);
  });

  testWidgets('Stok berubah langsung lalu mengikuti server', (tester) async {
    final request = _FakeRequest(bags: [_bag('a', 'Roti Pilihan')]);
    await _pump(tester, request);

    await tester.tap(find.byTooltip('Tambah stok'));
    await tester.pump();
    expect(find.text('Stok 5'), findsOneWidget); // sebelum server menjawab
    await tester.pumpAndSettle();

    expect(request.posts.single.$2, {'delta': 1});
    expect(find.text('Stok 5'), findsOneWidget);
    expect(find.text('Aktif · Kuota 5'), findsOneWidget);
  });

  testWidgets('Ketukan cepat tidak membuat angka stok melompat mundur',
      (tester) async {
    final request = _FakeRequest(bags: [_bag('a', 'Roti Pilihan')])
      ..heldStock = [];
    await _pump(tester, request);

    await tester.tap(find.byTooltip('Tambah stok'));
    await tester.pump();
    await tester.tap(find.byTooltip('Tambah stok'));
    await tester.pump();
    expect(find.text('Stok 6'), findsOneWidget);

    // Jawaban pertama (stok 5) datang saat permintaan kedua belum selesai.
    request.heldStock![0].complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Stok 6'), findsOneWidget);

    request.heldStock![1].complete();
    await tester.pumpAndSettle();
    expect(find.text('Stok 6'), findsOneWidget);
  });

  testWidgets('Stok dikembalikan dan pesan tampil jika gagal', (tester) async {
    final request = _FakeRequest(
      bags: [_bag('a', 'Roti Pilihan')],
      failWrites: true,
    );
    await _pump(tester, request);

    await tester.tap(find.byTooltip('Kurangi stok'));
    await tester.pumpAndSettle();

    expect(find.text('Stok 4'), findsOneWidget);
    expect(find.text('Stok tidak boleh negatif.'), findsOneWidget);
  });

  testWidgets('Tombol kurangi nonaktif saat stok 0', (tester) async {
    await _pump(tester, _FakeRequest(bags: [_bag('a', 'Roti', stock: 0)]));
    final minus = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.remove),
    );
    expect(minus.onPressed, isNull);
  });

  testWidgets('Saklar katalog optimistic dan bisa gagal', (tester) async {
    final request = _FakeRequest(bags: [_bag('a', 'Roti Pilihan')]);
    await _pump(tester, request);

    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(find.text('Nonaktif · Kuota 4'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(request.posts.single.$2, {'is_active': false});
    expect(find.text('Paket disembunyikan dari katalog.'), findsOneWidget);

    request.failWrites = true;
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('Nonaktif · Kuota 4'), findsOneWidget);
    expect(find.text('Surprise Bag tidak ditemukan.'), findsOneWidget);
  });

  testWidgets('Hapus butuh konfirmasi lalu paket hilang', (tester) async {
    final request = _FakeRequest(
      bags: [_bag('a', 'Roti Pilihan')],
      deleteReply: {
        'deleted': true,
        'deactivated': false,
        'message': 'Surprise Bag "Roti Pilihan" berhasil dihapus.',
      },
    );
    await _pump(tester, request);

    await tester.tap(find.byTooltip('Aksi paket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus paket'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus paket?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(request.postedTo('/delete/'), isEmpty);

    await tester.tap(find.byTooltip('Aksi paket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus paket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(request.postedTo('/delete/'), ['/api/surprise-bags/a/delete/']);
    expect(find.text('Roti Pilihan'), findsNothing);
    expect(
      find.text('Surprise Bag "Roti Pilihan" berhasil dihapus.'),
      findsOneWidget,
    );
  });

  testWidgets('Paket yang punya pesanan dinonaktifkan, bukan dihapus',
      (tester) async {
    await _pump(
      tester,
      _FakeRequest(
        bags: [_bag('a', 'Roti Pilihan')],
        deleteReply: {
          'deleted': false,
          'deactivated': true,
          'message': 'Paket "Roti Pilihan" dinonaktifkan.',
        },
      ),
    );

    await tester.tap(find.byTooltip('Aksi paket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus paket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Roti Pilihan'), findsOneWidget);
    expect(find.text('Nonaktif · Kuota 4'), findsOneWidget);
    expect(find.text('Paket "Roti Pilihan" dinonaktifkan.'), findsOneWidget);
  });

  testWidgets('Belum punya paket menampilkan pesan kosong', (tester) async {
    await _pump(tester, _FakeRequest(bags: const []));
    expect(
      find.text(
        'Belum ada Surprise Bag. Paket yang kamu buat akan muncul di sini.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Layar kecil + huruf 2x tidak overflow', (tester) async {
    await _pump(
      tester,
      _FakeRequest(bags: [
        _bag('a', 'Paket Roti Pilihan Hari Ini dengan Nama Sangat Panjang'),
        _bag('b', 'Bento Sore', active: false),
      ]),
      size: const Size(320, 640),
      textScale: 2,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
