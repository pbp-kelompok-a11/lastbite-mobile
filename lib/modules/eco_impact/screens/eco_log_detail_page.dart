import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/impact_log.dart';
import '../services/eco_impact_service.dart';
import '../widgets/eco_delete_bottom_sheet.dart';
import '../widgets/eco_impact_theme.dart';
import '../widgets/eco_metric_grid.dart';
import 'eco_log_form_page.dart';

/// Halaman detail satu catatan ImpactLog.
/// Memastikan catatan otomatis dari pesanan bersifat read-only (imutabel),
/// sedangkan catatan manual dapat diubah atau dihapus oleh pemiliknya.
class EcoLogDetailPage extends StatefulWidget {
  final ImpactLog log;

  const EcoLogDetailPage({super.key, required this.log});

  @override
  State<EcoLogDetailPage> createState() => _EcoLogDetailPageState();
}

class _EcoLogDetailPageState extends State<EcoLogDetailPage> {
  late ImpactLog _log;
  bool _isDeleting = false;
  bool _hasModified = false;

  @override
  void initState() {
    super.initState();
    _log = widget.log;
  }

  /// Meminta konfirmasi pengguna lalu menghapus log manual dari backend.
  Future<void> _handleDelete() async {
    final bool confirmed = await showEcoDeleteBottomSheet(
      context,
      foodName: _log.foodName,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      final request = context.read<CookieRequest>();
      await EcoImpactService(request).deleteLog(_log.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan berhasil dihapus.')),
      );
      Navigator.pop(context, true);
    } on EcoImpactException catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus catatan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String subtitle = _log.isOrder
        ? '${_log.formattedDate} · ${_log.storeName}'
        : '${_log.formattedDate} · Dicatat manual';

    final String shortOrderCode = _log.orderId != null && _log.orderId!.length >= 8
        ? '#LB-${_log.orderId!.substring(0, 4).toUpperCase()} · '
        : '';

    final String sourceSubtitle = _log.isOrder
        ? '$shortOrderCode${_log.quantity} paket'
        : '${_log.quantity} paket${_log.notes.trim().isNotEmpty ? ' · ${_log.notes.trim()}' : ''}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, _hasModified);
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
            onPressed: () => Navigator.pop(context, _hasModified),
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Text(_log.foodName, style: EcoImpactTheme.displayTitle),
              const SizedBox(height: 4),
              Text(subtitle, style: EcoImpactTheme.bodyMuted),
              const SizedBox(height: 16),
              // Banner penanda asal catatan (Otomatis vs Manual)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: EcoImpactTheme.cardDecoration(
                  color: EcoImpactTheme.softGreen,
                  borderColor: EcoImpactTheme.softGreenBorder,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _log.isOrder ? 'Otomatis dari pesanan' : 'Catatan manual',
                      style: EcoImpactTheme.sectionTitle.copyWith(
                        fontSize: 15,
                        color: EcoImpactTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sourceSubtitle,
                      style: EcoImpactTheme.bodyMuted.copyWith(
                        color: EcoImpactTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              EcoMetricGrid(
                foodKg: _log.foodWeightKg,
                carbonKg: _log.carbonPreventedKg,
                moneySaved: _log.moneySaved,
                equivalentKm: _log.equivalentKm,
                decimalPlaces: 2,
              ),
              const SizedBox(height: 16),
              if (_log.isOrder)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: EcoImpactTheme.cardDecoration(),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: EcoImpactTheme.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Catatan otomatis mengikuti pesanan yang telah selesai dan tidak dapat diubah.',
                          style: EcoImpactTheme.bodyMuted.copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: FilledButton(
                          onPressed: _isDeleting
                            ? null
                            : () async {
                                final updated = await Navigator.push<ImpactLog>(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => EcoLogFormPage(existingLog: _log),
                                ),
                                );
                                if (updated != null && mounted) {
                                setState(() {
                                    _log = updated;
                                    _hasModified = true;
                                });
                                }
                            },
                          style: FilledButton.styleFrom(
                            backgroundColor: EcoImpactTheme.primaryGreen,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Edit catatan',
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: FilledButton(
                          onPressed: _isDeleting ? null : _handleDelete,
                          style: FilledButton.styleFrom(
                            backgroundColor: EcoImpactTheme.softGreen,
                            foregroundColor: EcoImpactTheme.primaryGreen,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isDeleting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: EcoImpactTheme.primaryGreen,
                                  ),
                                )
                              : const Text(
                                  'Hapus catatan',
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}