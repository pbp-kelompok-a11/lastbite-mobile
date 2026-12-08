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
      enabled: onEdit != null || onDelete != null,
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
