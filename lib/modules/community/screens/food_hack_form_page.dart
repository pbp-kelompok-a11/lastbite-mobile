import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_app_bar.dart';
import '../widgets/community_bottom_action.dart';
import '../widgets/community_styles.dart';

/// Form untuk menerbitkan atau mengedit Food Hack.
class FoodHackFormPage extends StatefulWidget {
  const FoodHackFormPage({super.key, this.post});

  final FoodHack? post;

  @override
  State<FoodHackFormPage> createState() => _FoodHackFormPageState();
}

class _FoodHackFormPageState extends State<FoodHackFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  bool _isSubmitting = false;
  String? _titleError;
  String? _contentError;
  String? _submitError;

  bool get _isEditing => widget.post != null;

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

  Future<void> _submit() async {
    if (_isSubmitting || !_form.currentState!.validate()) return;

    final api = CommunityApi(context.read<CookieRequest>());
    FocusScope.of(context).unfocus();
    setState(() {
      // Periksa juga di awal callback untuk dua ketukan sebelum rebuild.
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final post = widget.post;
      final title = _title.text.trim();
      final content = _content.text.trim();
      final id = post == null
          ? await api.createFoodHack(title: title, content: content)
          : await api.updateFoodHack(post.id, title: title, content: content);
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
    return PopScope(
      canPop: !_isSubmitting,
      child: Scaffold(
        backgroundColor: CommunityStyles.cream,
        appBar: buildCommunityAppBar(context, accountEnabled: !_isSubmitting),
        drawer: const AppDrawer(currentId: 'community'),
        drawerEnableOpenDragGesture: !_isSubmitting,
        bottomNavigationBar: CommunityBottomAction(
          label: _isEditing
              ? (_isSubmitting ? 'Menyimpan…' : 'Simpan perubahan')
              : (_isSubmitting ? 'Menerbitkan…' : 'Terbitkan'),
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
                  key: _form,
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
                        validator: (value) {
                          final title = value?.trim() ?? '';
                          if (title.isEmpty) return 'Judul wajib diisi.';
                          if (title.runes.length > 255) {
                            return 'Judul maksimal 255 karakter.';
                          }
                          return null;
                        },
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
                        validator: (value) => (value?.trim().isEmpty ?? true)
                            ? 'Isi Food Hack wajib diisi.'
                            : null,
                      ),
                      if (_submitError case final error?) ...[
                        const SizedBox(height: 14),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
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

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    required String? serverError,
    required ValueChanged<String> onChanged,
    required FormFieldValidator<String> validator,
    bool multiline = false,
  }) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: CommunityStyles.line),
    );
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
              border: border,
              enabledBorder: border,
              errorMaxLines: 3,
            ),
            forceErrorText: serverError,
            validator: validator,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
