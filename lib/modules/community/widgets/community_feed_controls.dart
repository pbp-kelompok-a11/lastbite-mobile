import 'package:flutter/material.dart';

import '../models/community_feed.dart';
import 'community_styles.dart';

/// Halaman menyimpan filter.
/// Teruskan pilihan pengguna ke halaman lewat callback.
class CommunityFeedControls extends StatelessWidget {
  const CommunityFeedControls({
    super.key,
    required this.searchController,
    required this.filters,
    required this.isGuest,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onFiltersChanged,
  });

  final TextEditingController searchController;
  final CommunityFeedFilters filters;
  final bool isGuest;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final ValueChanged<CommunityFeedFilters> onFiltersChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            style: CommunityStyles.body,
            textInputAction: TextInputAction.search,
            decoration: _decoration('Cari postingan').copyWith(
              prefixIcon: const Icon(Icons.search, color: CommunityStyles.ink),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        // Kalau teks dihapus, langsung cari tanpa kata kunci.
                        searchController.clear();
                        onSearchSubmitted('');
                      },
                    ),
            ),
            // Tunggu jeda saat mengetik dan langsung cari saat tombol pencarian ditekan.
            onChanged: onSearchChanged,
            onSubmitted: onSearchSubmitted,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              // Setiap jenis postingan di enum otomatis mendapat satu tombol filter.
              for (final type in CommunityFeedType.values)
                ChoiceChip(
                  label: Text(type.label),
                  labelStyle: CommunityStyles.body.copyWith(
                    color: filters.type == type
                        ? Colors.white
                        : CommunityStyles.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  selected: filters.type == type,
                  showCheckmark: false,
                  selectedColor: CommunityStyles.ink,
                  backgroundColor: CommunityStyles.pill,
                  side: BorderSide.none,
                  shape: const StadiumBorder(),
                  onSelected: (selected) {
                    if (selected && filters.type != type) {
                      // Kalau pindah tab, reset filter dan urutan.
                      // Controller di halaman feed tetap menyimpan kata kunci.
                      onFiltersChanged(CommunityFeedFilters(type: type));
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              // Kalau layar sempit atau teks terlalu besar, susun pilihan ke bawah.
              final wide = constraints.maxWidth >= 340 &&
                  MediaQuery.textScalerOf(context).scale(13) <= 18;
              final width =
                  wide ? (constraints.maxWidth - 8) / 2 : constraints.maxWidth;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: width,
                    child: _dropdown<CommunityFeedSort>(
                      label: 'Urutkan',
                      value: filters.sort,
                      options: {
                        for (final sort in filters.type.sortOptions)
                          sort: sort.label,
                      },
                      onChanged: (sort) =>
                          onFiltersChanged(filters.copyWith(sort: sort)),
                    ),
                  ),
                  if (filters.type == CommunityFeedType.review)
                    SizedBox(
                      width: width,
                      child: _dropdown<int>(
                        label: 'Rating',
                        value: filters.rating,
                        options: {
                          0: 'Semua rating',
                          for (var rating = 5; rating >= 1; rating--)
                            rating: '$rating bintang',
                        },
                        onChanged: (rating) =>
                            onFiltersChanged(filters.copyWith(rating: rating)),
                      ),
                    )
                  // Guest bisa melihat Disukai untuk lanjut ke login.
                  // Milikku baru muncul setelah masuk.
                  else if (!isGuest ||
                      filters.type == CommunityFeedType.foodHack)
                    FilterChip(
                      label: Text(
                        filters.type == CommunityFeedType.all
                            ? 'Milikku'
                            : 'Disukai',
                      ),
                      labelStyle: CommunityStyles.body,
                      selected: filters.personalOnly,
                      selectedColor: CommunityStyles.pill,
                      onSelected: (selected) => onFiltersChanged(
                        filters.copyWith(personalOnly: selected),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // Urutan memakai enum dan rating memakai angka.
  // T mengikuti tipe pilihan masing-masing.
  Widget _dropdown<T extends Object>({
    required String label,
    required T value,
    required Map<T, String> options,
    required ValueChanged<T> onChanged,
  }) {
    return InputDecorator(
      decoration: _decoration(label).copyWith(
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          isDense: true,
          value: value,
          style: CommunityStyles.body,
          items: [
            for (final option in options.entries)
              DropdownMenuItem(
                value: option.key,
                child: Text(option.value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ),
    );
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: CommunityStyles.body.copyWith(color: CommunityStyles.muted),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: CommunityStyles.inputBorder,
      enabledBorder: CommunityStyles.inputBorder,
    );
  }
}
