import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/home/screens/home_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/manage_store_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/merchant_store_page.dart';
import 'package:lastbite_mobile/modules/order/screens/order_page.dart';
import 'package:lastbite_mobile/widgets/app_bottom_nav.dart';
import 'package:lastbite_mobile/widgets/app_drawer.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

/// CookieRequest palsu: path yang tidak terdaftar dijawab dengan daftar kosong.
class _FakeRequest extends CookieRequest {
  _FakeRequest({String? role, this.responses = const {}}) {
    if (role != null) {
      loggedIn = true;
      jsonData = {'username': 'tester', 'role': role};
    }
  }

  final Map<String, dynamic> responses;

  @override
  Future<dynamic> get(String url) async {
    final path = Uri.parse(url).path;
    return responses.containsKey(path) ? responses[path] : <dynamic>[];
  }
}

Widget _app(CookieRequest request) {
  return Provider<CookieRequest>.value(
    value: request,
    child: const MaterialApp(home: HomePage()),
  );
}

/// Layar tinggi supaya seluruh isi halaman langsung terlihat.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(2400, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('bar bawah tetap ada di halaman modul dan bisa kembali',
      (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app(_FakeRequest()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Toko'));
    await tester.pumpAndSettle();

    expect(find.byType(MerchantStorePage), findsOneWidget);
    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(MerchantStorePage), findsNothing);
  });

  testWidgets('menu Toko untuk merchant membuka Kelola toko', (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app(_FakeRequest(
      role: 'merchant',
      responses: {
        '/api/merchant-stores/my/': {'store': null},
      },
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Toko'));
    await tester.pumpAndSettle();

    expect(find.byType(ManageStorePage), findsOneWidget);
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('halaman Order tidak mendapat bar bawah ganda', (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app(_FakeRequest(role: 'customer')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesanan'));
    await tester.pumpAndSettle();

    expect(find.byType(OrderPage), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
  });

  testWidgets('panel akun memakai desain baru', (tester) async {
    _useTallScreen(tester);
    await tester.pumpWidget(_app(_FakeRequest(role: 'merchant', responses: {
      '/api/merchant-stores/my/': {'store': null},
    })));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Akun'));
    await tester.pumpAndSettle();

    expect(find.byType(AppDrawer), findsOneWidget);
    expect(find.text('Halo, tester'), findsWidgets);
    expect(find.text('Merchant'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Logout'), findsOneWidget);
  });
}