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
    this.onSent,
  });

  final int postId;
  final ValueChanged<int> onCountChanged;
  final VoidCallback? onSent;

  @override
  State<FoodHackCommentsSection> createState() =>
      _FoodHackCommentsSectionState();
}

class _FoodHackCommentsSectionState extends State<FoodHackCommentsSection> {
  final _draft = TextEditingController();
  late final CommunityApi _api;
  late Future<FoodHackCommentList> _comments;
  bool _isSending = false;
  bool _isReloading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = CommunityApi(context.read<CookieRequest>());
    _comments = _fetch();
  }

  @override
  void dispose() {
    _draft.dispose();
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

  Future<void> _send() async {
    if (_isSending) return;
    final content = _draft.text.trim();
    if (content.isEmpty || content.runes.length > 2000) {
      setState(() {
        _error = content.isEmpty
            ? 'Komentar wajib diisi.'
            : 'Komentar maksimal 2.000 karakter.';
      });
      return;
    }

    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      final count = await _api.createFoodHackComment(widget.postId, content);
      if (!mounted) return;
      _draft.clear();
      widget.onCountChanged(count);
      widget.onSent?.call();
      await _reload();
    } on FoodHackNotFound {
      if (mounted) setState(() => _error = 'Food Hack tidak ditemukan.');
    } on FoodHackMutationFailure catch (error) {
      if (mounted) {
        setState(() {
          _error = error.content ?? error.message ?? 'Komentar gagal dikirim.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error =
              'Pengiriman belum bisa dikonfirmasi. Periksa daftar komentar.';
        });
        await _reload();
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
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
                  _CommentCard(comment: comment),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _composer() {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: CommunityStyles.line),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _draft,
          readOnly: _isSending,
          minLines: 2,
          maxLines: 5,
          style: CommunityStyles.body,
          decoration: InputDecoration(
            labelText: 'Tulis komentar',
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
        FilledButton(
          onPressed: _isSending ? null : _send,
          style:
              FilledButton.styleFrom(backgroundColor: CommunityStyles.action),
          child: Text(_isSending ? 'Mengirim…' : 'Kirim komentar'),
        ),
      ],
    );
  }
}

class _CommentCard extends StatelessWidget {
  const _CommentCard({required this.comment});

  final FoodHackComment comment;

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
        ],
      ),
    );
  }
}
