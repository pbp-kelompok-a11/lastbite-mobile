import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../models/food_hack_comment.dart';
import '../services/community_api.dart';
import 'community_badge.dart';
import 'community_edit_delete_menu.dart';
import 'community_styles.dart';

/// Postingan dan komentar bisa digulir bareng.
/// Kolom tulis tetap ada di bawah.
class FoodHackCommentsSection extends StatefulWidget {
  const FoodHackCommentsSection({
    super.key,
    required this.postId,
    required this.postAuthor,
    required this.postContent,
    required this.commentsAnchor,
    required this.onCountChanged,
    required this.onSignIn,
    this.onChanged,
  });

  final int postId;
  final String postAuthor;
  final Widget postContent;
  final Key commentsAnchor;
  final ValueChanged<int> onCountChanged;
  final VoidCallback onSignIn;
  final VoidCallback? onChanged;

  @override
  State<FoodHackCommentsSection> createState() =>
      _FoodHackCommentsSectionState();
}

class _FoodHackCommentsSectionState extends State<FoodHackCommentsSection> {
  // Pisahkan draf komentar baru dari draf edit dan balasan.
  // Kalau kita batal membalas, komentar yang tadi sedang diketik masih ada.
  final _draft = TextEditingController();
  final _actionDraft = TextEditingController();
  final _composerFocus = FocusNode();
  final _likesInProgress = <int>{};
  // Setiap hasil suka punya penanda unik.
  // Jadi, kita bisa membedakan dua respons meski jumlah sukanya sama.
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
    _composerFocus.dispose();
    super.dispose();
  }

  Future<FoodHackCommentList> _fetch() async {
    final previousLikes = Map.of(_confirmedLikes);
    final result = await _api.fetchFoodHackComments(widget.postId);
    if (mounted) {
      // Jangan sampai data lama menimpa hasil suka yang masuk selama proses refresh.
      _confirmedLikes.removeWhere((id, like) => previousLikes[id] == like);
      widget.onCountChanged(result.comments.length);
    }
    return result;
  }

  Future<void> _reload() async {
    // Kalau daftar masih dimuat ulang, tunggu sampai selesai dulu.
    if (_isReloading) return;
    _isReloading = true;
    final result = _fetch();
    setState(() {
      _comments = result;
    });
    try {
      await result;
    } catch (_) {
      // FutureBuilder yang menampilkan pesan gagal dan tombol coba lagi.
    } finally {
      _isReloading = false;
    }
  }

  void _startEditing(FoodHackComment comment) {
    if (_isMutating) return;
    // Mulai edit dari isi komentar lama tanpa menyentuh draf komentar baru.
    _actionDraft.text = comment.content;
    setState(() {
      _editingId = comment.id;
      _replyTarget = null;
      _error = null;
    });
    _composerFocus.requestFocus();
  }

  void _startReply(FoodHackComment comment) {
    if (_isMutating || _replyTarget?.id == comment.id) return;
    // Kalau cuma pindah tujuan balasan, pertahankan teks yang sudah kita ketik.
    if (_replyTarget == null) _actionDraft.clear();
    setState(() {
      _replyTarget = comment;
      _editingId = null;
      _error = null;
    });
    _composerFocus.requestFocus();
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
    // Tanpa ID edit dan tujuan balasan, berarti kita sedang menulis komentar biasa.
    final isNewComment = editingId == null && replyTarget == null;
    final draft = isNewComment ? _draft : _actionDraft;
    final content = draft.text.trim();
    // Cek isi setelah spasi di kedua ujung dibuang.
    // Balasan juga ikut batas 2.000 karakter.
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
      // Balasan dibuat seperti komentar baru dengan tambahan parent_id.
      // Kalau edit, kita pakai ID komentar yang sudah ada.
      final count = editingId == null
          ? await _api.createFoodHackComment(widget.postId, content,
              parentId: replyTarget?.id)
          : await _api.updateFoodHackComment(widget.postId, editingId, content);
      if (!mounted) return;
      // Kosongkan draf yang berhasil dikirim saja.
      // Draf lainnya tetap ada.
      if (isNewComment) {
        draft.clear();
      } else {
        _resetComposerAction();
      }
      await _refreshAfterMutation(count);
    } on FoodHackCommentNotFound {
      // Komentar yang kita balas bisa dihapus saat kita masih mengetik.
      // Muat ulang daftarnya tanpa membuang tulisan kita.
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
      final confirmed = await showCommunityDeleteDialog(
        context,
        title: 'Hapus komentar?',
        message: 'Komentar ini akan dihapus secara permanen.',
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

  // Kalau komentar yang dihapus sedang diedit atau dibalas, keluar dari mode itu.
  void _resetIfTargetDeleted(FoodHackComment comment) {
    if (_editingId == comment.id || _replyTarget?.id == comment.id) {
      _resetComposerAction();
    }
  }

  // onCountChanged memperbarui jumlah komentar di detail.
  // onChanged memberi tahu feed kalau ada perubahan.
  // Setelah itu, _reload mengambil daftar komentar terbaru.
  Future<void> _refreshAfterMutation(int count) async {
    widget.onCountChanged(count);
    widget.onChanged?.call();
    if (mounted) await _reload();
  }

  Future<void> _toggleLike(int commentId) async {
    // Cegah ketukan ganda di komentar yang sama.
    // Komentar lain masih bisa disukai.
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
    return PopScope(
      canPop: !_isMutating,
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: CommunityStyles.maxWidth,
          child: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  FutureBuilder<FoodHackCommentList>(
                future: _comments,
                builder: (context, snapshot) {
                  final canComment =
                      snapshot.data?.canComment == true && !isGuest;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.all(
                              CommunityStyles.horizontalPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              widget.postContent,
                              const SizedBox(height: 12),
                              const Divider(color: CommunityStyles.line),
                              Semantics(
                                key: widget.commentsAnchor,
                                header: true,
                                child: Text(
                                  'Komentar',
                                  style: CommunityStyles.heading
                                      .copyWith(fontSize: 23),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _commentList(snapshot,
                                  isGuest: isGuest, canComment: canComment),
                            ],
                          ),
                        ),
                      ),
                      if (canComment || isGuest)
                        // Batasi tinggi kolom supaya keyboard nggak menutupi daftar.
                        _footer(canComment, constraints.maxHeight * .6),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _footer(bool canComment, double maxHeight) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CommunityStyles.cream,
        border: Border(top: BorderSide(color: CommunityStyles.line)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.symmetric(
            horizontal: CommunityStyles.horizontalPadding,
            vertical: 8,
          ),
          child: canComment
              ? _composer()
              : FilledButton.tonal(
                  onPressed: widget.onSignIn,
                  child: const Text('Masuk untuk berkomentar'),
                ),
        ),
      ),
    );
  }

  Widget _commentList(
    AsyncSnapshot<FoodHackCommentList> snapshot, {
    required bool isGuest,
    required bool canComment,
  }) {
    final data = snapshot.data;
    final waiting = snapshot.connectionState == ConnectionState.waiting;
    // Saat pertama dibuka, belum ada komentar yang bisa ditampilkan.
    // Kalau sedang refresh, daftar lama masih bisa dibaca sambil menunggu.
    if (data == null && waiting) {
      return const Center(
        child: CircularProgressIndicator(
          color: CommunityStyles.ink,
          semanticsLabel: 'Memuat komentar',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (waiting)
          const LinearProgressIndicator(
            color: CommunityStyles.ink,
            semanticsLabel: 'Memuat komentar',
          ),
        if (data == null) ...[
          const Text('Komentar gagal dimuat.', style: CommunityStyles.body),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _reload,
              child: const Text('Coba muat komentar lagi'),
            ),
          ),
        ] else if (data.comments.isEmpty)
          const Text('Belum ada komentar.', style: CommunityStyles.body)
        else
          for (final entry in data.threadedComments)
            _buildCommentCard(
              entry.comment,
              depth: entry.depth,
              isGuest: isGuest,
              canComment: canComment,
            ),
      ],
    );
  }

  // Kalau belum masuk, tombol suka dan balas mengarah ke login.
  // Kalau sudah masuk, kita cek izin dari Django dan aksi yang masih berjalan.
  Widget _buildCommentCard(
    FoodHackComment comment, {
    required int depth,
    required bool isGuest,
    required bool canComment,
  }) {
    final like = _confirmedLikes[comment.id];
    VoidCallback? onLike;
    VoidCallback? onReply;
    if (isGuest) {
      onLike = widget.onSignIn;
      onReply = widget.onSignIn;
    } else if (canComment) {
      if (!_likesInProgress.contains(comment.id)) {
        onLike = () => _toggleLike(comment.id);
      }
      if (!_isMutating) onReply = () => _startReply(comment);
    }

    return _CommentCard(
      key: ValueKey(comment.id),
      comment: comment,
      isPostAuthor:
          comment.isPostAuthor ?? (comment.author == widget.postAuthor),
      depth: depth,
      canInteract: canComment || isGuest,
      canManage: comment.canEdit && canComment,
      likeCount: like?.count ?? comment.likeCount,
      hasLiked: like?.hasLiked ?? comment.hasLiked,
      onLike: onLike,
      onReply: onReply,
      onEdit: _isMutating ? null : () => _startEditing(comment),
      onDelete: _isMutating ? null : () => _delete(comment),
    );
  }

  Widget _composer() {
    final isEditing = _editingId != null;
    final replyTarget = _replyTarget;
    final isReplying = replyTarget != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isEditing || isReplying)
          Row(
            children: [
              Expanded(
                child: Text(
                  replyTarget == null
                      ? 'Edit komentar'
                      : 'Membalas kepada ${replyTarget.author}',
                  style: CommunityStyles.body,
                ),
              ),
              TextButton(
                onPressed: _isMutating ? null : _resetComposerAction,
                child: Text(isEditing ? 'Batal edit' : 'Batal balas'),
              ),
            ],
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                focusNode: _composerFocus,
                // Mode edit dan balas berbagi controller.
                // Komentar biasa punya controller sendiri.
                controller: isEditing || isReplying ? _actionDraft : _draft,
                readOnly: _isMutating,
                minLines: 1,
                maxLines: 3,
                style: CommunityStyles.body,
                decoration: InputDecoration(
                  labelText: switch ((isEditing, isReplying)) {
                    (true, _) => 'Edit komentar',
                    (_, true) => 'Tulis balasan',
                    _ => 'Tulis komentar',
                  },
                  border: CommunityStyles.inputBorder,
                  enabledBorder: CommunityStyles.inputBorder,
                  filled: true,
                  fillColor: Colors.white,
                  errorText: _error,
                  errorMaxLines: 3,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: switch ((_isSaving, isEditing, isReplying)) {
                (true, true, _) => 'Menyimpan…',
                (true, _, _) => 'Mengirim…',
                (_, true, _) => 'Simpan komentar',
                (_, _, true) => 'Kirim balasan',
                _ => 'Kirim komentar',
              },
              onPressed: _isMutating ? null : _save,
              style:
                  IconButton.styleFrom(backgroundColor: CommunityStyles.action),
              icon: Icon(isEditing ? Icons.check : Icons.send_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({
    super.key,
    required this.comment,
    required this.isPostAuthor,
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
  final bool isPostAuthor;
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
    final localTime = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(comment.createdAt.toLocal()),
      alwaysUse24HourFormat: true,
    );
    return Container(
      width: double.infinity,
      // Batasi indentasi sampai dua tingkat supaya teks balasan tetap muat.
      margin:
          EdgeInsetsDirectional.only(start: depth.clamp(0, 2).toDouble() * 14),
      padding: EdgeInsetsDirectional.fromSTEB(isReply ? 10 : 0, 8, 0, 6),
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: isReply
              ? const BorderSide(color: CommunityStyles.line, width: 2)
              : BorderSide.none,
          bottom: const BorderSide(color: CommunityStyles.line),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                comment.author,
                style:
                    CommunityStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              if (comment.authorIsMerchant)
                const CommunityBadge('Merchant', color: CommunityStyles.pill),
              if (isPostAuthor)
                const CommunityBadge(
                  'Penulis Food Hack',
                  color: CommunityStyles.foodHack,
                ),
              Text(
                '${formatCommunityDate(comment.createdAt)} · $localTime',
                style: CommunityStyles.body
                    .copyWith(color: CommunityStyles.muted, fontSize: 11),
              ),
            ],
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
            Row(
              children: [
                Expanded(
                  child: Wrap(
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
                      TextButton(
                          onPressed: onReply, child: const Text('Balas')),
                    ],
                  ),
                ),
                if (canManage)
                  CommunityEditDeleteMenu(
                    tooltip: 'Opsi komentar',
                    onEdit: onEdit,
                    onDelete: onDelete,
                  ),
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
