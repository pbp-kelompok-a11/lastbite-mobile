import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/core/app_navigator.dart';
import 'package:lastbite_mobile/home/screens/home_page.dart';
import 'package:lastbite_mobile/modules/module_registry.dart';
import 'package:lastbite_mobile/modules/community/screens/community_page.dart';
import 'package:lastbite_mobile/modules/eco_impact/screens/eco_impact_page.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/merchant_store_page.dart';
import 'package:lastbite_mobile/modules/order/screens/order_page.dart';
import 'package:lastbite_mobile/modules/surprise_bag/screens/surprise_bag_page.dart';
import 'package:lastbite_mobile/widgets/app_bottom_nav.dart';
import 'package:lastbite_mobile/widgets/app_drawer.dart';
import 'package:lastbite_mobile/widgets/app_header.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

class _EmptyFeedRequest extends CookieRequest {
  @override
  Future<dynamic> get(String url) async => {
        'page': 1,
        'total_pages': 1,
        'results': [],
      };
}

void main() {
  testWidgets('Beranda menampilkan menu bawah dan bisa membuka modul',
      (tester) async {
    await tester.pumpWidget(Provider<CookieRequest>(
      create: (_) => _EmptyFeedRequest(),
      child: const MaterialApp(home: HomePage()),
    ));
    await tester.pumpAndSettle();

    // Menu bawah untuk Guest sesuai Figma.
    for (final label in ['Beranda', 'Paket', 'Toko', 'Komunitas']) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('Paket'));
    await tester.pumpAndSettle();

    expect(find.byType(SurpriseBagPage), findsOneWidget);
    expect(find.text('Cari nama paket atau makanan'), findsOneWidget);
  });

  testWidgets('Drawer membuka kelima halaman dan kembali ke Beranda',
      (tester) async {
    await tester.pumpWidget(Provider<CookieRequest>(
      create: (_) => _EmptyFeedRequest(),
      child: const MaterialApp(home: HomePage()),
    ));
    const pageTypes = [
      SurpriseBagPage,
      OrderPage,
      MerchantStorePage,
      CommunityPage,
      EcoImpactPage,
    ];

    for (var i = 0; i < appModules.length; i++) {
      if (i == 0) {
        tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
      } else {
        await tester.tap(find.byTooltip('Menu akun dan modul'));
      }
      await tester.pumpAndSettle();
      final menu = find.descendant(
        of: find.byType(AppDrawer),
        matching: find.widgetWithText(ListTile, appModules[i].title),
      );
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();

      expect(find.byType(pageTypes[i]), findsOneWidget);
      expect(find.byType(AppHeader), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    expect(find.text('Silakan login terlebih dahulu'), findsOneWidget);
    expect(find.text('Minggu'), findsNothing);
    await tester.tap(find.byTooltip('Menu akun dan modul'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Beranda'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(EcoImpactPage), findsNothing);
  });

  testWidgets('Navbar Customer membuka dan menyorot tab kelima modul',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Provider<CookieRequest>(
      create: (_) => _EmptyFeedRequest()
        ..loggedIn = true
        ..jsonData = {'username': 'tester', 'role': 'customer'},
      child: const MaterialApp(home: HomePage()),
    ));
    await tester.pumpAndSettle();

    final navbar = find.byType(AppBottomNav);
    for (final (label, id) in [
      ('Paket', 'surprise_bag'),
      ('Toko', 'merchant_store'),
      ('Pesanan', 'order'),
      ('Komunitas', 'community'),
      ('Dampak', 'eco_impact'),
    ]) {
      final tab = find.descendant(of: navbar, matching: find.text(label));
      await tester.tap(tab);
      await tester.pumpAndSettle();

      expect(tester.widget<AppBottomNav>(navbar).currentId, id);
      expect(find.byType(AppHeader), findsOneWidget);
      expect(find.byTooltip('Kembali'), findsOneWidget);
      expect(
        find.ancestor(
          of: tab,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.selected == true,
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Makanan diselamatkan'), findsOneWidget);
    expect(find.text('Silakan login terlebih dahulu'), findsNothing);
  });

  for (final module in appModules) {
    testWidgets('${module.title} mendukung layar kecil dan tombol Back',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(Provider<CookieRequest>(
        create: (_) => _EmptyFeedRequest(),
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(2),
            ),
            child: child!,
          ),
          home: const HomePage(),
        ),
      ));
      // Buka melalui navigasi asli tanpa bergantung posisi kartu di layar kecil.
      final context = tester.element(find.byType(HomePage));
      AppNavigator.openModule(Navigator.of(context), module);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final back = find.descendant(
        of: find.byType(AppHeader),
        matching: find.byIcon(Icons.arrow_back),
      );
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
    });
  }
}
