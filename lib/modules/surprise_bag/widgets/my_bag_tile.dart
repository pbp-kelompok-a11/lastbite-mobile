import 'package:flutter/material.dart';

import '../models/surprise_bag.dart';
import 'bag_catalog_card.dart';
import 'bag_styles.dart';

/// Satu baris di My Bags: info paket, pengatur stok (−/+), saklar tampil
/// di katalog, dan menu edit / hapus.
class MyBagTile extends StatelessWidget {
  const MyBagTile({
    super.key,
    required this.bag,
    required this.onStockDelta,
    required this.onActiveChanged,
    required this.onEdit,
    required this.onDelete,
    this.onTap,
    this.busy = false,
  });

  final SurpriseBag bag;
  final ValueChanged<int> onStockDelta;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  /// Sedang menghapus: semua kontrol dikunci.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final muted = BagStyles.body.copyWith(color: BagStyles.muted, fontSize: 12);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BagStyles.cardRadius,
          side: BorderSide(color: BagStyles.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BagPhoto(url: bag.imageUrl, width: 64, height: 64),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bag.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: BagStyles.body.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${bag.isActive ? 'Aktif' : 'Nonaktif'}'
                            ' · Kuota ${bag.stock}',
                            style: muted.copyWith(
                              color: bag.isActive
                                  ? BagStyles.green
                                  : BagStyles.muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            [
                              formatRupiah(bag.discountedPrice),
                              if (bag.pickupLabel.isNotEmpty) bag.pickupLabel,
                            ].join(' · '),
                            style: muted,
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Aksi paket',
                      enabled: !busy,
                      icon: const Icon(Icons.more_vert, color: BagStyles.ink),
                      onSelected: (value) {
                        if (value == 'edit') onEdit();
                        if (value == 'delete') onDelete();
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, color: BagStyles.ink),
                              SizedBox(width: 8),
                              Text('Edit paket'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline,
                                  color: BagStyles.danger),
                              SizedBox(width: 8),
                              Text('Hapus paket'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Wrap: di layar sempit saklar turun ke baris berikutnya.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    _StockStepper(
                      stock: bag.stock,
                      enabled: !busy,
                      onDelta: onStockDelta,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text('Tampil di katalog', style: muted),
                        ),
                        Switch(
                          value: bag.isActive,
                          activeTrackColor: BagStyles.green,
                          onChanged: busy ? null : onActiveChanged,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StockStepper extends StatelessWidget {
  const _StockStepper({
    required this.stock,
    required this.enabled,
    required this.onDelta,
  });

  final int stock;
  final bool enabled;
  final ValueChanged<int> onDelta;

  @override
  Widget build(BuildContext context) {
    final style = IconButton.styleFrom(
      backgroundColor: BagStyles.pill,
      foregroundColor: BagStyles.ink,
      disabledBackgroundColor: BagStyles.line,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Kurangi stok',
          style: style,
          icon: const Icon(Icons.remove, size: 18),
          onPressed: enabled && stock > 0 ? () => onDelta(-1) : null,
        ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Text(
              'Stok $stock',
              textAlign: TextAlign.center,
              style: BagStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Tambah stok',
          style: style,
          icon: const Icon(Icons.add, size: 18),
          onPressed: enabled ? () => onDelta(1) : null,
        ),
      ],
    );
  }
}
