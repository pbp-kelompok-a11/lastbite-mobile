import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/auth/screens/login_page.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('Halaman login menampilkan form', (tester) async {
    await tester.pumpWidget(wrapTestApp(const LoginPage()));

    expect(find.text('Masuk'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });

  testWidgets('Login dengan field kosong menampilkan validasi', (tester) async {
    await tester.pumpWidget(wrapTestApp(const LoginPage()));

    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Username wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
  });

  testWidgets('Label di atas kolom dan tombol masuk di atas keyboard',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(347, 670);
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrapTestApp(const LoginPage()));

    final usernameLabel = find.text('Username');
    final usernameField = find.byType(TextFormField).first;
    final submit = find.widgetWithText(FilledButton, 'Masuk');
    expect(tester.getBottomLeft(usernameLabel).dy,
        lessThan(tester.getTopLeft(usernameField).dy));
    expect(tester.getBottomLeft(submit).dy, lessThanOrEqualTo(410));
    expect(submit.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
