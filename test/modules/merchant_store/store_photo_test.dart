import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/merchant_store/models/merchant_store.dart';
import 'package:lastbite_mobile/modules/merchant_store/models/store_form_data.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/store_form_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/services/photo_picker.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

const _editPath = '/api/merchant-stores/my/edit/';

/// Gambar PNG 1x1 piksel yang valid.
final _tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

/// CookieRequest palsu untuk akun merchant yang mencatat isi POST.
class _FakeRequest extends CookieRequest {
  _FakeRequest({this.postResponses = const {}}) {
    loggedIn = true;
    jsonData = {'username': 'penjual', 'role': 'merchant'};
  }

  final Map<String, dynamic> postResponses;
  final List<Map<String, dynamic>> bodies = [];

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    bodies.add(Map<String, dynamic>.from(jsonDecode(data as String) as Map));
    return postResponses[Uri.parse(url).path];
  }
}

Map<String, dynamic> _storeJson() {
  return {
    'id': 7,
    'name': 'Roti Senja',
    'address': 'Jl. Margonda Raya No. 18, Beji, Depok',
    'phone': '081200001024',
    'opening_time': '10:00',
    'closing_time': '20:00',
    'is_active': true,
    'photo': null,
  };
}

Map<String, dynamic> _savedResponse() {
  return {
    'store': _storeJson(),
    'message': 'Profil toko berhasil diperbarui.',
    'warning': null,
  };
}

Future<PickedPhoto?> _pickTinyPng() async {
  return PickedPhoto(bytes: _tinyPng, name: 'toko.png');
}

Future<PickedPhoto?> _pickHugePhoto() async {
  return PickedPhoto(
    bytes: Uint8List(PickedPhoto.maxBytes + 1),
    name: 'besar.jpg',
  );
}

Future<PickedPhoto?> _cancelPicker() async => null;

/// Buka form Edit di atas halaman kosong, supaya form bisa ditutup
/// (Navigator.pop) setelah berhasil menyimpan.
Future<void> _openForm(
  WidgetTester tester,
  CookieRequest request,
  PhotoPicker picker,
) async {
  await tester.pumpWidget(
    Provider<CookieRequest>.value(
      value: request,
      child: const MaterialApp(home: Scaffold(body: Text('Halaman awal'))),
    ),
  );
  Navigator.of(tester.element(find.text('Halaman awal'))).push(
    MaterialPageRoute<StoreSaveResult>(
      builder: (_) => StoreFormPage(
        store: MerchantStore.fromJson(_storeJson()),
        pickPhoto: picker,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Layar tinggi supaya seluruh form langsung terlihat.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(2400, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  test('foto diubah menjadi data URL sesuai jenis file', () {
    final png = PickedPhoto(bytes: Uint8List.fromList([1, 2, 3]), name: 'a.PNG');
    expect(png.toDataUrl(), 'data:image/png;base64,AQID');

    final jpg = PickedPhoto(bytes: Uint8List.fromList([1, 2, 3]), name: 'b.jpg');
    expect(jpg.toDataUrl(), startsWith('data:image/jpeg;base64,'));

    final webp = PickedPhoto(bytes: Uint8List.fromList([1]), name: 'c.webp');
    expect(webp.toDataUrl(), startsWith('data:image/webp;base64,'));

    expect(png.isTooLarge, isFalse);
    expect(
      PickedPhoto(bytes: Uint8List(PickedPhoto.maxBytes + 1), name: 'x.jpg')
          .isTooLarge,
      isTrue,
    );
  });

  test('field photo hanya dikirim jika ada foto baru', () {
    const base = StoreFormData(
      name: 'Roti Senja',
      description: '',
      address: 'Jl. Margonda Raya No. 18',
      phone: '081200001024',
      businessEmail: '',
      openingTime: '10:00',
      closingTime: '20:00',
    );
    expect(base.toJson().containsKey('photo'), isFalse);

    const withPhoto = StoreFormData(
      name: 'Roti Senja',
      description: '',
      address: 'Jl. Margonda Raya No. 18',
      phone: '081200001024',
      businessEmail: '',
      openingTime: '10:00',
      closingTime: '20:00',
      photo: 'data:image/png;base64,AQID',
    );
    expect(withPhoto.toJson()['photo'], 'data:image/png;base64,AQID');
  });

  testWidgets('foto baru ikut terkirim saat menyimpan', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(postResponses: {_editPath: _savedResponse()});
    await _openForm(tester, request, _pickTinyPng);

    expect(find.text('Pilih foto'), findsOneWidget);
    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();

    expect(find.text('Ganti foto'), findsOneWidget);
    expect(find.text('Batalkan foto baru'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    final photo = request.bodies.single['photo'] as String;
    expect(photo, startsWith('data:image/png;base64,'));
    expect(base64Decode(photo.split(',').last), _tinyPng);
    expect(find.byType(StoreFormPage), findsNothing);
    expect(find.text('Halaman awal'), findsOneWidget);
  });

  testWidgets('membatalkan foto baru tidak mengirim foto', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(postResponses: {_editPath: _savedResponse()});
    await _openForm(tester, request, _pickTinyPng);

    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batalkan foto baru'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih foto'), findsOneWidget);
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    expect(request.bodies.single.containsKey('photo'), isFalse);
  });

  testWidgets('foto terlalu besar ditolak sebelum dikirim', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest();
    await _openForm(tester, request, _pickHugePhoto);

    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();

    expect(
      find.text('Foto terlalu besar. Pilih foto lain (maksimal sekitar 1,8 MB).'),
      findsOneWidget,
    );
    expect(find.text('Batalkan foto baru'), findsNothing);
    expect(request.bodies, isEmpty);
  });

  testWidgets('membatalkan galeri tidak mengubah apa pun', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest();
    await _openForm(tester, request, _cancelPicker);

    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih foto'), findsOneWidget);
    expect(find.text('Batalkan foto baru'), findsNothing);
  });

  testWidgets('pesan error foto dari server tampil', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      postResponses: {
        _editPath: {
          'photo': ['File harus berupa gambar (JPG, PNG, atau WEBP).'],
        },
      },
    );
    await _openForm(tester, request, _pickTinyPng);

    await tester.tap(find.text('Pilih foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    expect(
      find.text('File harus berupa gambar (JPG, PNG, atau WEBP).'),
      findsOneWidget,
    );
    expect(find.byType(StoreFormPage), findsOneWidget);
  });
}