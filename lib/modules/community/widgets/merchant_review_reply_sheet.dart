import 'package:flutter/material.dart';

import '../models/community_models.dart';
import '../services/community_api.dart';
import 'community_styles.dart';

class MerchantReviewReplySheet extends StatefulWidget {
  const MerchantReviewReplySheet({
    super.key,
    required this.detail,
    required this.onSubmit,
  });

  final VerifiedReviewDetail detail;
  final Future<VerifiedReviewDetail> Function(String) onSubmit;

  @override
  State<MerchantReviewReplySheet> createState() =>
      _MerchantReviewReplySheetState();
}

class _MerchantReviewReplySheetState extends State<MerchantReviewReplySheet> {
  final _formKey = GlobalKey<FormState>();
  // Kalau sudah pernah membalas, isi kolom dengan balasan lama supaya bisa diedit.
  late final _content =
      TextEditingController(text: widget.detail.merchantReply);
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  String? _validateReply(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Balasan wajib diisi.';
    // runes menghitung karakter Unicode seperti Python saat Django mengecek panjang balasan.
    if (text.runes.length > 2000) return 'Balasan maksimal 2.000 karakter.';
    return null;
  }

  Future<void> _save() async {
    if (_isSaving || _formKey.currentState?.validate() != true) return;
    final text = _content.text.trim();
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      // ID ulasan sudah diketahui halaman detail.
      // Kirim teks balasan lewat onSubmit.
      final updated = await widget.onSubmit(text);
      if (mounted) Navigator.of(context).pop(updated);
    } on VerifiedReviewNotFound {
      if (mounted) setState(() => _error = 'Ulasan tidak tersedia lagi.');
    } on ReviewReplyFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Penyimpanan balasan belum bisa dikonfirmasi. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.detail.post;
    final isEditing = widget.detail.merchantReply != null;
    final submitLabel = isEditing ? 'Simpan balasan' : 'Kirim balasan';
    return PopScope(
      canPop: !_isSaving,
      child: Padding(
        padding:
            // Beri ruang untuk keyboard supaya tombol simpan tetap bisa dijangkau.
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(CommunityStyles.horizontalPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isEditing ? 'Edit balasan' : 'Balas ulasan ${post.author}',
                  style: CommunityStyles.heading
                      .copyWith(fontSize: 28, height: 1.15),
                ),
                const SizedBox(height: 8),
                Text(
                  'Balasan ini tampil di bawah ulasan toko.',
                  style: CommunityStyles.body
                      .copyWith(color: CommunityStyles.muted),
                ),
                const SizedBox(height: 16),
                Form(
                  key: _formKey,
                  child: TextFormField(
                    controller: _content,
                    validator: _validateReply,
                    readOnly: _isSaving,
                    minLines: 4,
                    maxLines: 6,
                    style: CommunityStyles.body,
                    decoration: InputDecoration(
                      labelText: 'Balasan ${post.merchantName}',
                      alignLabelWithHint: true,
                      border: CommunityStyles.inputBorder,
                      enabledBorder: CommunityStyles.inputBorder,
                      filled: true,
                      fillColor: Colors.white,
                      errorText: _error,
                      errorMaxLines: 3,
                    ),
                    onChanged: (_) {
                      // Hapus pesan lama saat pengguna mulai memperbaiki balasannya.
                      _formKey.currentState?.clearError();
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _isSaving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: CommunityStyles.action,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 50),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                    textStyle: CommunityStyles.body
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                  child: Text(_isSaving ? 'Menyimpan…' : submitLabel),
                ),
                const SizedBox(height: 8),
                FilledButton.tonal(
                  onPressed:
                      _isSaving ? null : () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: CommunityStyles.pill,
                    foregroundColor: CommunityStyles.ink,
                    minimumSize: const Size(0, 50),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                    textStyle: CommunityStyles.body
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Batal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
