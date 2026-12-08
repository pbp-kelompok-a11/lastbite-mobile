import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/eco_impact/models/impact_log.dart';
import 'package:lastbite_mobile/modules/eco_impact/models/impact_summary.dart';
import 'package:lastbite_mobile/modules/eco_impact/screens/eco_log_detail_page.dart';
import 'package:lastbite_mobile/modules/eco_impact/widgets/eco_level_card.dart';
import 'package:lastbite_mobile/modules/eco_impact/widgets/eco_metric_grid.dart';
import 'package:lastbite_mobile/modules/eco_impact/widgets/eco_period_filter.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('EcoPeriodFilter memicu callback saat chip ditekan', (tester) async {
    String current = 'monthly';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EcoPeriodFilter(
            selectedPeriod: current,
            onPeriodChanged: (val) => current = val,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Minggu'));
    expect(current, 'weekly');
  });

  testWidgets('EcoMetricGrid & EcoLevelCard menampilkan metrik terformat',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              EcoMetricGrid(
                foodKg: 2.4,
                carbonKg: 6.0,
                moneySaved: 140000,
                equivalentKm: 24,
              ),
              EcoLevelCard(
                level: GamificationLevel(
                  number: 2,
                  name: 'Food Rescuer',
                  description: 'Mantap!',
                  currentBags: 8,
                  targetBags: 12,
                  progressPct: 67,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('2,4 kg'), findsOneWidget);
    expect(find.text('6,0 kg'), findsOneWidget);
    expect(find.text('Rp140.000'), findsOneWidget);
    expect(find.text('24 km'), findsOneWidget);
    expect(find.text('Food Rescuer'), findsOneWidget);
    expect(find.text('8/12 bag'), findsOneWidget);
  });

  testWidgets('EcoLogDetailPage menyembunyikan tombol edit/hapus untuk log order',
      (tester) async {
    final orderLog = ImpactLog(
      id: '11111111-1111-1111-1111-111111111111',
      foodName: 'Surprise Bag Roti',
      quantity: 1,
      originalPrice: 40000,
      discountedPrice: 20000,
      source: 'order',
      sourceDisplay: 'Order (Otomatis)',
      orderId: '22222222-2222-2222-2222-222222222222',
      notes: '',
      storeName: 'Roti Senja',
      foodWeightKg: 0.3,
      moneySaved: 20000,
      carbonPreventedKg: 0.75,
      formattedDate: '28 November 2026',
      createdAt: DateTime(2026, 11, 28),
    );

    await tester.pumpWidget(
      Provider<CookieRequest>(
        create: (_) => CookieRequest(),
        child: MaterialApp(home: EcoLogDetailPage(log: orderLog)),
      ),
    );

    expect(find.text('Otomatis dari pesanan'), findsOneWidget);
    expect(find.text('Edit catatan'), findsNothing);
    expect(find.text('Hapus catatan'), findsNothing);
  });

  testWidgets('EcoLogDetailPage menampilkan tombol edit/hapus untuk log manual',
      (tester) async {
    final manualLog = ImpactLog(
      id: '33333333-3333-3333-3333-333333333333',
      foodName: 'Roti dari tetangga',
      quantity: 2,
      originalPrice: 20000,
      discountedPrice: 10000,
      source: 'manual',
      sourceDisplay: 'Manual',
      notes: 'Roti sisa acara RT',
      storeName: 'Roti sisa acara RT',
      foodWeightKg: 0.6,
      moneySaved: 20000,
      carbonPreventedKg: 1.5,
      formattedDate: '26 November 2026',
      createdAt: DateTime(2026, 11, 26),
    );

    await tester.pumpWidget(
      Provider<CookieRequest>(
        create: (_) => CookieRequest(),
        child: MaterialApp(home: EcoLogDetailPage(log: manualLog)),
      ),
    );

    expect(find.text('Catatan manual'), findsOneWidget);
    expect(find.text('Edit catatan'), findsOneWidget);
    expect(find.text('Hapus catatan'), findsOneWidget);
  });
}