import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/order/screens/order_page.dart';
import 'package:lastbite_mobile/widgets/app_bottom_nav.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class _OrderRequest extends CookieRequest {
  _OrderRequest(String role) {
    loggedIn = true;
    jsonData = {'username': 'tester', 'role': role};
  }

  String status = 'pending';
  Map<String, dynamic>? lastPayload;

  Map<String, Object> get order => {
        'id': 'order-1',
        'food_name': 'Paket roti',
        'customer_name': 'customer1',
        'quantity': 2,
        'total_price': '24000.00',
        'status': status,
        'pickup_date': '2026-12-07',
        'pickup_start': '18:00:00',
        'pickup_end': '20:00:00',
      };

  @override
  Future<dynamic> get(String url) async {
    if (url.endsWith('/pickup-code/')) return {'pickup_code': 'A1B2C3D4'};
    if (url.endsWith('/surprise-bags/')) {
      return [
        {
          'id': 'bag-1',
          'name': 'Paket roti',
          'merchant_name': 'Toko roti',
          'stock': 3,
          'discounted_price': '12000.00',
          'pickup_start': '18:00:00',
          'pickup_end': '20:00:00',
        }
      ];
    }
    return status == 'unreserved' ? [] : [order];
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    lastPayload = jsonDecode(data as String) as Map<String, dynamic>;
    status =
        switch (Uri.parse(url).pathSegments.where((s) => s.isNotEmpty).last) {
      'orders' => 'pending',
      'cancel' => 'cancelled',
      'ready' => 'ready_to_pickup',
      'complete' => 'completed',
      _ => throw StateError('Unexpected order URL'),
    };
    return order;
  }
}

Future<void> _open(WidgetTester tester, CookieRequest request) async {
  await tester.pumpWidget(
    Provider<CookieRequest>.value(
      value: request,
      child: const MaterialApp(home: OrderPage()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label).hitTestable();
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(target.last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Customer bisa reservasi, melihat kode, dan membatalkan',
      (tester) async {
    final request = _OrderRequest('customer')..status = 'unreserved';
    await _open(tester, request);
    final navbar = find.byType(AppBottomNav);
    expect(navbar, findsOneWidget);
    expect(find.descendant(of: navbar, matching: find.text('Dampak')),
        findsOneWidget);
    await _tap(tester, 'Reservasi Surprise Bag');
    await _tap(tester, 'Paket roti');
    await tester.enterText(find.byType(TextFormField), '2');
    await tester.pumpAndSettle();
    await _tap(tester, 'Konfirmasi reservasi');

    expect(request.lastPayload?['quantity'], 2);
    expect(request.lastPayload?['surprise_bag'], 'bag-1');
    expect(request.lastPayload?['reservation_key'], hasLength(36));
    expect(find.text('Menunggu diproses'), findsOneWidget);
    await _tap(tester, 'Paket roti');
    expect(find.text('A1B2C3D4'), findsOneWidget);

    await _tap(tester, 'Batalkan pesanan');
    await tester.tap(find.widgetWithText(FilledButton, 'Batalkan pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Lihat kode pickup'), findsNothing);
  });

  testWidgets('Merchant menyiapkan pesanan dan memverifikasi kode pickup',
      (tester) async {
    final request = _OrderRequest('merchant');
    await _open(tester, request);
    final navbar = find.byType(AppBottomNav);
    expect(navbar, findsOneWidget);
    for (final label in [
      'Beranda',
      'Toko',
      'My Bags',
      'Pesanan',
      'Komunitas'
    ]) {
      expect(find.descendant(of: navbar, matching: find.text(label)),
          findsOneWidget);
    }
    expect(find.descendant(of: navbar, matching: find.text('Dampak')),
        findsNothing);
    expect(find.text('Reservasi Surprise Bag'), findsNothing);
    expect(find.text('Kode pickup'), findsNothing);
    await _tap(tester, 'Kelola pesanan');
    await _tap(tester, 'Tandai siap diambil');
    expect(find.text('Siap diambil'), findsWidgets);
    await _tap(tester, 'Verifikasi pickup');
    await tester.enterText(find.byType(TextFormField), 'a1b2c3d4');
    await _tap(tester, 'Verifikasi & selesaikan');
    expect(request.lastPayload?['pickup_code'], 'A1B2C3D4');
    expect(find.text('Selesai'), findsOneWidget);
  });
}
