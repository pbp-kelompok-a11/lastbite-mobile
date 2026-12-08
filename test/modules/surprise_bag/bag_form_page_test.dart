import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/merchant_store/services/photo_picker.dart';
import 'package:lastbite_mobile/modules/surprise_bag/models/surprise_bag.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/bag_form_page.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/my_bags_page.dart';
import 'package:lastbite_mobile/modules/surprise_bag/services/surprise_bag_api.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

/// Gambar PNG 1x1 piksel yang valid.
final _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

Future<PickedPhoto?> _pickTinyPng() async =>
    PickedPhoto(bytes: _tinyPng, name: 'paket.png');

Future<PickedPhoto?> _pickHugePhoto() async => PickedPhoto(
      bytes: Uint8List(PickedPhoto.maxBytes + 1),
      name: 'besar.jpg',
    );

Map<String, dynamic> _bagJson({
  String id = 'a',
  String name = 'Roti Pilihan',
  int discounted = 20000,
  int stock = 4,
  String start = '18:00',
  String end = '20:00',
  bool active = true,
}) =>
    {
      'id': id,
      'name': name,
      'description': 'Roti manis dan pastry sisa etalase hari ini.',
      'category': 'bakery',
      'category_label': 'Bakery & Pastry',
      'original_price': 40000.0,
      'discounted_price': discounted.toDouble(),
      'discount_percent': 50,
      'stock': stock,
      'pickup_start': start,
      'pickup_end': end,
      'image_url': null,
      'store_name': 'Roti Senja',
      'store_id': 3,
      'is_active': active,
      'is_available': active && stock > 0,
      'is_wishlisted': false,
      'distance_km': null,
    };

/// Server palsu: daftar My Bags + jawaban POST yang bisa diatur per path.
class _FakeRequest extends CookieRequest {
  _FakeRequest({this.mine = const [], this.replies = const {}}) {
    loggedIn = true;
    jsonData = {'username': 'toko', 'role': 'merchant'};
  }

  final List<Map<String, dynamic>> mine;
  final Map<String, Object?> replies;
  final List<(String, Map<String, dynamic>)> posts = [];

  @override
  Future<dynamic> get(String url) async => mine;

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    final path = Uri.parse(url).path;
    posts.add((path, jsonDecode(data as String) as Map<String, dynamic>));
    return replies[path];
  }
}

/// Halaman awal dengan tombol yang membuka form dan menyimpan hasilnya.
class _Host extends StatefulWidget {
  const _Host({this.bag, this.pickPhoto = _pickTinyPng});

  final SurpriseBag? bag;
  final PhotoPicker pickPhoto;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  BagSaveResult? result;
  bool closed = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(closed ? 'Form ditutup' : 'Host'),
            if (result != null) Text('Hasil: ${result!.message}'),
            FilledButton(
              onPressed: () async {
                final saved = await Navigator.of(context).push<BagSaveResult>(
                  MaterialPageRoute(
                    builder: (_) => BagFormPage(
                      bag: widget.bag,
                      pickPhoto: widget.pickPhoto,
                    ),
                  ),
                );
                setState(() {
                  result = saved;
                  closed = true;
                });
              },
              child: const Text('Buka form'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _pump(
  WidgetTester tester,
  CookieRequest request,
  Widget home, {
  Size size = const Size(800, 1800),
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

Future<void> _openForm(
  WidgetTester tester,
  CookieRequest request, {
  SurpriseBag? bag,
  PhotoPicker pickPhoto = _pickTinyPng,
  Size size = const Size(800, 1800),
  double textScale = 1,
}) async {
  await _pump(
    tester,
    request,
    _Host(bag: bag, pickPhoto: pickPhoto),
    size: size,
    textScale: textScale,
  );
  await tester.tap(find.text('Buka form'));
  await tester.pumpAndSettle();
}

Finder get _discountField =>
    find.widgetWithText(TextFormField, 'Harga diskon (Rp)');

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('form-submit')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('form-submit')));
  await tester.pumpAndSettle();
}

Future<void> _fillCreateForm(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('form-name')),
    'Paket Roti Manis Sore',
  );
  await tester.enterText(
    find.byKey(const Key('form-description')),
    'Roti manis dan pastry sisa etalase hari ini.',
  );
  await tester.enterText(
    find.byKey(const Key('form-original-price')),
    '40000',
  );
  await tester.enterText(_discountField, '20000');
  await tester.enterText(find.byKey(const Key('form-stock')), '5');
  await tester.pump();
}

void main() {
  testWidgets('Form kosong tidak dikirim dan menandai kolom wajib',
      (tester) async {
    final request = _FakeRequest();
    await _openForm(tester, request);

    expect(find.text('Tambah Surprise Bag'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('form-stock')), '');
    await _submit(tester);

    expect(request.posts, isEmpty);
    expect(find.text('Nama paket wajib diisi.'), findsOneWidget);
    expect(
      find.text('Ceritakan isi paket kira-kira apa saja.'),
      findsOneWidget,
    );
    expect(find.text('Harga normal wajib diisi.'), findsOneWidget);
    expect(find.text('Harga diskon wajib diisi.'), findsOneWidget);
    expect(find.text('Stok wajib diisi.'), findsOneWidget);
    expect(
      find.text('Periksa kembali isian yang ditandai merah.'),
      findsOneWidget,
    );
  });

  testWidgets('Diskon di luar 30–50% langsung ditolak', (tester) async {
    await _openForm(tester, _FakeRequest());

    await tester.enterText(
      find.byKey(const Key('form-original-price')),
      '40000',
    );
    await tester.enterText(_discountField, '30000');
    await tester.pump();
    expect(
      find.text('Diskon harus di antara 30–50% (sekarang 25%).'),
      findsOneWidget,
    );

    await tester.enterText(_discountField, '20000');
    await tester.pump();
    expect(find.textContaining('Diskon harus di antara'), findsNothing);
    expect(find.textContaining('Diskon 50% dari Rp40.000.'), findsOneWidget);

    // Mengubah harga normal ikut mengecek ulang harga diskon.
    await tester.enterText(
      find.byKey(const Key('form-original-price')),
      '25000',
    );
    await tester.pump();
    expect(
      find.text('Diskon harus di antara 30–50% (sekarang 20%).'),
      findsOneWidget,
    );
  });

  testWidgets('Kolom angka hanya menerima digit', (tester) async {
    await _openForm(tester, _FakeRequest());
    await tester.enterText(find.byKey(const Key('form-stock')), '-3a');
    await tester.pump();
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('Tambah paket mengirim semua isian lalu menutup form',
      (tester) async {
    final request = _FakeRequest(
      replies: {
        '/api/surprise-bags/': {
          'bag': _bagJson(id: 'baru', name: 'Paket Roti Manis Sore'),
          'message': 'Surprise Bag "Paket Roti Manis Sore" berhasil dibuat.',
        },
      },
    );
    await _openForm(tester, request);

    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();
    expect(find.text('Batalkan foto baru'), findsOneWidget);
    await tester.tap(find.textContaining('Bakery & Pastry'));
    await _fillCreateForm(tester);
    await tester.tap(find.byKey(const Key('form-active')));
    await tester.pump();
    await _submit(tester);

    final (path, body) = request.posts.single;
    expect(path, '/api/surprise-bags/');
    expect(body['photo'], startsWith('data:image/png;base64,'));
    body.remove('photo');
    expect(body, {
      'name': 'Paket Roti Manis Sore',
      'description': 'Roti manis dan pastry sisa etalase hari ini.',
      'category': 'bakery',
      'original_price': 40000,
      'discounted_price': 20000,
      'stock': 5,
      'pickup_start': '18:00',
      'pickup_end': '20:00',
      'is_active': false,
    });
    expect(find.text('Form ditutup'), findsOneWidget);
    expect(
      find.text('Hasil: Surprise Bag "Paket Roti Manis Sore" berhasil dibuat.'),
      findsOneWidget,
    );
  });

  testWidgets('Error per kolom dari server tampil di kolomnya', (tester) async {
    final request = _FakeRequest(
      replies: {
        '/api/surprise-bags/': {
          'name': [
            'Pastikan field ini tidak memiliki lebih dari 100 karakter.'
          ],
          'discounted_price': ['Diskon harus di antara 30–50% (sekarang 60%).'],
        },
      },
    );
    await _openForm(tester, request);
    await _fillCreateForm(tester);
    await _submit(tester);

    expect(
      find.text('Pastikan field ini tidak memiliki lebih dari 100 karakter.'),
      findsOneWidget,
    );
    expect(
      find.text('Diskon harus di antara 30–50% (sekarang 60%).'),
      findsOneWidget,
    );
    // Ringkasan tampil di SnackBar dan di atas tombol.
    expect(
      find.text('Periksa kembali isian yang ditandai merah.'),
      findsNWidgets(2),
    );
    expect(find.text('Host'), findsNothing); // form tetap terbuka

    // Mengubah kolom menghapus error server kolom itu.
    await tester.enterText(find.byKey(const Key('form-name')), 'Paket Roti');
    await tester.pump();
    expect(
      find.text('Pastikan field ini tidak memiliki lebih dari 100 karakter.'),
      findsNothing,
    );
  });

  testWidgets('Edit hanya mengirim kolom yang boleh diubah', (tester) async {
    final request = _FakeRequest(
      replies: {
        '/api/surprise-bags/a/edit/': {
          'bag': _bagJson(discounted: 25000, stock: 9),
          'message': 'Surprise Bag "Roti Pilihan" berhasil diperbarui.',
        },
      },
    );
    await _openForm(
      tester,
      request,
      bag: SurpriseBag.fromJson(_bagJson()),
    );

    expect(find.text('Edit Surprise Bag'), findsOneWidget);
    expect(find.byKey(const Key('form-name')), findsNothing);
    expect(
        find.text('Bakery & Pastry · Harga normal Rp40.000'), findsOneWidget);

    await tester.enterText(_discountField, '25000');
    await tester.enterText(find.byKey(const Key('form-stock')), '9');
    await tester.pump();
    expect(find.textContaining('Diskon 38% dari Rp40.000.'), findsOneWidget);
    await _submit(tester);

    final (path, body) = request.posts.single;
    expect(path, '/api/surprise-bags/a/edit/');
    expect(body, {
      'discounted_price': 25000,
      'stock': 9,
      'pickup_start': '18:00',
      'pickup_end': '20:00',
      'is_active': true,
    });
    expect(find.text('Form ditutup'), findsOneWidget);
  });

  testWidgets('Jam selesai sebelum jam mulai ditolak', (tester) async {
    final request = _FakeRequest();
    await _openForm(
      tester,
      request,
      bag: SurpriseBag.fromJson(_bagJson(start: '20:00', end: '18:00')),
    );
    await _submit(tester);

    expect(request.posts, isEmpty);
    expect(
      find.text('Jam selesai pickup harus setelah jam mulai.'),
      findsOneWidget,
    );
  });

  testWidgets('Foto terlalu besar ditolak sebelum dikirim', (tester) async {
    await _openForm(tester, _FakeRequest(), pickPhoto: _pickHugePhoto);
    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Foto terlalu besar. Pilih foto lain (maksimal sekitar 1,8 MB).',
      ),
      findsOneWidget,
    );
    expect(find.text('Batalkan foto baru'), findsNothing);
  });

  testWidgets('Keluar saat isian belum disimpan minta konfirmasi',
      (tester) async {
    await _openForm(tester, _FakeRequest());
    await tester.enterText(find.byKey(const Key('form-name')), 'Paket Sore');
    await tester.pump();

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Buang perubahan?'), findsOneWidget);

    await tester.tap(find.text('Lanjut mengisi'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Surprise Bag'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buang'));
    await tester.pumpAndSettle();
    expect(find.text('Form ditutup'), findsOneWidget);
  });

  testWidgets('Keyboard muncul di layar kecil + huruf 2x tidak overflow',
      (tester) async {
    await _openForm(
      tester,
      _FakeRequest(),
      size: const Size(320, 640),
      textScale: 2,
    );
    await tester.scrollUntilVisible(find.byKey(const Key('form-name')), 200);
    await tester.showKeyboard(find.byKey(const Key('form-name')));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('form-submit')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('My Bags: tombol Tambah membuka form dan paket baru muncul',
      (tester) async {
    final request = _FakeRequest(
      mine: [_bagJson()],
      replies: {
        '/api/surprise-bags/': {
          'bag': _bagJson(id: 'baru', name: 'Paket Roti Manis Sore'),
          'message': 'Surprise Bag "Paket Roti Manis Sore" berhasil dibuat.',
        },
      },
    );
    await _pump(tester, request, const MyBagsPage());

    await tester.tap(find.byKey(const Key('my-bags-add')));
    await tester.pumpAndSettle();
    await _fillCreateForm(tester);
    await _submit(tester);

    expect(find.byType(BagFormPage), findsNothing);
    expect(find.text('Paket Roti Manis Sore'), findsOneWidget);
    expect(find.text('Roti Pilihan'), findsOneWidget);
    expect(
      find.text('Surprise Bag "Paket Roti Manis Sore" berhasil dibuat.'),
      findsOneWidget,
    );
  });

  testWidgets('My Bags: menu Edit memperbarui paket di daftar', (tester) async {
    final request = _FakeRequest(
      mine: [_bagJson()],
      replies: {
        '/api/surprise-bags/a/edit/': {
          'bag': _bagJson(stock: 9),
          'message': 'Surprise Bag "Roti Pilihan" berhasil diperbarui.',
        },
      },
    );
    await _pump(tester, request, const MyBagsPage());

    await tester.tap(find.byTooltip('Aksi paket'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit paket'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Surprise Bag'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('form-stock')), '9');
    await _submit(tester);

    expect(find.text('Aktif · Kuota 9'), findsOneWidget);
    expect(
      find.text('Surprise Bag "Roti Pilihan" berhasil diperbarui.'),
      findsOneWidget,
    );
  });
}
