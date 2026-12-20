import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../models/community_form_data.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_bottom_action.dart';
import '../widgets/community_styles.dart';

class ReviewFormPage extends StatefulWidget {
  const ReviewFormPage({super.key});

  @override
  State<ReviewFormPage> createState() => _ReviewFormPageState();
}

class _ReviewFormPageState extends State<ReviewFormPage> {
  final _content = TextEditingController();
  late final CommunityApi _api;
  late Future<List<ReviewableOrder>> _orders;
  String? _orderId;
  int? _rating;
  bool _preselectSingleOrder = true;
  bool _isSubmitting = false;
  // Kalau koneksi putus, ulasan mungkin sudah masuk.
  // Muat ulang pesanan dulu supaya ulasan yang sama nggak terkirim dua kali.
  bool _needsOrderReload = false;
  ReviewCreationFailure? _error;

  @override
  void initState() {
    super.initState();
    _api = CommunityApi(context.read<CookieRequest>());
    _orders = _api.fetchReviewableOrders();
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  // Cari ID pesanan yang dipilih di daftar terbaru.
  // Pesanan yang sudah diulas bisa hilang.
  ReviewableOrder? _selectedOrder(List<ReviewableOrder> orders) {
    // Kalau awalnya cuma ada satu pesanan, langsung pilih pesanan itu.
    if (_orderId == null && _preselectSingleOrder && orders.length == 1) {
      return orders.single;
    }
    for (final order in orders) {
      if (order.id == _orderId) return order;
    }
    return null;
  }

  void _reloadOrders({bool replaceSelection = false}) {
    setState(() {
      if (replaceSelection) {
        // Simpan drafnya, tapi jangan otomatis pasangkan ke pesanan lain.
        _orderId = null;
        _preselectSingleOrder = false;
      }
      _error = null;
      _needsOrderReload = false;
      _orders = _api.fetchReviewableOrders();
    });
  }

  Future<void> _submit(ReviewableOrder? order) async {
    if (_isSubmitting || _needsOrderReload) return;
    // Cek pesanan, rating, dan isi sekaligus supaya semua error langsung kelihatan.
    final rating = _rating;
    final content = _content.text.trim();
    if (order == null || rating == null || content.isEmpty) {
      setState(() {
        _error = ReviewCreationFailure(
          order: order == null ? 'Pilih pesanan yang ingin diulas.' : null,
          rating: rating == null ? 'Pilih rating 1 sampai 5 bintang.' : null,
          content: content.isEmpty ? 'Isi ulasan wajib diisi.' : null,
        );
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final data = ReviewFormData(
        orderId: order.id,
        rating: rating,
        content: content,
      );
      // ID dari Django dipakai halaman Community untuk membuka detail ulasan baru.
      final id = await _api.createVerifiedReview(data);
      if (mounted) Navigator.of(context).pop(id);
    } on ReviewCreationFailure catch (error) {
      // Tampilkan pesan dari Django supaya pengguna tahu apa yang perlu diperbaiki.
      if (mounted) setState(() => _error = error);
    } catch (_) {
      if (mounted) {
        setState(() {
          // Kalau koneksi putus, ulasannya mungkin sudah masuk ke Django.
          // Periksa lagi daftar pesanan sebelum mengizinkan kirim ulang.
          _needsOrderReload = true;
          _error = const ReviewCreationFailure(
            message:
                'Penerbitan belum bisa dikonfirmasi. Muat ulang daftar pesanan sebelum mencoba lagi.',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ReviewableOrder>>(
      future: _orders,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final orders = snapshot.data ?? const <ReviewableOrder>[];
        final selected = _selectedOrder(orders);
        final error = snapshot.error;
        final orderError =
            error is ReviewCreationFailure ? error.message : null;
        return PopScope(
          canPop: !_isSubmitting,
          child: Scaffold(
            backgroundColor: CommunityStyles.cream,
            appBar: AppHeader(title: 'Community', enabled: !_isSubmitting),
            drawer: const AppDrawer(currentId: 'community'),
            drawerEnableOpenDragGesture: !_isSubmitting,
            bottomNavigationBar: !loading && orders.isNotEmpty
                ? CommunityBottomAction(
                    label: _isSubmitting ? 'Menerbitkan…' : 'Terbitkan ulasan',
                    onPressed: _isSubmitting || _needsOrderReload
                        ? null
                        : () => _submit(selected),
                  )
                : null,
            body: SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: CommunityStyles.maxWidth),
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: CommunityStyles.horizontalPadding,
                      vertical: 20,
                    ),
                    children: [
                      Text(
                        'Tulis ulasan terverifikasi',
                        style: CommunityStyles.heading
                            .copyWith(fontSize: 34, height: 1.15),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Satu ulasan untuk setiap pesanan selesai.',
                        style: CommunityStyles.body
                            .copyWith(color: CommunityStyles.muted),
                      ),
                      const SizedBox(height: 16),
                      if (loading)
                        const Center(
                          child: CircularProgressIndicator(
                              semanticsLabel: 'Memuat pesanan'),
                        )
                      else if (snapshot.hasError) ...[
                        Text(
                          orderError ?? 'Daftar pesanan gagal dimuat.',
                          style: CommunityStyles.body,
                        ),
                        TextButton(
                            onPressed: _reloadOrders,
                            child: const Text('Coba lagi')),
                      ] else if (orders.isEmpty)
                        const Text(
                          'Belum ada pesanan selesai yang bisa diulas.',
                          style: CommunityStyles.body,
                        )
                      else
                        ..._reviewFields(context, orders, selected),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _reviewFields(
    BuildContext context,
    List<ReviewableOrder> orders,
    ReviewableOrder? selected,
  ) {
    final orderError = _error?.order;
    final ratingError = _error?.rating;
    final submitError = _error?.message;
    return [
      // Kalau harus memilih ulang, tampilkan pilihan meski cuma ada satu pesanan.
      if (orders.length > 1 || selected == null)
        InputDecorator(
          decoration: const InputDecoration(
              labelText: 'Pesanan', border: CommunityStyles.inputBorder),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selected?.id,
              isExpanded: true,
              hint: const Text('Pilih pesanan'),
              items: [
                for (final order in orders)
                  DropdownMenuItem(
                    value: order.id,
                    child: Text(
                      '${order.foodName} · ${formatCommunityDate(order.pickupDate)} · ${order.id.split('-').first}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (id) => setState(() {
                        _orderId = id;
                        if (!_needsOrderReload) _error = null;
                      }),
            ),
          ),
        ),
      if (selected != null) ...[
        const SizedBox(height: 8),
        _OrderSummary(order: selected),
      ],
      if (orderError != null) ...[
        _errorText(context, orderError),
        if (selected != null)
          TextButton(
            onPressed: () => _reloadOrders(replaceSelection: true),
            child: const Text('Muat ulang pesanan'),
          ),
      ],
      const SizedBox(height: 14),
      _buildRatingPicker(),
      if (ratingError != null) _errorText(context, ratingError),
      const SizedBox(height: 14),
      TextField(
        controller: _content,
        readOnly: _isSubmitting,
        minLines: 4,
        maxLines: 7,
        style: CommunityStyles.body,
        decoration: InputDecoration(
          labelText: 'Ulasan kamu',
          alignLabelWithHint: true,
          border: CommunityStyles.inputBorder,
          enabledBorder: CommunityStyles.inputBorder,
          fillColor: Colors.white,
          filled: true,
          errorText: _error?.content,
          errorMaxLines: 3,
        ),
        onChanged: (_) {
          if (!_needsOrderReload && _error?.content != null) {
            setState(() => _error = null);
          }
        },
      ),
      if (submitError != null) ...[
        _errorText(context, submitError),
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => _reloadOrders(replaceSelection: true),
          child: const Text('Muat ulang pesanan'),
        ),
      ],
    ];
  }

  // Nyalakan bintang 1 sampai 4 kalau rating yang dipilih adalah 4.
  // Nilai yang dikirim tetap 4.
  Widget _buildRatingPicker() {
    return Wrap(
      spacing: 6,
      children: [
        for (var rating = 1; rating <= 5; rating++)
          Semantics(
            selected: rating == _rating,
            child: IconButton(
              tooltip: '$rating bintang',
              style: IconButton.styleFrom(
                backgroundColor: (_rating ?? 0) >= rating
                    ? CommunityStyles.rating
                    : CommunityStyles.review,
                foregroundColor: (_rating ?? 0) >= rating
                    ? Colors.white
                    : CommunityStyles.rating,
              ),
              onPressed: _isSubmitting
                  ? null
                  : () => setState(() {
                        _rating = rating;
                        if (!_needsOrderReload) _error = null;
                      }),
              icon: const Icon(Icons.star_rounded, size: 19),
            ),
          ),
      ],
    );
  }

  Widget _errorText(BuildContext context, String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        liveRegion: true,
        child: Text(message,
            style: CommunityStyles.body.copyWith(
              color: Theme.of(context).colorScheme.error,
            )),
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.order});

  final ReviewableOrder order;

  @override
  Widget build(BuildContext context) {
    // Harga dari Django berupa teks desimal.
    // Misalnya, 20000.00 ditampilkan sebagai Rp20.000.
    final parts = order.totalPrice.split('.');
    final whole = parts.first.replaceAll(RegExp(r'\B(?=(\d{3})+(?!\d))'), '.');
    final cents =
        parts.length == 2 && parts.last != '00' ? ',${parts.last}' : '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: CommunityStyles.card.copyWith(color: CommunityStyles.pill),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(order.foodName,
              style:
                  CommunityStyles.body.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          Text('Selesai · ${order.merchantName}', style: CommunityStyles.body),
          const SizedBox(height: 6),
          Text('Rp$whole$cents',
              style: CommunityStyles.body.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: CommunityStyles.action,
              )),
        ],
      ),
    );
  }
}
