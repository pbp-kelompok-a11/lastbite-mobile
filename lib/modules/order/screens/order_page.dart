import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../../../core/app_theme.dart';
import '../../../widgets/app_drawer.dart';
import '../models/order.dart';
import '../services/order_api.dart';
import '../widgets/order_card.dart';
import 'reservation_page.dart';

class OrderPage extends StatelessWidget {
  const OrderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<CookieRequest>();
    final role = session.jsonData['role'];
    return Scaffold(
      appBar: AppBar(title: const Text('Order')),
      drawer: const AppDrawer(currentId: 'order'),
      body: SafeArea(
        child: !session.loggedIn
            ? ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const Text('Masuk untuk melihat dan mengelola pesanan.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => AuthService.openLogin(context),
                    child: const Text('Masuk'),
                  ),
                ],
              )
            : switch (role) {
                'customer' || 'merchant' => _OrderList(
                    session: session,
                    isMerchant: role == 'merchant',
                  ),
                _ => const Center(
                    child: Text('Order tersedia untuk customer dan merchant.'),
                  ),
              },
      ),
    );
  }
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
  bool _history = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _api = OrderApi(widget.session);
    _orders = _api.fetchOrders();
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

  void _notice(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _book() async {
    final order = await Navigator.push<Order>(
      context,
      MaterialPageRoute(builder: (_) => ReservationPage(api: _api)),
    );
    if (!mounted || order == null) return;
    setState(() => _history = false);
    _notice('Reservasi berhasil dibuat.');
    await _refresh();
  }

  Future<void> _showPickupCode(Order order) async {
    setState(() => _busy = true);
    try {
      final code = await _api.pickupCode(order);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Kode pickup'),
          content: SelectableText(
            code,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) _notice(orderError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _perform(Order order, OrderAction action) async {
    String? code;
    if (action == OrderAction.cancel) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Batalkan pesanan?'),
          content: Text(order.foodName),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Batalkan pesanan'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    } else if (action == OrderAction.complete) {
      code = await showDialog<String>(
        context: context,
        builder: (_) => const _PickupVerificationDialog(),
      );
      if (code == null) return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final updated = await _api.update(order, action, code: code);
      if (!mounted) return;
      setState(() => _history = !updated.status.isActive);
      _notice('Status pesanan diperbarui: ${updated.status.label}.');
    } catch (error) {
      if (mounted) _notice(orderError(error));
    } finally {
      if (mounted) {
        await _refresh();
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _orders,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState != ConnectionState.done;
        final history = _history;
        final orders = snapshot.data
                ?.where((order) => order.status.isActive != history)
                .toList() ??
            [];
        return RefreshIndicator(
          onRefresh: _busy ? () async {} : _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(
                    label: const Text('Pesanan aktif'),
                    selected: !history,
                    onSelected: (_) => setState(() => _history = false),
                  ),
                  ChoiceChip(
                    label: const Text('Riwayat pesanan'),
                    selected: history,
                    onSelected: (_) => setState(() => _history = true),
                  ),
                  IconButton(
                    onPressed: _busy || loading ? null : _refresh,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Perbarui pesanan',
                  ),
                ],
              ),
              if (!widget.isMerchant)
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _book,
                    icon: const Icon(Icons.add),
                    label: const Text('Reservasi Surprise Bag'),
                  ),
                ),
              const SizedBox(height: 16),
              if (loading || _busy) const LinearProgressIndicator(),
              if (!loading && snapshot.hasError)
                Text(orderError(snapshot.error!)),
              if (!loading && !snapshot.hasError && orders.isEmpty)
                Text(
                  history
                      ? 'Belum ada riwayat pesanan.'
                      : 'Belum ada pesanan aktif.',
                ),
              if (!loading && !snapshot.hasError)
                for (final order in orders)
                  OrderCard(
                    key: ValueKey(order.id),
                    order: order,
                    isMerchant: widget.isMerchant,
                    enabled: !_busy,
                    onAction: (action) => _perform(order, action),
                    onPickupCode: () => _showPickupCode(order),
                  ),
            ],
          ),
        );
      },
    );
  }
}

class _PickupVerificationDialog extends StatefulWidget {
  const _PickupVerificationDialog();

  @override
  State<_PickupVerificationDialog> createState() =>
      _PickupVerificationDialogState();
}

class _PickupVerificationDialogState extends State<_PickupVerificationDialog> {
  final _form = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _verify() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _controller.text.trim().toUpperCase());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Verifikasi pickup'),
      content: Form(
        key: _form,
        child: TextFormField(
          controller: _controller,
          maxLength: 8,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9a-fA-F]')),
          ],
          decoration: AppTheme.input(label: 'Kode dari customer'),
          validator: (value) =>
              RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(value ?? '')
                  ? null
                  : 'Masukkan 8 karakter kode pickup.',
          onFieldSubmitted: (_) => _verify(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Kembali'),
        ),
        FilledButton(onPressed: _verify, child: const Text('Verifikasi')),
      ],
    );
  }
}
