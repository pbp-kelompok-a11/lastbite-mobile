import 'package:flutter/material.dart';

import '../models/order.dart';

String orderPrice(num amount) {
  final parts = amount.toStringAsFixed(2).split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return parts.last == '00' ? 'Rp$whole' : 'Rp$whole,${parts.last}';
}

String pickupHours(String start, String end) =>
    '${start.split(':').take(2).join(':')}–${end.split(':').take(2).join(':')}';

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.isMerchant,
    required this.enabled,
    required this.onAction,
    required this.onPickupCode,
  });

  final Order order;
  final bool isMerchant;
  final bool enabled;
  final ValueChanged<OrderAction> onAction;
  final VoidCallback onPickupCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = order.status;
    final (background, foreground) = switch (status) {
      OrderStatus.pending => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      OrderStatus.ready => (colors.primaryContainer, colors.onPrimaryContainer),
      OrderStatus.completed => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
      OrderStatus.cancelled => (
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant,
        ),
    };
    final pickupDate =
        MaterialLocalizations.of(context).formatCompactDate(order.pickupDate);
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(order.foodName, style: theme.textTheme.titleMedium),
            if (isMerchant && order.customerName.isNotEmpty)
              Text('Customer: ${order.customerName}'),
            const SizedBox(height: 8),
            Chip(
              label: Text(status.label, style: TextStyle(color: foreground)),
              backgroundColor: background,
              side: BorderSide.none,
            ),
            Text('${order.quantity} paket · ${orderPrice(order.totalPrice)}'),
            Text(
              'Pickup $pickupDate · ${pickupHours(order.pickupStart, order.pickupEnd)}',
            ),
            if (status.isActive) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (!isMerchant)
                    OutlinedButton.icon(
                      onPressed: enabled ? onPickupCode : null,
                      icon: const Icon(Icons.pin_outlined),
                      label: const Text('Kode pickup'),
                    ),
                  if (!isMerchant && status == OrderStatus.pending)
                    TextButton(
                      onPressed:
                          enabled ? () => onAction(OrderAction.cancel) : null,
                      child: Text(OrderAction.cancel.label),
                    ),
                  if (isMerchant)
                    FilledButton(
                      onPressed: enabled
                          ? () => onAction(
                                status == OrderStatus.pending
                                    ? OrderAction.ready
                                    : OrderAction.complete,
                              )
                          : null,
                      child: Text(
                        (status == OrderStatus.pending
                                ? OrderAction.ready
                                : OrderAction.complete)
                            .label,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
