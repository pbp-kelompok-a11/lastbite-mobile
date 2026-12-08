import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/catalog_filters.dart';
import 'bag_status.dart';
import 'bag_styles.dart';

/// Bottom sheet "Filter Surprise Bag": harga, kategori, dan ketersediaan.
/// Mengembalikan filter baru, atau null jika sheet ditutup tanpa memilih.
Future<CatalogFilters?> showCatalogFilterSheet(
  BuildContext context, {
  required CatalogFilters current,
  required BagOptions options,
}) {
  return showModalBottomSheet<CatalogFilters>(
    context: context,
    // Sheet boleh lebih tinggi dari setengah layar saat keyboard muncul.
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: BagStyles.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _FilterSheet(current: current, options: options),
  );
}

/// Bottom sheet daftar pilihan (kategori atau urutan).
/// Mengembalikan `value` pilihan, atau null jika ditutup.
Future<String?> showBagChoiceSheet(
  BuildContext context, {
  required String title,
  required List<BagChoice> choices,
  required String selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: BagStyles.cream,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(title, style: BagStyles.heading.copyWith(fontSize: 24)),
          ),
          const SizedBox(height: 8),
          for (final choice in choices)
            ListTile(
              title: Text(
                choice.emoji.isEmpty
                    ? choice.label
                    : '${choice.emoji}  ${choice.label}',
                style: BagStyles.body.copyWith(fontSize: 14),
              ),
              trailing: choice.value == selected
                  ? const Icon(Icons.check, color: BagStyles.green)
                  : null,
              selected: choice.value == selected,
              onTap: () => Navigator.pop(context, choice.value),
            ),
        ],
      ),
    ),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.current, required this.options});

  final CatalogFilters current;
  final BagOptions options;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _minPrice;
  late final TextEditingController _maxPrice;
  late String _category;
  late bool _includeSoldOut;

  @override
  void initState() {
    super.initState();
    final current = widget.current;
    _minPrice = TextEditingController(text: current.minPrice?.toString());
    _maxPrice = TextEditingController(text: current.maxPrice?.toString());
    _category = current.category;
    _includeSoldOut = current.includeSoldOut;
  }

  @override
  void dispose() {
    _minPrice.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  int? _parse(TextEditingController controller) =>
      int.tryParse(controller.text.trim());

  String? _validateMax(String? _) {
    final min = _parse(_minPrice);
    final max = _parse(_maxPrice);
    if (min != null && max != null && max < min) {
      return 'Harga maks. harus ≥ harga min.';
    }
    return null;
  }

  void _apply() {
    if (!_formKey.currentState!.validate()) return;
    final min = _parse(_minPrice);
    final max = _parse(_maxPrice);
    Navigator.pop(
      context,
      widget.current.copyWith(
        category: _category,
        minPrice: min,
        maxPrice: max,
        clearMinPrice: min == null,
        clearMaxPrice: max == null,
        includeSoldOut: _includeSoldOut,
      ),
    );
  }

  void _reset() {
    // Pencarian dan urutan tetap; hanya isi sheet ini yang dikosongkan.
    Navigator.pop(
      context,
      widget.current.copyWith(
        category: '',
        clearMinPrice: true,
        clearMaxPrice: true,
        includeSoldOut: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final label = BagStyles.body.copyWith(fontWeight: FontWeight.w600);
    final priceField = <TextInputFormatter>[
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(9),
    ];

    return Padding(
      // Geser isi sheet ke atas setinggi keyboard agar input tidak tertutup.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Filter Surprise Bag',
                style: BagStyles.heading.copyWith(fontSize: 26),
              ),
              Text(
                'Atur harga, kategori, dan ketersediaan.',
                style: BagStyles.body.copyWith(color: BagStyles.muted),
              ),
              const SizedBox(height: 18),
              BagFieldPair(
                first: TextFormField(
                  key: const Key('filter-min-price'),
                  controller: _minPrice,
                  keyboardType: TextInputType.number,
                  inputFormatters: priceField,
                  textInputAction: TextInputAction.next,
                  style: BagStyles.body,
                  decoration: BagStyles.input(hint: '0')
                      .copyWith(labelText: 'Harga min. (Rp)'),
                  onChanged: (_) => _formKey.currentState?.validate(),
                ),
                second: TextFormField(
                  key: const Key('filter-max-price'),
                  controller: _maxPrice,
                  keyboardType: TextInputType.number,
                  inputFormatters: priceField,
                  textInputAction: TextInputAction.done,
                  style: BagStyles.body,
                  decoration: BagStyles.input(hint: 'Tanpa batas')
                      .copyWith(labelText: 'Harga maks. (Rp)'),
                  validator: _validateMax,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  onFieldSubmitted: (_) => _apply(),
                ),
              ),
              const SizedBox(height: 16),
              Text('Kategori', style: label),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                style: BagStyles.body,
                decoration: BagStyles.input(),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Semua kategori'),
                  ),
                  for (final choice in widget.options.categories)
                    DropdownMenuItem(
                      value: choice.value,
                      child: Text(
                        choice.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _category = value ?? ''),
              ),
              const SizedBox(height: 16),
              Text('Ketersediaan', style: label),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  BagPill(
                    label: 'Tersedia saja',
                    selected: !_includeSoldOut,
                    onTap: () => setState(() => _includeSoldOut = false),
                  ),
                  BagPill(
                    label: 'Semua aktif',
                    selected: _includeSoldOut,
                    onTap: () => setState(() => _includeSoldOut = true),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              FilledButton(
                style: BagStyles.primaryButton,
                onPressed: _apply,
                child: const Text('Terapkan filter'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                style: BagStyles.secondaryButton,
                onPressed: _reset,
                child: const Text('Reset filter'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dua input berdampingan ("Harga min." dan "Harga maks."). Di layar
/// sempit atau saat ukuran huruf diperbesar keduanya ditumpuk supaya
/// tidak overflow.
class BagFieldPair extends StatelessWidget {
  const BagFieldPair({super.key, required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        if (constraints.maxWidth < 300 * textScale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 12), second],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 12),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}