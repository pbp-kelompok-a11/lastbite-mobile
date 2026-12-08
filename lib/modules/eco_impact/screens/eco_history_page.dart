import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/impact_log.dart';
import '../services/eco_impact_service.dart';
import '../widgets/eco_impact_theme.dart';
import '../widgets/eco_log_card.dart';
import '../widgets/eco_period_filter.dart';
import '../widgets/eco_state_views.dart';
import 'eco_log_detail_page.dart';
import 'eco_log_form_page.dart';

/// Halaman daftar riwayat catatan Eco Impact berdasarkan periode yang dipilih.
class EcoHistoryPage extends StatefulWidget {
  final String initialPeriod;

  const EcoHistoryPage({super.key, this.initialPeriod = 'monthly'});

  @override
  State<EcoHistoryPage> createState() => _EcoHistoryPageState();
}

class _EcoHistoryPageState extends State<EcoHistoryPage> {
  late String _selectedPeriod;
  List<ImpactLog> _logs = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _initialized = false;
  bool _hasChanged = false; // Menandai jika ada perubahan data agar dashboard ikut refresh

  @override
  void initState() {
    super.initState();
    _selectedPeriod = widget.initialPeriod;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadLogs();
    }
  }

  /// Mengambil daftar riwayat log dari endpoint DRF sesuai periode aktif.
  Future<void> _loadLogs() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final request = context.read<CookieRequest>();
      final service = EcoImpactService(request);
      final logs = await service.fetchLogs(period: _selectedPeriod);
      if (!mounted) return;
      setState(() {
        _logs = logs;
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
        _errorMessage = 'Gagal memuat riwayat dampak.';
        _isLoading = false;
      });
    }
  }

  void _onPeriodChanged(String period) {
    if (period == _selectedPeriod) return;
    setState(() => _selectedPeriod = period);
    _loadLogs();
  }

  String _subtitleText() {
    final String range =
        _selectedPeriod == 'weekly' ? '7 hari terakhir' : '30 hari terakhir';
    return '$range · ${_logs.length} catatan';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, _hasChanged);
        }
      },
      child: Scaffold(
        backgroundColor: EcoImpactTheme.pageBackground,
        appBar: AppBar(
          backgroundColor: EcoImpactTheme.pageBackground,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: EcoImpactTheme.textPrimary,
            ),
            onPressed: () => Navigator.pop(context, _hasChanged),
          ),
          title: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: EcoImpactTheme.softGreen,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Eco Impact',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: EcoImpactTheme.primaryGreen,
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: RefreshIndicator(
            color: EcoImpactTheme.primaryGreen,
            onRefresh: _loadLogs,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                const Text(
                  'Riwayat dampak',
                  style: EcoImpactTheme.displayTitle,
                ),
                const SizedBox(height: 4),
                Text(_subtitleText(), style: EcoImpactTheme.bodyMuted),
                const SizedBox(height: 16),
                EcoPeriodFilter(
                  selectedPeriod: _selectedPeriod,
                  onPeriodChanged: _onPeriodChanged,
                ),
                const SizedBox(height: 16),
                if (_isLoading)
                  const EcoLoadingView()
                else if (_errorMessage != null)
                  EcoErrorView(
                    message: _errorMessage!,
                    onRetry: _loadLogs,
                  )
                else if (_logs.isEmpty)
                  const EcoEmptyView()
                else
                  ..._logs.map(
                    (log) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ImpactLogCard(
                        log: log,
                        onTap: () async {
                            final changed = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                builder: (_) => EcoLogDetailPage(log: log),
                                ),
                            );
                            if (changed == true && mounted) {
                                _hasChanged = true;
                                _loadLogs();
                            }
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => Navigator.pop(context, _hasChanged),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kembali ke Eco Impact',
                          style: EcoImpactTheme.sectionTitle.copyWith(
                            fontSize: 14,
                            color: EcoImpactTheme.primaryGreen,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: EcoImpactTheme.primaryGreen,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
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
                            _hasChanged = true;
                            _loadLogs();
                        }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: EcoImpactTheme.primaryGreen,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Tambah catatan',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}