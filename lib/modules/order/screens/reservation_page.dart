import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api_config.dart';
import '../models/order.dart';
import '../services/order_api.dart';
import '../widgets/order_card.dart';
import '../widgets/order_design.dart';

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
    final order = await Navigator.push<Order>(
      context,
      MaterialPageRoute(
          builder: (_) =>
              ReservationConfirmationPage(api: widget.api, bag: bag)),
    );
    if (!mounted) return;
    _selecting = false;
    if (order != null) Navigator.pop(context, order);
  }

  @override
  Widget build(BuildContext context) {
    return OrderScaffold(
      title: 'Reservasi Surprise Bag',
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
                padding: const EdgeInsets.all(24),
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

/// Konfirmasi jumlah paket lalu kirim reservasi. Publik agar halaman
/// detail Surprise Bag bisa langsung membuka langkah ini; hasilnya
/// (`Navigator.pop`) berupa [Order] yang baru dibuat.
class ReservationConfirmationPage extends StatefulWidget {
  const ReservationConfirmationPage({
    super.key,
    required this.api,
    required this.bag,
  });

  final OrderApi api;
  final ReservableBag bag;

  @override
  State<ReservationConfirmationPage> createState() =>
      _ReservationConfirmationState();
}

class _ReservationConfirmationState extends State<ReservationConfirmationPage> {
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
    final bag = widget.bag;
    final imageUrl = Uri.tryParse(bag.imageUrl)?.hasScheme == true
        ? bag.imageUrl
        : ApiConfig.url(bag.imageUrl);
    return PopScope(
      canPop: !_submitting,
      child: OrderScaffold(
        title: 'Konfirmasi pesanan',
        busy: _submitting,
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
            children: [
              const Text('Satu paket,\nsatu langkah baik.', style: orderTitle),
              const SizedBox(height: 16),
              OrderPanel(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox.square(
                        dimension: 72,
                        child: bag.imageUrl.isEmpty
                            ? const _MissingBagImage()
                            : Image.network(imageUrl,
                                fit: BoxFit.cover,
                                webHtmlElementStrategy:
                                    WebHtmlElementStrategy.fallback,
                                errorBuilder: (_, __, ___) =>
                                    const _MissingBagImage()),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Text(
                      bag.merchantName.isEmpty
                          ? 'Surprise Bag'
                          : bag.merchantName,
                      style: orderStrong,
                    )),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OrderPanel(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ringkasan paket', style: orderStrong),
                    const SizedBox(height: 12),
                    Text(bag.name, style: orderBody),
                    const SizedBox(height: 12),
                    const Text('Jumlah paket', style: orderSmall),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _quantity,
                      style: orderBody,
                      readOnly: _submitting || _uncertain,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: orderInput('1–$_max'),
                      validator: (value) {
                        final quantity = int.tryParse(value ?? '');
                        if (quantity == null ||
                            quantity < 1 ||
                            quantity > _max) {
                          return 'Masukkan jumlah antara 1 dan $_max.';
                        }
                        return null;
                      },
                      onChanged: (_) => setState(() => _error = null),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              OrderValueRow(
                  'Jadwal pickup', pickupHours(bag.pickupStart, bag.pickupEnd)),
              const Divider(height: 32, color: orderLine),
              if (count != null && count >= 1 && count <= _max) ...[
                OrderValueRow('Total pesanan', orderPrice(bag.price * count)),
                const SizedBox(height: 16),
              ],
              const OrderPanel(
                color: orderPill,
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Text('Pastikan kamu bisa datang pada jam pickup.',
                    style: orderSmall),
              ),
              if (_error case final message?) ...[
                const SizedBox(height: 12),
                Text(message,
                    style: orderBody.copyWith(
                        color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 16),
              OrderButton(_submitting ? 'Mengirim…' : 'Konfirmasi reservasi',
                  onPressed: _submitting ? null : _submit),
              const SizedBox(height: 16),
              Text(
                  'Setelah reservasi, pantau status dan kode pengambilan di halaman Pesanan.',
                  style: orderSmall.copyWith(color: orderMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MissingBagImage extends StatelessWidget {
  const _MissingBagImage();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: orderPill,
        child: Icon(Icons.shopping_bag_outlined, color: orderGreen),
      );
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
