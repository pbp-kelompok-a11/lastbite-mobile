import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../merchant_store/screens/store_detail_page.dart';
import '../models/order.dart';
import '../services/order_api.dart';
import '../widgets/order_card.dart';
import '../widgets/order_design.dart';

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({
    super.key,
    required this.order,
    required this.api,
    required this.isMerchant,
  });

  final Order order;
  final OrderApi api;
  final bool isMerchant;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final _codeInput = TextEditingController();
  final _form = GlobalKey<FormState>();
  Future<String>? _code;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!widget.isMerchant && widget.order.status.isActive) {
      _code = widget.api.pickupCode(widget.order);
    }
  }

  @override
  void dispose() {
    _codeInput.dispose();
    super.dispose();
  }

  Future<void> _send(OrderAction action) async {
    if (_sending) return;
    if (action == OrderAction.complete && !_form.currentState!.validate()) {
      return;
    }
    if (action == OrderAction.cancel) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Batalkan pesanan?'),
          content: Text(widget.order.foodName),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Kembali')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Batalkan pesanan')),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final updated = await widget.api.update(
        widget.order,
        action,
        code: action == OrderAction.complete
            ? _codeInput.text.toUpperCase()
            : null,
      );
      if (mounted) Navigator.pop(context, updated);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = orderError(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final merchant = widget.isMerchant;
    final storeId = order.storeId;
    return PopScope(
      canPop: !_sending,
      child: OrderScaffold(
        title: merchant ? 'Pesanan masuk' : 'Detail pesanan',
        busy: _sending,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          children: [
            if (!merchant) ...[
              OrderPanel(
                color: orderPill,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Text(orderStatusLabel(order.status), style: orderSmall),
              ),
              const SizedBox(height: 16),
              Text(
                  order.status == OrderStatus.ready
                      ? 'Paketmu menunggu.'
                      : order.status == OrderStatus.pending
                          ? 'Pesananmu sedang diproses.'
                          : 'Ringkasan pesanan',
                  style: orderTitle),
              const SizedBox(height: 16),
            ],
            OrderCard(order: order, isMerchant: merchant),
            if (_code case final code?) ...[
              const SizedBox(height: 16),
              OrderPanel(
                color: orderLime,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kode pengambilan', style: orderStrong),
                    const SizedBox(height: 16),
                    FutureBuilder<String>(
                      future: code,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return TextButton(
                            onPressed: () {
                              final retry = widget.api.pickupCode(order);
                              setState(() {
                                _code = retry;
                              });
                            },
                            child: const Text('Muat ulang kode pickup'),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        return Center(
                            child: SelectableText(
                          snapshot.data!,
                          style: orderTitle.copyWith(fontSize: 40),
                        ));
                      },
                    ),
                    const SizedBox(height: 16),
                    const Center(
                        child: Text(
                      'Tunjukkan kode ini kepada merchant saat mengambil pesanan.',
                      textAlign: TextAlign.center,
                      style: orderSmall,
                    )),
                  ],
                ),
              ),
            ],
            if (!merchant && storeId != null) ...[
              const SizedBox(height: 16),
              OrderButton('Lihat informasi toko',
                  onPressed: _sending
                      ? null
                      : () {
                          Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => StoreDetailPage(storeId: storeId),
                          ));
                        }),
            ],
            if (!merchant && order.status.isActive) ...[
              const SizedBox(height: 16),
              Text('Jangan bagikan kode sebelum pesanan diterima.',
                  style: orderSmall.copyWith(color: orderMuted)),
            ],
            if (!merchant && order.status == OrderStatus.pending)
              TextButton(
                  style: TextButton.styleFrom(
                      foregroundColor: orderGreen, textStyle: orderBody),
                  onPressed: _sending ? null : () => _send(OrderAction.cancel),
                  child: const Text('Batalkan pesanan')),
            if (merchant && order.status == OrderStatus.pending) ...[
              const SizedBox(height: 16),
              OrderButton('Tandai siap diambil',
                  onPressed: _sending ? null : () => _send(OrderAction.ready)),
            ],
            if (merchant && order.status == OrderStatus.ready) ...[
              const SizedBox(height: 16),
              const Divider(color: orderLine),
              const SizedBox(height: 16),
              const Text('Verifikasi pengambilan', style: orderTitle),
              const SizedBox(height: 16),
              const Text('Kode pickup Customer', style: orderSmall),
              const SizedBox(height: 8),
              Form(
                key: _form,
                child: TextFormField(
                  controller: _codeInput,
                  style: orderBody,
                  maxLength: 8,
                  readOnly: _sending,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[a-fA-F0-9]'))
                  ],
                  decoration: orderInput('Masukkan kode pengambilan')
                      .copyWith(counterText: ''),
                  validator: (value) =>
                      RegExp(r'^[a-fA-F0-9]{8}$').hasMatch(value ?? '')
                          ? null
                          : 'Masukkan 8 karakter kode pickup.',
                ),
              ),
              const SizedBox(height: 16),
              const OrderPanel(
                color: orderPill,
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Text('Cocokkan pesanan sebelum menyelesaikan pickup.',
                    style: orderSmall),
              ),
              const SizedBox(height: 16),
              OrderButton('Verifikasi & selesaikan',
                  onPressed:
                      _sending ? null : () => _send(OrderAction.complete)),
              const SizedBox(height: 16),
              Text(
                  'Pesanan yang selesai akan masuk riwayat dan dicatat ke Eco Impact Customer.',
                  style: orderSmall.copyWith(color: orderMuted)),
            ],
            if (_sending) const LinearProgressIndicator(),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Text(error,
                  style: orderBody.copyWith(
                      color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
    );
  }
}
