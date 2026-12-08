import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/eco_impact/models/impact_log.dart';
import 'package:lastbite_mobile/modules/eco_impact/models/impact_summary.dart';

void main() {
  group('ImpactLog model tests', () {
    test('mem-parsing JSON log otomatis dari order dengan benar', () {
      final log = ImpactLog.fromJson({
        'id': '11111111-1111-1111-1111-111111111111',
        'food_name': 'Roti Pilihan Hari Ini',
        'quantity': 2,
        'original_price': '40000.00',
        'discounted_price': '20000.00',
        'source': 'order',
        'source_display': 'Order (Otomatis)',
        'order_id': '22222222-2222-2222-2222-222222222222',
        'notes': '',
        'store_name': 'Roti Senja',
        'food_weight_kg': 0.6,
        'money_saved': 40000.0,
        'carbon_prevented_kg': 1.5,
        'formatted_date': '28 November 2026',
        'created_at': '2026-11-28T10:00:00Z',
      });

      expect(log.isOrder, isTrue);
      expect(log.isManual, isFalse);
      expect(log.storeName, 'Roti Senja');
      expect(log.equivalentKm, 6);
      expect(log.shortDate, '28 Nov');
    });

    test('menghasilkan payload form yang bersih saat toFormPayload dipanggil', () {
      final payload = ImpactLog.toFormPayload(
        foodName: '  Croissant Almond  ',
        quantity: 2,
        originalPrice: 25000,
        discountedPrice: 15000,
        notes: '  Bakery Maju  ',
      );

      expect(payload['food_name'], 'Croissant Almond');
      expect(payload['quantity'], 2);
      expect(payload['original_price'], '25000');
      expect(payload['discounted_price'], '15000');
      expect(payload['notes'], 'Bakery Maju');
    });
  });

  group('ImpactSummary model tests', () {
    test('mem-parsing JSON summary, tren bulanan, dan level gamifikasi', () {
      final summary = ImpactSummary.fromJson({
        'total_food_kg': 2.4,
        'total_carbon_kg': 6.0,
        'total_money_saved': 140000.0,
        'money_saved_display': '140 rb',
        'total_bags_count': 8,
        'equivalent_km': 24,
        'period': 'monthly',
        'monthly_trend': [
          {'label': 'Nov', 'carbon_kg': 4.5, 'percent': 75},
          {'label': 'Des', 'carbon_kg': 6.0, 'percent': 100},
        ],
        'level': {
          'number': 2,
          'name': 'Food Rescuer',
          'description': 'Sedikit lagi menuju Waste Warrior!',
          'current_bags': 8,
          'target_bags': 12,
          'progress_pct': 67,
        },
      });

      expect(summary.totalFoodKg, 2.4);
      expect(summary.totalCarbonKg, 6.0);
      expect(summary.equivalentKm, 24);
      expect(summary.monthlyTrend.length, 2);
      expect(summary.monthlyTrend.last.percent, 100);
      expect(summary.level.name, 'Food Rescuer');
      expect(summary.level.progressPct, 67);
    });
  });
}