import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/app_theme.dart';
import '../models/order.dart';
import '../services/order_api.dart';
import '../widgets/order_card.dart';

class ReservationPage extends StatefulWidget {
  const ReservationPage({super.key, required this.api});

  final OrderApi api;

  @override
  State<ReservationPage> createState() => _ReservationPageState();
}

class _ReservationPageState extends State<ReservationPage> {
  late Future<List<ReservableBag>> _bags;
  bool _selecting = false;

  @override
  void initState() {
    super.initState();
    _bags = widget.api.fetchBags();
  }

  Future<void> _refresh() async {
    final bags = widget.api.fetchBags();
    setState(() {
      _bags = bags;
    });
    try {
      await bags;
    } catch (_) {
      // FutureBuilder menampilkan kegagalan.
    }
  }

  Future<void> _select(ReservableBag bag) async {
    if (_selecting) return;
    _selecting = true;
    final order = await showDialog<Order>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReservationDialog(api: widget.api, bag: bag),
    );
    if (!mounted) return;
    _selecting = false;
    if (order != null) Navigator.pop(context, order);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservasi Surprise Bag'),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Perbarui paket',
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder(
          future: _bags,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: _refresh,
                  child: Text(
                    '${orderError(snapshot.error!)}\nMuat ulang paket',
                  ),
                ),
              );
            }
            final bags = snapshot.data!;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  if (bags.isEmpty)
                    const Text('Belum ada Surprise Bag yang tersedia.'),
                  for (final bag in bags)
                    Card.outlined(
                      child: ListTile(
                        leading: const Icon(Icons.shopping_bag_outlined),
                        title: Text(bag.name),
                        subtitle: Text(
                          [
                            if (bag.merchantName.isNotEmpty) bag.merchantName,
                            '${orderPrice(bag.price)} per paket · Sisa ${bag.stock}',
                            'Pickup hari ini · ${pickupHours(bag.pickupStart, bag.pickupEnd)}',
                          ].join('\n'),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _select(bag),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ReservationDialog extends StatefulWidget {
  const _ReservationDialog({required this.api, required this.bag});

  final OrderApi api;
  final ReservableBag bag;

  @override
  State<_ReservationDialog> createState() => _ReservationDialogState();
}

class _ReservationDialogState extends State<_ReservationDialog> {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController(text: '1');
  final _keys = <int, String>{};
  bool _submitting = false;
  bool _uncertain = false;
  String? _error;

  int get _max => min(widget.bag.stock, 100);

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    final quantity = int.parse(_quantity.text);
    final key = _keys.putIfAbsent(quantity, _reservationKey);
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final order = await widget.api.reserve(widget.bag, quantity, key);
      if (mounted) Navigator.pop(context, order);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _uncertain = error is! OrderApiException;
        _error = _uncertain
            ? 'Hasil reservasi belum terkonfirmasi. Coba kirim ulang dengan jumlah yang sama, atau cek Pesanan Aktif sebelum membuat reservasi baru.'
            : orderError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = int.tryParse(_quantity.text);
    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.bag.name),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pickup hari ini · ${pickupHours(widget.bag.pickupStart, widget.bag.pickupEnd)}',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantity,
                readOnly: _submitting || _uncertain,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: AppTheme.input(
                  label: 'Jumlah paket',
                  hint: '1–$_max',
                ),
                validator: (value) {
                  final quantity = int.tryParse(value ?? '');
                  if (quantity == null || quantity < 1 || quantity > _max) {
                    return 'Masukkan jumlah antara 1 dan $_max.';
                  }
                  return null;
                },
                onChanged: (_) => setState(() => _error = null),
              ),
              if (count != null && count >= 1 && count <= _max)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('Total ${orderPrice(widget.bag.price * count)}'),
                ),
              if (_error case final message?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _submitting ? null : () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Mengirim…' : 'Reservasi'),
          ),
        ],
      ),
    );
  }
}

String _reservationKey() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  // UUID v4 dengan varian RFC 9562.
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex =
      bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
