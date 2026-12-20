import 'package:flutter/material.dart';

import 'community_styles.dart';

enum _EditDeleteAction { edit, delete }

class CommunityEditDeleteMenu extends StatelessWidget {
  const CommunityEditDeleteMenu({
    super.key,
    required this.tooltip,
    required this.onEdit,
    required this.onDelete,
  });

  final String tooltip;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    return PopupMenuButton<_EditDeleteAction>(
      tooltip: tooltip,
      position: PopupMenuPosition.under,
      icon: const Icon(Icons.more_horiz, color: CommunityStyles.muted),
      // Kalau kedua aksi sedang dikunci, menu juga nggak bisa dibuka.
      enabled: onEdit != null || onDelete != null,
      // Menu cuma meneruskan pilihan ke halaman yang tahu ID postingan atau komentar.
      onSelected: (action) {
        switch (action) {
          case _EditDeleteAction.edit:
            onEdit?.call();
          case _EditDeleteAction.delete:
            onDelete?.call();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _EditDeleteAction.edit,
          enabled: onEdit != null,
          child: const Row(
            children: [
              Icon(Icons.edit_outlined, size: 18),
              SizedBox(width: 10),
              Text('Edit'),
            ],
          ),
        ),
        PopupMenuItem(
          value: _EditDeleteAction.delete,
          enabled: onDelete != null,
          child: Row(
            children: [
              Icon(Icons.delete_outline, size: 18, color: errorColor),
              const SizedBox(width: 10),
              Text('Hapus', style: TextStyle(color: errorColor)),
            ],
          ),
        ),
      ],
    );
  }
}

// Dialog ini dipakai untuk postingan dan komentar.
// Hanya tombol Hapus yang mengembalikan true.
// Halaman pemanggil yang mengirim request ke Django.
Future<bool?> showCommunityDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
}
