import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../models/food_hack_comment.dart';
import '../services/community_api.dart';
import 'community_styles.dart';

/// Bagian komentar dikelola sendiri agar kegagalan memuat daftar tidak
/// menghalangi pengguna membaca detail Food Hack.
class FoodHackCommentsSection extends StatefulWidget {
  const FoodHackCommentsSection({
    super.key,
    required this.postId,
    required this.onCountChanged,
    this.onChanged,
  });

  final int postId;
  final ValueChanged<int> onCountChanged;
  final VoidCallback? onChanged;

  @override
  State<FoodHackCommentsSection> createState() =>
      _FoodHackCommentsSectionState();
}

class _FoodHackCommentsSectionState extends State<FoodHackCommentsSection> {
  final _draft = TextEditingController();
  final _editDraft = TextEditingController();
  final _composerKey = GlobalKey();
  late final CommunityApi _api;
  late Future<FoodHackCommentList> _comments;
  bool _isSaving = false;
  bool _isDeleting = false;
  bool _isReloading = false;
  int? _editingId;
  String? _error;

  bool get _isMutating => _isSaving || _isDeleting;

  @override
  void initState() {
    super.initState();
    _api = CommunityApi(context.read<CookieRequest>());
    _comments = _fetch();
  }

  @override
  void dispose() {
    _draft.dispose();
    _editDraft.dispose();
    super.dispose();
  }

  Future<FoodHackCommentList> _fetch() async {
    final result = await _api.fetchFoodHackComments(widget.postId);
    if (mounted) widget.onCountChanged(result.comments.length);
    return result;
  }

  Future<void> _reload() async {
    if (_isReloading) return;
    _isReloading = true;
    final result = _fetch();
    setState(() {
      _comments = result;
    });
    try {
      await result;
    } catch (_) {
      // FutureBuilder menampilkan error dan menyediakan muat ulang.
    } finally {
      _isReloading = false;
    }
  }

  void _startEditing(FoodHackComment comment) {
    if (_isMutating) return;
    _editDraft.text = comment.content;
    setState(() {
      _editingId = comment.id;
      _error = null;
    });
    final composerContext = _composerKey.currentContext;
    if (composerContext != null) {
      Scrollable.ensureVisible(
        composerContext,
        duration: const Duration(milliseconds: 220),
      );
    }
  }

  void _cancelEditing() {
    _editDraft.clear();
    setState(() {
      _editingId = null;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_isMutating) return;
    final editingId = _editingId;
    final draft = editingId == null ? _draft : _editDraft;
    final content = draft.text.trim();
    if (content.isEmpty || content.runes.length > 2000) {
      setState(() {
        _error = content.isEmpty
            ? 'Komentar wajib diisi.'
            : 'Komentar maksimal 2.000 karakter.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final count = editingId == null
          ? await _api.createFoodHackComment(widget.postId, content)
          : await _api.updateFoodHackComment(widget.postId, editingId, content);
      if (!mounted) return;
      if (editingId == null) {
        draft.clear();
      } else {
        _cancelEditing();
      }
      await _refreshAfterMutation(count);
    } on FoodHackCommentNotFound {
      if (!mounted) return;
      setState(() => _error = 'Komentar tidak ditemukan.');
      await _reload();
    } on FoodHackNotFound {
      if (mounted) setState(() => _error = 'Food Hack tidak ditemukan.');
    } on FoodHackMutationFailure catch (error) {
      if (mounted) {
        setState(() {
          _error = error.content ?? error.message ?? 'Komentar gagal disimpan.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Penyimpanan belum bisa dikonfirmasi. Periksa daftar komentar.';
        });
        await _reload();
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete(FoodHackComment comment) async {
    if (_isMutating) return;
    setState(() => _isDeleting = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hapus komentar?'),
          content: const Text('Komentar ini akan dihapus secara permanen.'),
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
      if (!mounted || confirmed != true) return;
      final count = await _api.deleteFoodHackComment(widget.postId, comment.id);
      if (!mounted) return;
      if (_editingId == comment.id) _cancelEditing();
      await _refreshAfterMutation(count);
    } on FoodHackCommentNotFound {
      if (!mounted) return;
      if (_editingId == comment.id) _cancelEditing();
      _showMessage('Komentar tidak ditemukan.');
      widget.onChanged?.call();
      await _reload();
    } on FoodHackNotFound {
      if (mounted) _showMessage('Food Hack tidak ditemukan.');
    } on FoodHackMutationFailure catch (error) {
      if (mounted) _showMessage(error.message ?? 'Komentar gagal dihapus.');
    } catch (_) {
      if (mounted) {
        _showMessage('Penghapusan belum bisa dikonfirmasi.');
        await _reload();
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _refreshAfterMutation(int count) async {
    widget.onCountChanged(count);
    widget.onChanged?.call();
    await _reload();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = !context.watch<CookieRequest>().loggedIn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Komentar',
          style: CommunityStyles.heading.copyWith(fontSize: 25),
        ),
        const SizedBox(height: 10),
        FutureBuilder<FoodHackCommentList>(
          future: _comments,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (data == null) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: CommunityStyles.ink,
                    semanticsLabel: 'Memuat komentar',
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Komentar gagal dimuat.',
                      style: CommunityStyles.body),
                  TextButton(
                    onPressed: _reload,
                    child: const Text('Coba muat komentar lagi'),
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (data.canComment && !isGuest)
                  _composer()
                else if (isGuest)
                  FilledButton.tonal(
                    onPressed: () => AuthService.openLogin(context),
                    child: const Text('Masuk untuk berkomentar'),
                  ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const LinearProgressIndicator(
                    color: CommunityStyles.ink,
                    semanticsLabel: 'Memuat komentar',
                  ),
                const SizedBox(height: 10),
                if (data.comments.isEmpty)
                  const Text('Belum ada komentar.',
                      style: CommunityStyles.body),
                for (final comment in data.comments)
                  _CommentCard(
                    comment: comment,
                    showActions: comment.canEdit && data.canComment && !isGuest,
                    onEdit: _isMutating ? null : () => _startEditing(comment),
                    onDelete: _isMutating ? null : () => _delete(comment),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _composer() {
    final isEditing = _editingId != null;
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: CommunityStyles.line),
    );
    return Column(
      key: _composerKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: ValueKey(_editingId),
          controller: isEditing ? _editDraft : _draft,
          readOnly: _isMutating,
          minLines: 2,
          maxLines: 5,
          style: CommunityStyles.body,
          decoration: InputDecoration(
            labelText: isEditing ? 'Edit komentar' : 'Tulis komentar',
            border: border,
            enabledBorder: border,
            filled: true,
            fillColor: Colors.white,
            errorText: _error,
            errorMaxLines: 3,
          ),
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: _isMutating ? null : _save,
              style: FilledButton.styleFrom(
                  backgroundColor: CommunityStyles.action),
              child: Text(
                isEditing
                    ? (_isSaving ? 'Menyimpan…' : 'Simpan komentar')
                    : (_isSaving ? 'Mengirim…' : 'Kirim komentar'),
              ),
            ),
            if (isEditing)
              TextButton(
                onPressed: _isMutating ? null : _cancelEditing,
                child: const Text('Batal edit'),
              ),
          ],
        ),
      ],
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    required this.comment,
    required this.showActions,
    required this.onEdit,
    required this.onDelete,
  });

  final FoodHackComment comment;
  final bool showActions;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final isReply = comment.parentId != null;
    return Container(
      width: double.infinity,
      margin: EdgeInsetsDirectional.only(start: isReply ? 20 : 0, bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: CommunityStyles.card.copyWith(
        color: isReply ? CommunityStyles.pill : Colors.white,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            comment.author,
            style: CommunityStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
          if (comment.parentAuthor case final parent?)
            Text(
              'Membalas $parent',
              style:
                  CommunityStyles.body.copyWith(color: CommunityStyles.muted),
            ),
          const SizedBox(height: 4),
          Text(comment.content, style: CommunityStyles.body),
          if (showActions)
            Wrap(
              spacing: 4,
              children: [
                TextButton(onPressed: onEdit, child: const Text('Edit')),
                TextButton(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  child: const Text('Hapus'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
