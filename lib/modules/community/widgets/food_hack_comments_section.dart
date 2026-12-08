import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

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
    required this.onSignIn,
    this.onChanged,
  });

  final int postId;
  final ValueChanged<int> onCountChanged;
  final VoidCallback onSignIn;
  final VoidCallback? onChanged;

  @override
  State<FoodHackCommentsSection> createState() =>
      _FoodHackCommentsSectionState();
}

class _FoodHackCommentsSectionState extends State<FoodHackCommentsSection> {
  final _draft = TextEditingController();
  final _actionDraft = TextEditingController();
  final _composerKey = GlobalKey();
  final _likesInProgress = <int>{};
  final _confirmedLikes =
      <int, ({int count, bool hasLiked, Object revision})>{};
  late final CommunityApi _api;
  late Future<FoodHackCommentList> _comments;
  bool _isSaving = false;
  bool _isDeleting = false;
  bool _isReloading = false;
  int? _editingId;
  FoodHackComment? _replyTarget;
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
    _actionDraft.dispose();
    super.dispose();
  }

  Future<FoodHackCommentList> _fetch() async {
    final previousLikes = Map.of(_confirmedLikes);
    final result = await _api.fetchFoodHackComments(widget.postId);
    if (mounted) {
      // Pertahankan hasil like yang diterima setelah permintaan daftar dimulai.
      _confirmedLikes.removeWhere((id, like) => previousLikes[id] == like);
      widget.onCountChanged(result.comments.length);
    }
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
    _actionDraft.text = comment.content;
    setState(() {
      _editingId = comment.id;
      _replyTarget = null;
      _error = null;
    });
    _scrollToComposer();
  }

  void _startReply(FoodHackComment comment) {
    if (_isMutating || _replyTarget?.id == comment.id) return;
    if (_replyTarget == null) _actionDraft.clear();
    setState(() {
      _replyTarget = comment;
      _editingId = null;
      _error = null;
    });
    _scrollToComposer();
  }

  void _scrollToComposer() {
    final composerContext = _composerKey.currentContext;
    if (composerContext != null) {
      Scrollable.ensureVisible(
        composerContext,
        duration: const Duration(milliseconds: 220),
      );
    }
  }

  void _resetComposerAction() {
    _actionDraft.clear();
    setState(() {
      _editingId = null;
      _replyTarget = null;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_isMutating) return;
    final editingId = _editingId;
    final replyTarget = _replyTarget;
    final isNewComment = editingId == null && replyTarget == null;
    final draft = isNewComment ? _draft : _actionDraft;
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
          ? await _api.createFoodHackComment(widget.postId, content,
              parentId: replyTarget?.id)
          : await _api.updateFoodHackComment(widget.postId, editingId, content);
      if (!mounted) return;
      if (isNewComment) {
        draft.clear();
      } else {
        _resetComposerAction();
      }
      await _refreshAfterMutation(count);
    } on FoodHackCommentNotFound {
      if (!mounted) return;
      setState(() {
        _error = replyTarget == null
            ? 'Komentar tidak ditemukan.'
            : 'Komentar yang dibalas sudah tidak tersedia. Pilih komentar lain.';
      });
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
      _resetIfTargetDeleted(comment);
      await _refreshAfterMutation(count);
    } on FoodHackCommentNotFound {
      if (!mounted) return;
      _resetIfTargetDeleted(comment);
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

  void _resetIfTargetDeleted(FoodHackComment comment) {
    if (_editingId == comment.id || _replyTarget?.id == comment.id) {
      _resetComposerAction();
    }
  }

  Future<void> _refreshAfterMutation(int count) async {
    widget.onCountChanged(count);
    widget.onChanged?.call();
    await _reload();
  }

  Future<void> _toggleLike(int commentId) async {
    if (_likesInProgress.contains(commentId)) return;
    setState(() => _likesInProgress.add(commentId));
    try {
      final like =
          await _api.toggleFoodHackCommentLike(widget.postId, commentId);
      if (!mounted) return;
      setState(() {
        _confirmedLikes[commentId] = (
          count: like.likeCount,
          hasLiked: like.hasLiked,
          revision: Object(),
        );
      });
    } on FoodHackCommentNotFound {
      if (!mounted) return;
      _showMessage('Komentar tidak ditemukan.');
      widget.onChanged?.call();
      await _reload();
    } on FoodHackNotFound {
      if (mounted) _showMessage('Food Hack tidak ditemukan.');
    } on FoodHackMutationFailure catch (error) {
      if (mounted) _showMessage(error.message ?? 'Suka gagal diperbarui.');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Suka belum bisa dikonfirmasi.');
      await _reload();
    } finally {
      if (mounted) setState(() => _likesInProgress.remove(commentId));
    }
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

            final canInteract = data.canComment && !isGuest;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (canInteract)
                  _composer()
                else if (isGuest)
                  FilledButton.tonal(
                    onPressed: widget.onSignIn,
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
                for (final entry in data.threadedComments)
                  _CommentCard(
                    comment: entry.comment,
                    depth: entry.depth,
                    canInteract: canInteract || isGuest,
                    canManage: entry.comment.canEdit && canInteract,
                    likeCount: _confirmedLikes[entry.comment.id]?.count ??
                        entry.comment.likeCount,
                    hasLiked: _confirmedLikes[entry.comment.id]?.hasLiked ??
                        entry.comment.hasLiked,
                    onLike: isGuest
                        ? widget.onSignIn
                        : _likesInProgress.contains(entry.comment.id)
                            ? null
                            : () => _toggleLike(entry.comment.id),
                    onReply: isGuest
                        ? widget.onSignIn
                        : _isMutating
                            ? null
                            : () => _startReply(entry.comment),
                    onEdit:
                        _isMutating ? null : () => _startEditing(entry.comment),
                    onDelete: _isMutating ? null : () => _delete(entry.comment),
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
    final replyTarget = _replyTarget;
    final isReplying = replyTarget != null;
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: CommunityStyles.line),
    );
    return Column(
      key: _composerKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (replyTarget != null) ...[
          Text('Membalas kepada ${replyTarget.author}',
              style: CommunityStyles.body),
          const SizedBox(height: 8),
        ],
        TextField(
          key: ValueKey((_editingId, replyTarget?.id)),
          controller: isEditing || isReplying ? _actionDraft : _draft,
          readOnly: _isMutating,
          minLines: 2,
          maxLines: 5,
          style: CommunityStyles.body,
          decoration: InputDecoration(
            labelText: switch ((isEditing, isReplying)) {
              (true, _) => 'Edit komentar',
              (_, true) => 'Tulis balasan',
              _ => 'Tulis komentar',
            },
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
                switch ((_isSaving, isEditing, isReplying)) {
                  (true, true, _) => 'Menyimpan…',
                  (true, _, _) => 'Mengirim…',
                  (_, true, _) => 'Simpan komentar',
                  (_, _, true) => 'Kirim balasan',
                  _ => 'Kirim komentar',
                },
              ),
            ),
            if (isEditing || isReplying)
              TextButton(
                onPressed: _isMutating ? null : _resetComposerAction,
                child: Text(isEditing ? 'Batal edit' : 'Batal balas'),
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
    required this.depth,
    required this.canInteract,
    required this.canManage,
    required this.likeCount,
    required this.hasLiked,
    required this.onLike,
    required this.onReply,
    required this.onEdit,
    required this.onDelete,
  });

  final FoodHackComment comment;
  final int depth;
  final bool canInteract;
  final bool canManage;
  final int likeCount;
  final bool hasLiked;
  final VoidCallback? onLike;
  final VoidCallback? onReply;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final isReply = comment.parentId != null;
    return Container(
      width: double.infinity,
      // Batasi indentasi agar balasan panjang tetap terbaca di layar sempit.
      margin: EdgeInsetsDirectional.only(
        start: depth.clamp(0, 2).toDouble() * 16,
        bottom: 10,
      ),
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
          if (canInteract)
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  toggled: hasLiked,
                  child: FilledButton.tonalIcon(
                    onPressed: onLike,
                    icon: Icon(
                      hasLiked ? Icons.favorite : Icons.favorite_border,
                      size: 14,
                    ),
                    label: Text('$likeCount suka'),
                  ),
                ),
                TextButton(onPressed: onReply, child: const Text('Balas')),
                if (canManage) ...[
                  TextButton(onPressed: onEdit, child: const Text('Edit')),
                  TextButton(
                    onPressed: onDelete,
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    child: const Text('Hapus'),
                  ),
                ],
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('$likeCount suka', style: CommunityStyles.body),
            ),
        ],
      ),
    );
  }
}
