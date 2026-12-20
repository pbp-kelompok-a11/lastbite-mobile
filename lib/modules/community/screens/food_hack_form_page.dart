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

/// Satu form buat menulis Food Hack baru dan mengedit postingan lama.
class FoodHackFormPage extends StatefulWidget {
  const FoodHackFormPage({super.key, this.post});

  final FoodHack? post;

  @override
  State<FoodHackFormPage> createState() => _FoodHackFormPageState();
}

class _FoodHackFormPageState extends State<FoodHackFormPage> {
  // Tombol kirim ada di luar Form.
  // Gunakan key ini untuk menjalankan semua validator dari tombol kirim.
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  bool _isSubmitting = false;
  String? _titleError;
  String? _contentError;
  String? _submitError;

  // Aktifkan mode edit kalau halaman sebelumnya mengirim post.
  bool get _isEditing => widget.post != null;

  String get _submitLabel {
    if (_isEditing) return _isSubmitting ? 'Menyimpan…' : 'Simpan perubahan';
    return _isSubmitting ? 'Menerbitkan…' : 'Terbitkan';
  }

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.post?.title);
    _content = TextEditingController(text: widget.post?.content);
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  String? _validateTitle(String? value) {
    // Buang spasi di awal dan akhir dulu.
    // Judul berisi spasi saja dianggap kosong.
    final title = value?.trim() ?? '';
    if (title.isEmpty) return 'Judul wajib diisi.';
    if (title.runes.length > 255) return 'Judul maksimal 255 karakter.';
    return null;
  }

  String? _validateContent(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Isi Food Hack wajib diisi.';
    }
    return null;
  }

  Future<void> _submit() async {
    // Cek juga di sini karena tombol bisa ditekan dua kali sebelum layar diperbarui.
    if (_isSubmitting || _formKey.currentState?.validate() != true) return;

    final api = CommunityApi(context.read<CookieRequest>());
    FocusScope.of(context).unfocus();
    setState(() {
      // Kunci isian selama request supaya isinya tetap sama dengan data yang dikirim.
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      // Buat postingan tanpa ID karena Django yang menentukan ID baru.
      // Kalau edit, pakai ID yang lama.
      final post = widget.post;
      final data = FoodHackFormData(
        title: _title.text.trim(),
        content: _content.text.trim(),
      );
      final int id;
      if (post == null) {
        id = await api.createFoodHack(data);
      } else {
        id = await api.updateFoodHack(post.id, data);
      }
      // Setelah menunggu Django, cek dulu apakah form masih terbuka sebelum kembali.
      if (mounted) Navigator.of(context).pop(id);
    } on FoodHackNotFound {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'Food Hack tidak ditemukan.';
      });
    } on FoodHackMutationFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        // Tampilkan error di kolom yang perlu diperbaiki.
        _titleError = error.title;
        _contentError = error.content;
        _submitError = error.message;
        if (_titleError == null && _contentError == null) {
          _submitError ??= _isEditing
              ? 'Perubahan gagal disimpan. Coba lagi.'
              : 'Food Hack gagal diterbitkan. Coba lagi.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = _isEditing
            ? 'Penyimpanan belum bisa dikonfirmasi. Coba lagi.'
            : 'Penerbitan belum bisa dikonfirmasi. Periksa feed sebelum mencoba lagi.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final submitError = _submitError;
    return PopScope(
      canPop: !_isSubmitting,
      child: Scaffold(
        backgroundColor: CommunityStyles.cream,
        appBar: AppHeader(title: 'Community', enabled: !_isSubmitting),
        drawer: const AppDrawer(currentId: 'community'),
        drawerEnableOpenDragGesture: !_isSubmitting,
        bottomNavigationBar: CommunityBottomAction(
          label: _submitLabel,
          onPressed: _isSubmitting ? null : _submit,
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: CommunityStyles.maxWidth,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: CommunityStyles.horizontalPadding,
                  vertical: 20,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEditing ? 'Edit Food Hack' : 'Tulis Food Hack',
                        style: CommunityStyles.heading.copyWith(
                          fontSize: 34,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isEditing
                            ? 'Perbarui judul dan isi Food Hack.'
                            : 'Bagikan cara menyimpan atau mengolah makanan.',
                        style: CommunityStyles.body
                            .copyWith(color: CommunityStyles.muted),
                      ),
                      const SizedBox(height: 16),
                      _field(
                        label: 'Judul',
                        hint: 'Contoh: Cara menyimpan roti surplus',
                        controller: _title,
                        serverError: _titleError,
                        onChanged: (_) {
                          if (_titleError != null) {
                            setState(() => _titleError = null);
                          }
                        },
                        validator: _validateTitle,
                      ),
                      const SizedBox(height: 14),
                      _field(
                        label: 'Isi Food Hack',
                        hint: 'Ceritakan tips dan langkah-langkahnya.',
                        controller: _content,
                        serverError: _contentError,
                        multiline: true,
                        onChanged: (_) {
                          if (_contentError != null) {
                            setState(() => _contentError = null);
                          }
                        },
                        validator: _validateContent,
                      ),
                      if (submitError != null) ...[
                        const SizedBox(height: 14),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            submitError,
                            style: CommunityStyles.body.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Judul dan isi memakai tampilan yang sama.
  // Isi bisa ditulis dalam beberapa baris.
  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required String? serverError,
    required ValueChanged<String> onChanged,
    required FormFieldValidator<String> validator,
    bool multiline = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: CommunityStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: label,
          child: TextFormField(
            controller: controller,
            readOnly: _isSubmitting,
            minLines: multiline ? 4 : 1,
            maxLines: multiline ? 7 : 1,
            textInputAction:
                multiline ? TextInputAction.newline : TextInputAction.next,
            style: CommunityStyles.body,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle:
                  CommunityStyles.body.copyWith(color: CommunityStyles.muted),
              filled: true,
              fillColor: Colors.white,
              border: CommunityStyles.inputBorder,
              enabledBorder: CommunityStyles.inputBorder,
              errorMaxLines: 3,
            ),
            // Hapus pesan dari Django saat isi kolom yang bermasalah berubah.
            forceErrorText: serverError,
            validator: validator,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
