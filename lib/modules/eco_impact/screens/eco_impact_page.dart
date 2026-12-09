import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/screens/login_page.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../models/impact_log.dart';
import '../models/impact_summary.dart';
import '../services/eco_impact_service.dart';
import '../widgets/eco_impact_theme.dart';
import '../widgets/eco_level_card.dart';
import '../widgets/eco_metric_grid.dart';
import '../widgets/eco_period_filter.dart';
import '../widgets/eco_state_views.dart';
import '../widgets/eco_trend_chart.dart';
import 'eco_history_page.dart';
import 'eco_log_form_page.dart';

/// Halaman utama Dashboard Eco Impact (Impact Journal & Green Wallet).
/// Menampilkan ringkasan metrik periode, grafik tren karbon, level gamifikasi,
/// serta akses menuju riwayat dan pencatatan manual.
class EcoImpactPage extends StatefulWidget {
  const EcoImpactPage({super.key});

  @override
  State<EcoImpactPage> createState() => _EcoImpactPageState();
}

class _EcoImpactPageState extends State<EcoImpactPage> {
  String _selectedPeriod = 'monthly'; // Default tampilkan 30 hari terakhir
  ImpactSummary? _summary;
  bool _isLoading = true;
  String? _errorMessage;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Panggil fetch pertama kali saat context sudah siap membawa CookieRequest
    if (!_initialized) {
      _initialized = true;
      _loadSummary();
    }
  }

  /// Mengambil data ringkasan Eco Impact dari backend Django sesuai periode aktif.
  Future<void> _loadSummary() async {
    final request = context.read<CookieRequest>();
    if (!request.loggedIn) {
      setState(() {
        _summary = null;
        _isLoading = false;
        _errorMessage = null;
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final service = EcoImpactService(request);
      final summary = await service.fetchSummary(period: _selectedPeriod);
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } on EcoImpactException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Tidak dapat terhubung ke server. Periksa koneksi Anda.';
        _isLoading = false;
      });
    }
  }

  /// Mengganti periode ('weekly'/'monthly') lalu memuat ulang metrik secara asinkron.
  void _onPeriodChanged(String period) {
    if (period == _selectedPeriod) return;
    setState(() => _selectedPeriod = period);
    _loadSummary();
  }

  /// Menyalin teks ringkasan pencapaian pengguna ke clipboard untuk dibagikan.
  Future<void> _shareAchievement() async {
    final summary = _summary;
    if (summary == null) return;

    final String shareText =
        'Aku sudah menyelamatkan ${summary.totalBagsCount} bag makanan '
        '(${EcoImpactTheme.formatDecimalId(summary.totalFoodKg)} kg), '
        'mencegah ${EcoImpactTheme.formatDecimalId(summary.totalCarbonKg)} kg CO2, '
        'dan berhemat ${EcoImpactTheme.formatRupiah(summary.totalMoneySaved)} '
        'di LastBite! Levelku sekarang: ${summary.level.name}.';

    await Clipboard.setData(ClipboardData(text: shareText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ringkasan pencapaian disalin ke clipboard!'),
      ),
    );
  }

  String _subtitleText(ImpactSummary? summary) {
    final String range =
        _selectedPeriod == 'weekly' ? '7 hari terakhir' : '30 hari terakhir';
    final int bags = summary?.totalBagsCount ?? 0;
    return '$range · $bags bag terselamatkan';
  }

  @override
  Widget build(BuildContext context) {
    final request = context.watch<CookieRequest>();
    if (request.loggedIn &&
        _summary == null &&
        !_isLoading &&
        _errorMessage == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadSummary();
      });
    }

    return Scaffold(
      backgroundColor: EcoImpactTheme.pageBackground,
      appBar: AppHeader(
        title: 'Eco Impact',
        actions: [
          if (_summary != null)
            IconButton(
              onPressed: _shareAchievement,
              tooltip: 'Bagikan pencapaian',
              icon: const Icon(Icons.share_outlined, size: 20),
              style: IconButton.styleFrom(
                backgroundColor: EcoImpactTheme.softGreen,
                foregroundColor: EcoImpactTheme.darkGreen,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
        ],
      ),
      drawer: const AppDrawer(currentId: 'eco_impact'),
      body: SafeArea(
        child: RefreshIndicator(
          color: EcoImpactTheme.primaryGreen,
          onRefresh: _loadSummary,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              const Text('Eco Impact', style: EcoImpactTheme.displayTitle),
              const SizedBox(height: 4),
              Text(
                _subtitleText(_summary),
                style: EcoImpactTheme.bodyMuted,
              ),
              const SizedBox(height: 16),
              EcoPeriodFilter(
                selectedPeriod: _selectedPeriod,
                onPeriodChanged: _onPeriodChanged,
              ),
              const SizedBox(height: 16),
              if (!request.loggedIn)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: EcoImpactTheme.cardDecoration(),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: EcoImpactTheme.softGreen,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.lock_outline_rounded,
                          color: EcoImpactTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Silakan login terlebih dahulu',
                        style: EcoImpactTheme.sectionTitle,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Masuk dengan akun Customer untuk melihat statistik dampak dan mencatat penyelamatan makananmu.',
                        style: EcoImpactTheme.bodyMuted,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const LoginPage(),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: EcoImpactTheme.primaryGreen,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Masuk sekarang',
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else if (_isLoading)
                const EcoLoadingView()
              else if (_errorMessage != null)
                EcoErrorView(
                  message: _errorMessage!,
                  onRetry: _loadSummary,
                )
              else if (_summary != null) ...[
                EcoMetricGrid(
                  foodKg: _summary!.totalFoodKg,
                  carbonKg: _summary!.totalCarbonKg,
                  moneySaved: _summary!.totalMoneySaved,
                  equivalentKm: _summary!.equivalentKm,
                ),
                const SizedBox(height: 14),
                EcoTrendChart(trends: _summary!.monthlyTrend),
                const SizedBox(height: 14),
                EcoLevelCard(level: _summary!.level),
                const SizedBox(height: 14),
                _HistoryNavCard(
                  onTap: () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            EcoHistoryPage(initialPeriod: _selectedPeriod),
                      ),
                    );
                    if (changed == true && mounted) {
                      _loadSummary();
                    }
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: () async {
                      final created = await Navigator.push<ImpactLog>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EcoLogFormPage(),
                        ),
                      );
                      if (created != null && mounted) {
                        _loadSummary();
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: EcoImpactTheme.primaryGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Tambah catatan manual',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ] else
                const EcoLoadingView(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu tombol navigasi menuju halaman daftar Riwayat Dampak.
class _HistoryNavCard extends StatelessWidget {
  final VoidCallback onTap;

  const _HistoryNavCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: EcoImpactTheme.cardBackground,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: EcoImpactTheme.cardDecoration(),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: EcoImpactTheme.softGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: EcoImpactTheme.primaryGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Riwayat dampak',
                      style: EcoImpactTheme.sectionTitle.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Lihat catatan pada periode ini',
                      style: EcoImpactTheme.bodyMuted.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: EcoImpactTheme.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
