import 'package:flutter/material.dart';

import 'community_styles.dart';

/// Tombol bawah ini dipakai di beberapa halaman.
/// Teks dan aksinya dikirim dari halaman masing-masing.
class CommunityBottomAction extends StatelessWidget {
  const CommunityBottomAction({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CommunityStyles.cream,
        border: Border(top: BorderSide(color: CommunityStyles.line)),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.center,
          // Tinggi area tombol mengikuti isinya supaya ruang untuk form tetap cukup.
          heightFactor: 1,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: CommunityStyles.maxWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: CommunityStyles.horizontalPadding,
                vertical: 10,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: CommunityStyles.action,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 50),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    textStyle: CommunityStyles.body.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(label, textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
