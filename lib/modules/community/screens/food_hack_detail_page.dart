import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../auth/services/auth_service.dart';
import '../../../widgets/app_drawer.dart';
import '../../../widgets/app_header.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_badge.dart';
import '../widgets/community_edit_delete_menu.dart';
import '../widgets/community_styles.dart';
import '../widgets/food_hack_comments_section.dart';
import 'food_hack_form_page.dart';

class FoodHackDetailPage extends StatefulWidget {
  const FoodHackDetailPage({
    super.key,
    required this.postId,
    this.onChanged,
    this.showCommentsOnOpen = false,
  });

  final int postId;
  final VoidCallback? onChanged;
  final bool showCommentsOnOpen;

  @override
  State<FoodHackDetailPage> createState() => _FoodHackDetailPageState();
}

class _FoodHackDetailPageState extends State<FoodHackDetailPage> {
  final _commentsAnchor = GlobalKey();
  late final CommunityApi _api;
  late Future<FoodHackDetail> _detail;
  bool _isDeleting = false;
  bool _isTogglingUpvote = false;
  late bool _scrollToCommentsAfterLoad = widget.showCommentsOnOpen;
  // Simpan jumlah suka dan komentar terbaru di sini.
  // Jadi, kita nggak perlu memuat ulang seluruh detail setiap kali angkanya berubah.
  ({bool hasUpvoted, int upvoteCount})? _upvote;
  int? _commentCount;

  bool get _isMutating => _isDeleting || _isTogglingUpvote;

  @override
  void initState() {
    super.initState();
    _api = CommunityApi(context.read<CookieRequest>());
    _detail = _api.fetchFoodHackDetail(widget.postId);
  }

  Future<void> _retry() async {
    final result = _api.fetchFoodHackDetail(widget.postId);
    setState(() {
      _detail = result;
      // Saat detail dimuat ulang, angka dari respons baru jadi acuan lagi.
      _upvote = null;
      _commentCount = null;
    });
    try {
      await result;
    } catch (_) {
      // Error dari Future ini sudah ditampilkan oleh FutureBuilder.
    }
  }

  void _scrollToComments() {
    final anchor = _commentsAnchor.currentContext;
    if (anchor != null) {
      Scrollable.ensureVisible(
        anchor,
        duration: const Duration(milliseconds: 220),
      );
    }
  }

  Future<void> _toggleUpvote() async {
    // Tunggu aksi sebelumnya selesai supaya suka dan hapus nggak diproses bersamaan.
    if (_isMutating) return;
    setState(() => _isTogglingUpvote = true);
    try {
      final result = await _api.toggleFoodHackUpvote(widget.postId);
      if (!mounted) return;

      // Pakai jumlah suka dari Django karena orang lain juga bisa menekan suka.
      setState(() => _upvote = result);
      widget.onChanged?.call();
    } on FoodHackNotFound {
      if (!mounted) return;
      widget.onChanged?.call();
      await _retry();
    } on FoodHackMutationFailure catch (error) {
      if (mounted) _showMessage(error.message ?? 'Suka gagal diperbarui.');
    } catch (_) {
      if (mounted) await _verifyUpvote();
    } finally {
      if (mounted) setState(() => _isTogglingUpvote = false);
    }
  }

  // Kalau responsnya putus, cek lewat GET.
  // Mengulang POST malah bisa membatalkan suka yang tadi berhasil disimpan.
  Future<void> _verifyUpvote() async {
    try {
      final detail = await _api.fetchFoodHackDetail(widget.postId);
      if (!mounted) return;
      setState(() {
        _upvote = (
          hasUpvoted: detail.post.hasUpvoted,
          upvoteCount: detail.post.upvoteCount,
        );
      });
      widget.onChanged?.call();
    } on FoodHackNotFound {
      if (!mounted) return;
      widget.onChanged?.call();
      await _retry();
    } catch (_) {
      if (mounted) _showMessage('Suka belum bisa dikonfirmasi.');
    }
  }

  Future<void> _edit(FoodHack post) async {
    if (_isMutating) return;
    // Kirim postingan ke form supaya judul dan isi lama langsung muncul.
    final id = await Navigator.of(context).push(
      MaterialPageRoute<int>(builder: (_) => FoodHackFormPage(post: post)),
    );
    if (!mounted || id == null) return;

    widget.onChanged?.call();
    _showMessage('Perubahan Food Hack disimpan.');
    await _retry();
  }

  Future<void> _delete() async {
    if (_isMutating) return;
    setState(() => _isDeleting = true);
    try {
      final confirmed = await showCommunityDeleteDialog(
        context,
        title: 'Hapus Food Hack?',
        message: 'Postingan ini akan dihapus secara permanen.',
      );
      // Kalau dialog ditutup tanpa memilih Hapus, jangan kirim request.
      if (!mounted || confirmed != true) return;

      await _api.deleteFoodHack(widget.postId);
      if (!mounted) return;
      widget.onChanged?.call();
      _showMessage('Food Hack berhasil dihapus.');
      Navigator.of(context).pop();
    } on FoodHackNotFound {
      if (!mounted) return;
      widget.onChanged?.call();
      await _retry();
    } on FoodHackMutationFailure catch (error) {
      if (mounted) _showMessage(error.message ?? 'Food Hack gagal dihapus.');
    } catch (_) {
      if (mounted) {
        _showMessage('Penghapusan belum bisa dikonfirmasi. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isMutating,
      child: Scaffold(
        backgroundColor: CommunityStyles.cream,
        appBar: AppHeader(title: 'Community', enabled: !_isMutating),
        drawer: const AppDrawer(currentId: 'community'),
        drawerEnableOpenDragGesture: !_isMutating,
        body: SafeArea(
          top: false,
          bottom: false,
          child: FutureBuilder<FoodHackDetail>(
            future: _detail,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: CommunityStyles.ink,
                    semanticsLabel: 'Memuat detail Food Hack',
                  ),
                );
              }
              final detail = snapshot.data;
              if (detail != null) {
                return _buildDetail(context, detail);
              }

              // Kalau postingan sudah dihapus, sembunyikan tombol Coba lagi.
              final missing = snapshot.error is FoodHackNotFound;
              return Center(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.all(CommunityStyles.horizontalPadding),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        missing
                            ? 'Food Hack tidak ditemukan.'
                            : 'Detail Food Hack gagal dimuat.',
                        style: CommunityStyles.body,
                        textAlign: TextAlign.center,
                      ),
                      if (!missing)
                        TextButton(
                          onPressed: _retry,
                          child: const Text('Coba lagi'),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDetail(BuildContext context, FoodHackDetail detail) {
    // Tunggu sampai Flutter tahu posisi judul Komentar sebelum menggeser layar.
    // Cukup geser sekali supaya layar nggak lompat lagi saat jumlah suka berubah.
    if (_scrollToCommentsAfterLoad) {
      _scrollToCommentsAfterLoad = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scrollToComments();
      });
    }

    void signIn() => AuthService.openLogin(context);
    // Guest bisa lanjut ke login.
    // Akun yang sudah masuk tetap mengikuti izin dari Django.
    VoidCallback? onUpvote;
    if (!context.watch<CookieRequest>().loggedIn) {
      onUpvote = signIn;
    } else if (detail.canUpvote && !_isMutating) {
      onUpvote = _toggleUpvote;
    }

    return FoodHackCommentsSection(
      postId: widget.postId,
      postAuthor: detail.post.author,
      commentsAnchor: _commentsAnchor,
      // Jumlah komentar di atas postingan mengikuti daftar yang baru dimuat.
      onCountChanged: (count) {
        if (mounted && _commentCount != count) {
          setState(() => _commentCount = count);
        }
      },
      onChanged: widget.onChanged,
      onSignIn: signIn,
      postContent: _FoodHackContent(
        detail: detail,
        hasUpvoted: _upvote?.hasUpvoted ?? detail.post.hasUpvoted,
        upvoteCount: _upvote?.upvoteCount ?? detail.post.upvoteCount,
        commentCount: _commentCount ?? detail.commentCount,
        onShowComments: _scrollToComments,
        onUpvote: onUpvote,
        onEdit: _isMutating ? null : () => _edit(detail.post),
        onDelete: _isMutating ? null : _delete,
      ),
    );
  }
}

class _FoodHackContent extends StatelessWidget {
  const _FoodHackContent({
    required this.detail,
    required this.hasUpvoted,
    required this.upvoteCount,
    required this.commentCount,
    required this.onShowComments,
    required this.onUpvote,
    required this.onEdit,
    required this.onDelete,
  });

  final FoodHackDetail detail;
  final bool hasUpvoted;
  final int upvoteCount;
  final int commentCount;
  final VoidCallback? onShowComments;
  final VoidCallback? onUpvote;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final post = detail.post;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                post.title,
                style: CommunityStyles.heading
                    .copyWith(fontSize: 34, height: 1.15),
              ),
            ),
            if (detail.canEdit)
              CommunityEditDeleteMenu(
                tooltip: 'Opsi Food Hack',
                onEdit: onEdit,
                onDelete: onDelete,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${post.author} · ${formatCommunityDate(post.createdAt)}',
              style:
                  CommunityStyles.body.copyWith(color: CommunityStyles.muted),
            ),
            if (post.authorIsMerchant)
              const CommunityBadge('Merchant', color: CommunityStyles.pill),
          ],
        ),
        const SizedBox(height: 10),
        const SizedBox(
          width: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: CommunityStyles.foodHack,
              borderRadius: CommunityStyles.cardRadius,
            ),
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Food Hack',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  color: CommunityStyles.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        if (post.content.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            post.content,
            style: CommunityStyles.body.copyWith(fontSize: 14),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Semantics(
              toggled: hasUpvoted,
              child: FilledButton.icon(
                onPressed: onUpvote,
                icon: Icon(hasUpvoted ? Icons.favorite : Icons.favorite_border,
                    size: 14),
                label: Text('$upvoteCount suka'),
                style: FilledButton.styleFrom(
                  backgroundColor:
                      hasUpvoted ? CommunityStyles.ink : CommunityStyles.pill,
                  foregroundColor:
                      hasUpvoted ? Colors.white : CommunityStyles.ink,
                  textStyle: CommunityStyles.body
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            TextButton(
              onPressed: onShowComments,
              style: TextButton.styleFrom(
                backgroundColor: CommunityStyles.pill,
                foregroundColor: CommunityStyles.ink,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                textStyle:
                    CommunityStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
              child: Text('$commentCount komentar'),
            ),
          ],
        ),
      ],
    );
  }
}
