import 'package:flutter/material.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

import '../../../widgets/app_drawer.dart';
import '../models/community_models.dart';
import '../services/community_api.dart';
import '../widgets/community_app_bar.dart';
import '../widgets/community_styles.dart';

class FoodHackDetailPage extends StatefulWidget {
  const FoodHackDetailPage({super.key, required this.postId});

  final int postId;

  @override
  State<FoodHackDetailPage> createState() => _FoodHackDetailPageState();
}

class _FoodHackDetailPageState extends State<FoodHackDetailPage> {
  late final CommunityApi _api;
  late Future<FoodHackDetail> _detail;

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
    });
    try {
      await result;
    } catch (_) {
      // FutureBuilder menampilkan error setelah terhubung ke Future ini.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CommunityStyles.cream,
      appBar: buildCommunityAppBar(context),
      drawer: const AppDrawer(currentId: 'community'),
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
            if (detail != null) return _FoodHackContent(detail: detail);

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
    );
  }
}

class _FoodHackContent extends StatelessWidget {
  const _FoodHackContent({required this.detail});

  final FoodHackDetail detail;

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
                  Semantics(
                    label: detail.hasUpvoted ? 'Sudah diapresiasi' : null,
                    child: _DetailCount(
                      text: '${post.upvoteCount} apresiasi',
                      background: CommunityStyles.ink,
                      foreground: Colors.white,
                      icon: Icons.arrow_upward,
                    ),
                  ),
                  _DetailCount(
                    text: '${detail.commentCount} komentar',
                    background: CommunityStyles.pill,
                    foreground: CommunityStyles.ink,
                  ),
                ],
              ),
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
