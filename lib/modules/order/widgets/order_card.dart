import 'package:flutter/material.dart';

import '../models/order.dart';
import 'order_design.dart';

String orderPrice(num amount) {
  final parts = amount.toStringAsFixed(2).split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return parts.last == '00' ? 'Rp$whole' : 'Rp$whole,${parts.last}';
}

String pickupHours(String start, String end) =>
    '${start.split(':').take(2).join('.')}–${end.split(':').take(2).join('.')}';

String orderStatusLabel(OrderStatus status) => switch (status) {
      OrderStatus.pending => 'Menunggu diproses',
      OrderStatus.ready => 'Siap diambil',
      OrderStatus.completed => 'Selesai',
      OrderStatus.cancelled => 'Dibatalkan',
    };

class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    this.isMerchant = false,
    this.onTap,
  });

  final Order order;
  final bool isMerchant;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final date = DateUtils.isSameDay(order.pickupDate, DateTime.now())
        ? 'Hari ini'
        : MaterialLocalizations.of(context).formatCompactDate(order.pickupDate);
    final account = isMerchant ? order.customerName : order.merchantName;
    final reference = order.id.split('-').first.toUpperCase();
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: OrderPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                      child: Text(orderStatusLabel(order.status),
                          style: orderSmall)),
                  const SizedBox(width: 8),
                  Text('#$reference',
                      style: orderSmall.copyWith(color: orderMuted)),
                ],
              ),
              const SizedBox(height: 8),
              Text(order.foodName, style: orderStrong),
              const SizedBox(height: 8),
              Text(
                  [
                    if (account.isNotEmpty) account,
                    '${order.quantity} paket',
                  ].join(' · '),
                  style: orderBody),
              const SizedBox(height: 8),
              Text('$date, ${pickupHours(order.pickupStart, order.pickupEnd)}',
                  style: orderSmall),
              const SizedBox(height: 12),
              OrderValueRow('Total', orderPrice(order.totalPrice),
                  labelStyle: orderSmall),
            ],
          ),
        ),
      ),
    );
  }
}

class OrderValueRow extends StatelessWidget {
  const OrderValueRow(this.label, this.value,
      {super.key, this.labelStyle = orderBody});

  final String label;
  final String value;
  final TextStyle labelStyle;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(label, style: labelStyle)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(value, textAlign: TextAlign.end, style: orderStrong)),
        ],
      );
}
