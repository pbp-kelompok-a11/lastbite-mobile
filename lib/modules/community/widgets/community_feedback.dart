import 'package:flutter/material.dart';

import 'community_styles.dart';

// Tutup pesan sebelumnya supaya hasil aksi terbaru langsung terlihat.
void showCommunityMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Halaman detail Food Hack dan ulasan memakai tampilan gagal yang sama.
class CommunityDetailError extends StatelessWidget {
  const CommunityDetailError({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(CommunityStyles.horizontalPadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message,
                style: CommunityStyles.body, textAlign: TextAlign.center),
            // Kalau postingannya sudah dihapus, halaman detail nggak mengirim onRetry.
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
