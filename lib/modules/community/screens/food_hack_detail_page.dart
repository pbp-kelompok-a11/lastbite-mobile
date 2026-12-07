import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_app_bar.dart';
import '../widgets/community_styles.dart';
import '../widgets/food_hack_comments_section.dart';
import 'food_hack_form_page.dart';

class FoodHackDetailPage extends StatefulWidget {
  const FoodHackDetailPage({super.key, required this.postId, this.onChanged});

  final int postId;
  final VoidCallback? onChanged;

  @override
  State<FoodHackDetailPage> createState() => _FoodHackDetailPageState();
}

class _FoodHackDetailPageState extends State<FoodHackDetailPage> {
  final _commentsKey = GlobalKey();
  late final CommunityApi _api;
  late Future<FoodHackDetail> _detail;
  bool _isDeleting = false;
  bool _isTogglingUpvote = false;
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
      _upvote = null;
      _commentCount = null;
    });
    try {
      await result;
    } catch (_) {
      // FutureBuilder menampilkan error setelah terhubung ke Future ini.
    }
  }

  void _scrollToComments() {
    final context = _commentsKey.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 220),
      );
    }
  }

  Future<void> _toggleUpvote() async {
    if (_isMutating) return;
    setState(() => _isTogglingUpvote = true);
    try {
      final result = await _api.toggleFoodHackUpvote(widget.postId);
      if (!mounted) return;

      // Gunakan keadaan yang dikonfirmasi Django, termasuk suara pengguna lain.
      setState(() => _upvote = result);
      widget.onChanged?.call();
    } on FoodHackNotFound {
      if (!mounted) return;
      widget.onChanged?.call();
      await _retry();
    } on FoodHackMutationFailure catch (error) {
      if (mounted) _showMessage(error.message ?? 'Suka gagal diperbarui.');
    } catch (_) {
      if (mounted) {
        _showMessage('Suka belum bisa dikonfirmasi.');
      }
    } finally {
      if (mounted) setState(() => _isTogglingUpvote = false);
    }
  }

  Future<void> _edit(FoodHack post) async {
    if (_isMutating) return;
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
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hapus Food Hack?'),
          content: const Text('Postingan ini akan dihapus secara permanen.'),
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
        appBar: buildCommunityAppBar(context, accountEnabled: !_isMutating),
        drawer: const AppDrawer(currentId: 'community'),
        drawerEnableOpenDragGesture: !_isMutating,
        body: SafeArea(
          top: false,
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
                return _FoodHackContent(
                  detail: detail,
                  hasUpvoted: _upvote?.hasUpvoted ?? detail.post.hasUpvoted,
                  upvoteCount: _upvote?.upvoteCount ?? detail.post.upvoteCount,
                  commentCount: _commentCount ?? detail.commentCount,
                  onShowComments: _scrollToComments,
                  comments: FoodHackCommentsSection(
                    key: _commentsKey,
                    postId: widget.postId,
                    onCountChanged: (count) {
                      if (_commentCount != count) {
                        setState(() => _commentCount = count);
                      }
                    },
                    onChanged: widget.onChanged,
                  ),
                  onUpvote: _isMutating ? null : _toggleUpvote,
                  onEdit: _isMutating ? null : () => _edit(detail.post),
                  onDelete: _isMutating ? null : _delete,
                );
              }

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
                      TextButton(
                        onPressed: () => Navigator.maybePop(context),
                        child: const Text('Kembali ke Community'),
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
}

class _FoodHackContent extends StatelessWidget {
  const _FoodHackContent({
    required this.detail,
    required this.hasUpvoted,
    required this.upvoteCount,
    required this.commentCount,
    required this.onShowComments,
    required this.comments,
    required this.onUpvote,
    required this.onEdit,
    required this.onDelete,
  });

  final FoodHackDetail detail;
  final bool hasUpvoted;
  final int upvoteCount;
  final int commentCount;
  final VoidCallback onShowComments;
  final Widget comments;
  final VoidCallback? onUpvote;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final post = detail.post;
    final localDate = post.createdAt.toLocal();
    final shortDate =
        MaterialLocalizations.of(context).formatShortMonthDay(localDate);
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: CommunityStyles.maxWidth,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: CommunityStyles.horizontalPadding,
            vertical: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                post.title,
                style: CommunityStyles.heading
                    .copyWith(fontSize: 34, height: 1.15),
              ),
              const SizedBox(height: 10),
              Text(
                '${post.author} · $shortDate ${localDate.year}',
                style:
                    CommunityStyles.body.copyWith(color: CommunityStyles.muted),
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
                  if (detail.canUpvote)
                    Semantics(
                      toggled: hasUpvoted,
                      child: FilledButton.icon(
                        onPressed: onUpvote,
                        icon: Icon(
                            hasUpvoted ? Icons.favorite : Icons.favorite_border,
                            size: 14),
                        label: Text('$upvoteCount suka'),
                        style: FilledButton.styleFrom(
                          backgroundColor: hasUpvoted
                              ? CommunityStyles.ink
                              : CommunityStyles.pill,
                          foregroundColor:
                              hasUpvoted ? Colors.white : CommunityStyles.ink,
                          textStyle: CommunityStyles.body
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    )
                  else
                    _DetailCount(
                      text: '$upvoteCount suka',
                      background: CommunityStyles.ink,
                      foreground: Colors.white,
                      icon: Icons.favorite_border,
                    ),
                  TextButton(
                    onPressed: onShowComments,
                    style: TextButton.styleFrom(
                      backgroundColor: CommunityStyles.pill,
                      foregroundColor: CommunityStyles.ink,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      textStyle: CommunityStyles.body
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    child: Text('$commentCount komentar'),
                  ),
                ],
              ),
              if (detail.canEdit) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Food Hack'),
                    ),
                    TextButton.icon(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Hapus Food Hack'),
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              comments,
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailCount extends StatelessWidget {
  const _DetailCount({
    required this.text,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration:
          ShapeDecoration(color: background, shape: const StadiumBorder()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text.rich(
          TextSpan(children: [
            if (icon != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(icon, size: 14, color: foreground),
                ),
              ),
            TextSpan(text: text),
          ]),
          style: CommunityStyles.body.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
