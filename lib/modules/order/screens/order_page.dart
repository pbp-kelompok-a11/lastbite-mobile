import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../models/order.dart';
import '../services/order_api.dart';
import '../widgets/order_card.dart';
import '../widgets/order_design.dart';
import 'order_detail_page.dart';
import 'reservation_page.dart';

class OrderPage extends StatelessWidget {
  const OrderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<CookieRequest>();
    final role = session.jsonData['role'];
    final merchant = role == 'merchant';
    return OrderScaffold(
      title: merchant ? 'Pesanan masuk' : 'Pesanan',
      mainPage: true,
      body: !session.loggedIn
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text('Masuk untuk melihat dan mengelola pesanan.',
                    style: orderBody),
                const SizedBox(height: 16),
                OrderButton('Masuk',
                    onPressed: () => AuthService.openLogin(context)),
              ],
            )
          : switch (role) {
              'customer' || 'merchant' => _OrderList(
                  session: session,
                  isMerchant: merchant,
                ),
              _ => const Center(
                  child: Text('Order tersedia untuk customer dan merchant.',
                      style: orderBody),
                ),
            },
    );
  }
}

enum _OrderFilter {
  active('Aktif'),
  pending('Pending'),
  ready('Siap diambil'),
  history('Riwayat');

  const _OrderFilter(this.label);
  final String label;

  bool includes(OrderStatus status) => switch (this) {
        active => status.isActive,
        pending => status == OrderStatus.pending,
        ready => status == OrderStatus.ready,
        history => !status.isActive,
      };
}

class _OrderList extends StatefulWidget {
  const _OrderList({required this.session, required this.isMerchant});

  final CookieRequest session;
  final bool isMerchant;

  @override
  State<_OrderList> createState() => _OrderListState();
}

class _OrderListState extends State<_OrderList> {
  late final OrderApi _api;
  late Future<List<Order>> _orders;
  late _OrderFilter _filter;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _api = OrderApi(widget.session);
    _orders = _api.fetchOrders();
    _filter = widget.isMerchant ? _OrderFilter.pending : _OrderFilter.active;
  }

  Future<void> _refresh() async {
    final orders = _api.fetchOrders();
    setState(() {
      _orders = orders;
    });
    try {
      await orders;
    } catch (_) {
      // FutureBuilder menampilkan kegagalan.
    }
  }

  Future<void> _open(Widget page, {bool booking = false}) async {
    if (_opening) return;
    _opening = true;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final updated = await Navigator.push<Order>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (!mounted) return;
    _opening = false;
    if (updated == null) return;
    setState(() {
      _filter = switch (updated.status) {
        OrderStatus.completed || OrderStatus.cancelled => _OrderFilter.history,
        OrderStatus.ready when widget.isMerchant => _OrderFilter.ready,
        _ => _OrderFilter.active,
      };
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(booking
              ? 'Reservasi berhasil dibuat.'
              : 'Status pesanan diperbarui: ${orderStatusLabel(updated.status)}.')));
    await _refresh();
  }

  void _detail(Order order) => _open(
        OrderDetailPage(order: order, api: _api, isMerchant: widget.isMerchant),
      );

  @override
  Widget build(BuildContext context) {
    final filters = widget.isMerchant
        ? [_OrderFilter.pending, _OrderFilter.ready, _OrderFilter.history]
        : [_OrderFilter.active, _OrderFilter.history];
    return FutureBuilder(
      future: _orders,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState != ConnectionState.done;
        final orders = snapshot.data
                ?.where((order) => _filter.includes(order.status))
                .toList() ??
            [];
        if (_filter == _OrderFilter.active) {
          final ready = orders
              .where((order) => order.status == OrderStatus.ready)
              .toList();
          orders.removeWhere((order) => order.status == OrderStatus.ready);
          orders.insertAll(0, ready);
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            children: [
              if (!widget.isMerchant) ...[
                const Text('Pesanan saya', style: orderTitle),
                const SizedBox(height: 16),
              ],
              Wrap(
                spacing: 12,
                children: [
                  for (final filter in filters)
                    ChoiceChip(
                      label: Text(filter.label),
                      selected: filter == _filter,
                      labelStyle: orderSmall.copyWith(
                        color: filter == _filter ? Colors.white : orderInk,
                      ),
                      showCheckmark: false,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      selectedColor: orderGreen,
                      backgroundColor: Colors.white,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (loading) const LinearProgressIndicator(),
              if (!loading && snapshot.hasError) ...[
                Text(orderError(snapshot.error!), style: orderBody),
                TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: orderGreen,
                      textStyle: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.merge(orderBody),
                    ),
                    onPressed: _refresh,
                    child: const Text('Muat ulang pesanan')),
              ],
              if (!loading && !snapshot.hasError && orders.isEmpty)
                OrderPanel(
                  color: orderPill,
                  child: Text(
                    _filter == _OrderFilter.history
                        ? 'Belum ada riwayat pesanan.'
                        : 'Belum ada pesanan pada status ini.',
                    style: orderBody,
                  ),
                ),
              if (!loading && !snapshot.hasError)
                for (final order in orders) ...[
                  OrderCard(
                    key: ValueKey(order.id),
                    order: order,
                    isMerchant: widget.isMerchant,
                    onTap: () => _detail(order),
                  ),
                  if (order.status.isActive &&
                      (widget.isMerchant ||
                          order.status == OrderStatus.ready)) ...[
                    const SizedBox(height: 16),
                    OrderButton(
                      widget.isMerchant
                          ? (order.status == OrderStatus.pending
                              ? 'Kelola pesanan'
                              : 'Verifikasi pickup')
                          : 'Lihat kode pickup',
                      onPressed: () => _detail(order),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              if (!widget.isMerchant && _filter == _OrderFilter.active) ...[
                const SizedBox(height: 12),
                OrderButton(
                  'Reservasi Surprise Bag',
                  onPressed: () =>
                      _open(ReservationPage(api: _api), booking: true),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
