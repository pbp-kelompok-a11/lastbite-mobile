/// Merepresentasikan satu batang data emisi karbon pada grafik tren bulanan.
class MonthlyTrend {
  final String label; // Nama bulan singkat, misal "Nov", "Des"
  final double carbonKg; // Total CO2 dicegah pada bulan tersebut
  final int percent; // Persentase tinggi batang relatif terhadap bulan tertinggi (0-100)

  const MonthlyTrend({
    required this.label,
    required this.carbonKg,
    required this.percent,
  });

  /// Mengonversi objek JSON tiap bulan dari backend menjadi MonthlyTrend.
  factory MonthlyTrend.fromJson(Map<String, dynamic> json) {
    return MonthlyTrend(
      label: (json['label'] ?? '').toString(),
      carbonKg: (json['carbon_kg'] as num?)?.toDouble() ?? 0.0,
      percent: (json['percent'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Menyimpan progres level gamifikasi pengguna yang dihitung langsung di backend
/// agar tidak bisa dimanipulasi dari sisi klien.
class GamificationLevel {
  final int number;
  final String name;
  final String description;
  final int currentBags;
  final int targetBags;
  final int progressPct;

  const GamificationLevel({
    required this.number,
    required this.name,
    required this.description,
    required this.currentBags,
    required this.targetBags,
    required this.progressPct,
  });

  /// Mengonversi bagian 'level' dari response summary API.
  factory GamificationLevel.fromJson(Map<String, dynamic> json) {
    return GamificationLevel(
      number: (json['number'] as num?)?.toInt() ?? 1,
      name: (json['name'] ?? 'Seedling Saver').toString(),
      description: (json['description'] ?? '').toString(),
      currentBags: (json['current_bags'] as num?)?.toInt() ?? 0,
      targetBags: (json['target_bags'] as num?)?.toInt() ?? 5,
      progressPct: (json['progress_pct'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Model utama ringkasan statistik Eco Impact untuk periode tertentu ('weekly' / 'monthly').
class ImpactSummary {
  final double totalFoodKg;
  final double totalCarbonKg;
  final double totalMoneySaved;
  final String moneySavedDisplay;
  final int totalBagsCount;
  final int equivalentKm;
  final String period;
  final List<MonthlyTrend> monthlyTrend;
  final GamificationLevel level;

  const ImpactSummary({
    required this.totalFoodKg,
    required this.totalCarbonKg,
    required this.totalMoneySaved,
    required this.moneySavedDisplay,
    required this.totalBagsCount,
    required this.equivalentKm,
    required this.period,
    required this.monthlyTrend,
    required this.level,
  });

  /// Mem-parsing seluruh response JSON dari /api/eco-impact/summary/.
  factory ImpactSummary.fromJson(Map<String, dynamic> json) {
    final rawTrend = (json['monthly_trend'] as List<dynamic>?) ?? [];
    final rawLevel =
        (json['level'] as Map<String, dynamic>?) ?? <String, dynamic>{};

    return ImpactSummary(
      totalFoodKg: (json['total_food_kg'] as num?)?.toDouble() ?? 0.0,
      totalCarbonKg: (json['total_carbon_kg'] as num?)?.toDouble() ?? 0.0,
      totalMoneySaved: (json['total_money_saved'] as num?)?.toDouble() ?? 0.0,
      moneySavedDisplay: (json['money_saved_display'] ?? '0').toString(),
      totalBagsCount: (json['total_bags_count'] as num?)?.toInt() ?? 0,
      equivalentKm: (json['equivalent_km'] as num?)?.toInt() ?? 0,
      period: (json['period'] ?? 'monthly').toString(),
      monthlyTrend: rawTrend
          .whereType<Map<String, dynamic>>()
          .map(MonthlyTrend.fromJson)
          .toList(),
      level: GamificationLevel.fromJson(rawLevel),
    );
  }
}