import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/community/models/community_feed.dart';
import 'package:lastbite_mobile/auth/screens/login_page.dart';
import 'package:lastbite_mobile/modules/community/screens/community_page.dart';
import 'package:lastbite_mobile/modules/community/screens/food_hack_detail_page.dart';
import 'package:lastbite_mobile/modules/community/screens/food_hack_form_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _foodHack(String title, {int id = 1}) => {
      'id': id,
      'post_type': 'food_hack',
      'title': title,
      'content': 'Panggang sampai renyah.',
      'author': 'Nadia',
      'upvote_count': 3,
      'created_at': '2026-12-02T04:30:00Z',
    };

const _review = {
  'id': 2,
  'post_type': 'review',
  'title': 'Paket makan siang',
  'content': 'Porsinya pas.',
  'author': 'Bima',
  'merchant_name': 'Dapur Kita',
  'rating': 5,
  'created_at': '2026-11-28T05:30:00Z',
};

Map<String, dynamic> _page(
  List<Map<String, dynamic>> posts, {
  int page = 1,
  int totalPages = 1,
}) =>
    {'page': page, 'total_pages': totalPages, 'results': posts};

Map<String, dynamic> _comment(
  int id,
  String content, {
  String author = 'Nadia',
  bool authorIsMerchant = false,
  bool? isPostAuthor,
  int? parentId,
  String? parentAuthor,
  bool canEdit = false,
  int likeCount = 0,
  bool hasLiked = false,
}) =>
    {
      'id': id,
      'author': author,
      'author_is_merchant': authorIsMerchant,
      if (isPostAuthor != null) 'is_post_author': isPostAuthor,
      'content': content,
      'created_at': '2026-12-02T04:30:00Z',
      'parent_id': parentId,
      'parent_author': parentAuthor,
      'can_edit': canEdit,
      'like_count': likeCount,
      'has_liked': hasLiked,
    };

class _FeedRequest extends CookieRequest {
  _FeedRequest(this.respond, {this.publish, this.comments});

  final Future<dynamic> Function(Uri url) respond;
  final Future<dynamic> Function(Uri url, Map<String, dynamic> data)? publish;
  final Future<dynamic> Function(Uri url)? comments;
  final urls = <Uri>[];

  @override
  Future<dynamic> login(String url, dynamic data) async {
    expect(Uri.parse(url).path, '/api/auth/login/');
    loggedIn = true;
    jsonData = {'username': 'Nadia', 'role': 'customer'};
    return jsonData;
  }

  @override
  Future<dynamic> get(String url) {
    final uri = Uri.parse(url);
    urls.add(uri);
    if (uri.path.endsWith('/comments/')) {
      return comments?.call(uri) ??
          Future.value({'results': [], 'can_comment': false});
    }
    return respond(uri);
  }

  @override
  Future<dynamic> postJson(String url, dynamic data) {
    return publish!(
        Uri.parse(url), jsonDecode(data as String) as Map<String, dynamic>);
  }
}

Future<void> _showFeed(
  WidgetTester tester,
  _FeedRequest request, {
  double width = 800,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  return tester.pumpWidget(Provider<CookieRequest>.value(
    value: request,
    child: const MaterialApp(home: CommunityPage()),
  ));
}

Future<void> _chooseOption(
  WidgetTester tester,
  String tooltip,
  String label,
) async {
  final options = find.byTooltip(tooltip);
  await tester.ensureVisible(options);
  await tester.tap(options);
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Suka dari feed, komentar, dan detail membuka login umum',
      (tester) async {
    final post = {..._foodHack('Roti panggang'), 'comment_count': 1};
    var mutations = 0;
    late final _FeedRequest request;
    request = _FeedRequest(
      (url) async => url.path.endsWith('/food-hacks/1/')
          ? {
              ...post,
              'can_upvote': request.loggedIn,
              'can_edit': false,
              'author_id': 1
            }
          : _page([post]),
      comments: (_) async => {
        'results': [_comment(4, 'Ada yang sudah mencoba?', likeCount: 2)],
        'can_comment': request.loggedIn,
      },
      publish: (url, _) async {
        expect(url.path, '/api/community/food-hacks/1/upvote/');
        mutations++;
        return {'post_id': 1, 'upvote_count': 4, 'has_upvoted': true};
      },
    );
    await _showFeed(tester, request);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, '3 suka'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Roti panggang'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, '1 komentar'));
    await tester.pumpAndSettle();
    expect(find.byType(FoodHackDetailPage), findsOneWidget);
    expect(find.text('Masuk untuk berkomentar').hitTestable(), findsOneWidget);
    final commentLike = find.widgetWithText(FilledButton, '2 suka');
    await tester.ensureVisible(commentLike);
    await tester.tap(commentLike);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final like = find.widgetWithText(FilledButton, '3 suka');
    await tester.ensureVisible(like);
    await tester.tap(like);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'Nadia');
    await tester.enterText(fields.last, 'kata-sandi');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(FoodHackDetailPage), findsOneWidget);
    expect(find.byTooltip('Kirim komentar'), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    expect(mutations, 0);
  });

  testWidgets(
      'Guest melihat urutan gabungan dari server dan dapat memuat ulang',
      (tester) async {
    final initialFeed = Completer<Map<String, dynamic>>();
    var feed = initialFeed.future;
    final request = _FeedRequest((_) => feed);

    await _showFeed(tester, request);
    expect(find.bySemanticsLabel('Memuat Community'), findsOneWidget);
    expect(request.urls.single.path, '/api/community/feed/');

    initialFeed.complete(_page([_review, _foodHack('Olah roti sisa')]));
    await tester.pumpAndSettle();
    expect(find.text('Olah roti sisa'), findsOneWidget);
    expect(find.text('3 suka'), findsOneWidget);
    expect(find.text('Paket makan siang'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Porsinya pas.')).maxLines, 3);
    expect(find.text('Bima · Dapur Kita · 28 Nov'), findsOneWidget);
    expect(find.bySemanticsLabel('5 dari 5 bintang'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Paket makan siang')).dy,
      lessThan(tester.getTopLeft(find.text('Olah roti sisa')).dy),
    );
    expect(request.urls, hasLength(1));

    feed = Future.value(_page([_foodHack('Olah roti dan pisang'), _review]));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Olah roti dan pisang'), findsOneWidget);
    expect(find.text('Olah roti sisa'), findsNothing);
    expect(request.urls, hasLength(2));
    expect(request.urls.last.queryParameters['page'], '1');
  });

  testWidgets('Guest membaca detail ulasan dan kembali ke filter yang sama',
      (tester) async {
    final request = _FeedRequest((url) async {
      if (url.path != '/api/community/reviews/2/') return _page([_review]);
      return {
        ..._review,
        'title': 'Paket makan siang masih hangat',
        'content': 'Pickup cepat dan makanannya hangat.',
        'rating': 4,
        'food_name': 'Paket makan siang',
        'pickup_date': '2026-11-27',
        'merchant_reply': {
          'content': 'Terima kasih sudah mampir.',
          'author': 'Adi',
          'updated_at': '2026-11-29T10:00:00Z',
        },
        'can_reply': false,
      };
    });
    await _showFeed(tester, request, width: 320);
    await tester.pumpAndSettle();
    final reviewFilter = find.widgetWithText(ChoiceChip, 'Ulasan');
    await tester.tap(reviewFilter);
    await tester.pumpAndSettle();
    final review = find.text('Paket makan siang');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(review);
    await tester.pumpAndSettle();

    expect(request.urls.last.path, '/api/community/reviews/2/');
    expect(find.text('Paket makan siang masih hangat'), findsOneWidget);
    expect(find.text('Bima · Dapur Kita · 28 Nov 2026'), findsOneWidget);
    expect(find.text('✓ Ulasan terverifikasi'), findsOneWidget);
    expect(
        find.text('Paket makan siang · Diambil 27 Nov 2026'), findsOneWidget);
    expect(find.bySemanticsLabel('4 dari 5 bintang'), findsOneWidget);
    expect(find.text('Pickup cepat dan makanannya hangat.'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.text('Pickup cepat dan makanannya hangat.'))
          .maxLines,
      isNull,
    );
    expect(find.text('Terima kasih sudah mampir.'), findsOneWidget);
    expect(find.text('Balasan dari Dapur Kita'), findsOneWidget);
    expect(find.text('Adi · 29 Nov 2026'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);

    expect(find.text('Kembali ke Community'), findsNothing);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(reviewFilter).selected, isTrue);
    expect(request.urls.last.path, '/api/community/reviews/2/');
  });

  testWidgets('Detail ulasan bisa dicoba lagi dan menangani ulasan yang hilang',
      (tester) async {
    var detailRequests = 0;
    final request = _FeedRequest((url) async {
      if (url.path != '/api/community/reviews/2/') return _page([_review]);
      if (++detailRequests == 1) throw Exception('Offline');
      if (detailRequests == 2) {
        return {..._review, 'merchant_reply': null, 'can_reply': false};
      }
      return {'code': 'verified_review_not_found'};
    })
      ..loggedIn = true
      ..jsonData = {'role': 'merchant'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paket makan siang'));
    await tester.pumpAndSettle();
    expect(find.text('Detail ulasan gagal dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Porsinya pas.'), findsOneWidget);
    expect(find.text('Balasan dari Dapur Kita'), findsNothing);
    expect(find.text('Balas ulasan'), findsNothing);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paket makan siang'));
    await tester.pumpAndSettle();
    expect(find.text('Ulasan terverifikasi tidak ditemukan.'), findsOneWidget);
    expect(find.text('✓ Ulasan terverifikasi'), findsNothing);
    expect(detailRequests, 3);
  });

  testWidgets('Merchant membalas ulasan dan mengedit balasan yang sama',
      (tester) async {
    final second = Completer<void>();
    final sent = <String>[];
    final request = _FeedRequest(
      (url) async => url.path == '/api/community/reviews/2/'
          ? {..._review, 'can_reply': true, 'merchant_reply': null}
          : _page([_review]),
      publish: (url, data) async {
        expect(url.path, '/api/community/reviews/2/reply/');
        sent.add(data['content'] as String);
        if (sent.length == 1) {
          return {
            'content': ['Balasan ditolak server.']
          };
        }
        if (sent.length == 2) await second.future;
        return {
          ..._review,
          'can_reply': true,
          'merchant_reply': {'content': sent.last},
        };
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'merchant'};
    await _showFeed(tester, request, width: 320);
    await tester.pumpAndSettle();
    final review = find.text('Paket makan siang');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -240));
    await tester.pumpAndSettle();
    await tester.tap(review);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Balas ulasan'));
    await tester.pumpAndSettle();
    final send = find.text('Kirim balasan');
    final input = find.byType(TextField);
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.ensureVisible(send);
    expect(tester.getBottomRight(send).dy, lessThan(560));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Balasan wajib diisi.'), findsOneWidget);
    await tester.enterText(input, 'x' * 2001);
    await tester.pumpAndSettle();
    expect(find.text('Balasan wajib diisi.'), findsNothing);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Balasan maksimal 2.000 karakter.'), findsOneWidget);
    expect(sent, isEmpty);

    await tester.enterText(input, '  Terima kasih!  ');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Balasan ditolak server.'), findsOneWidget);
    expect(
        tester.widget<TextField>(input).controller?.text, '  Terima kasih!  ');
    await tester.tap(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Menyimpan…'), findsOneWidget);
    expect(sent, ['Terima kasih!', 'Terima kasih!']);
    second.complete();
    await tester.pumpAndSettle();
    expect(find.text('Terima kasih!'), findsOneWidget);
    expect(find.text('Balasan dari Dapur Kita'), findsOneWidget);

    final edit = find.text('Edit balasan');
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller?.text, 'Terima kasih!');
    await tester.enterText(input, 'Belum disimpan.');
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(sent, hasLength(2));
    expect(find.text('Terima kasih!'), findsOneWidget);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await tester.enterText(input, 'Sampai jumpa lagi!');
    await tester.tap(find.text('Simpan balasan'));
    await tester.pumpAndSettle();
    expect(find.text('Sampai jumpa lagi!'), findsOneWidget);
    expect(find.text('Balasan dari Dapur Kita'), findsOneWidget);
    expect(find.text('Terima kasih!'), findsNothing);
  });

  testWidgets('Customer memilih pesanan dan menerbitkan ulasan sekali',
      (tester) async {
    const firstId = 'a1b2c3d4-0000-4000-8000-000000000001';
    const secondId = 'a1b2c3d4-0000-4000-8000-000000000002';
    final response = Completer<void>();
    final submissions = <Map<String, dynamic>>[];
    final created = {
      ..._review,
      'title': 'Review Nasi liwet',
      'content': 'Paket masih hangat.',
      'rating': 4,
    };
    var published = false;
    final request = _FeedRequest(
      (url) async {
        switch (url.path) {
          case '/api/community/reviewable-orders/':
            return {
              'results': [
                for (final (id, name) in [
                  (firstId, 'Roti isi'),
                  (secondId, 'Nasi liwet')
                ])
                  {
                    'id': id,
                    'food_name': name,
                    'merchant_name': 'Dapur Kita',
                    'pickup_date': '2026-11-28',
                    'total_price': '20000.00',
                  },
              ],
            };
          case '/api/community/reviews/2/':
            return {...created, 'merchant_reply': null};
          default:
            return _page([if (published) created]);
        }
      },
      publish: (url, data) async {
        expect(url.path, '/api/community/reviews/');
        submissions.add(data);
        await response.future;
        published = true;
        return {'id': 2};
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'customer'};
    await _showFeed(tester, request, width: 320);
    await tester.pumpAndSettle();
    final entry = find.text('Tulis ulasan');
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();

    final submit = find.text('Terbitkan ulasan');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Pilih pesanan yang ingin diulas.'), findsOneWidget);
    expect(find.text('Pilih rating 1 sampai 5 bintang.'), findsOneWidget);
    expect(find.text('Isi ulasan wajib diisi.'), findsOneWidget);
    expect(submissions, isEmpty);

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Nasi liwet ·'));
    await tester.pumpAndSettle();
    expect(find.text('Rp20.000'), findsOneWidget);
    await tester.tap(find.byTooltip('4 bintang'));
    await tester.enterText(find.byType(TextField), '  Paket masih hangat.  ');
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(submissions, [
      {
        'related_order': secondId,
        'rating': 4,
        'content': 'Paket masih hangat.'
      },
    ]);
    response.complete();
    await tester.pumpAndSettle();
    expect(find.text('Review Nasi liwet'), findsOneWidget);
    expect(find.bySemanticsLabel('4 dari 5 bintang'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Review Nasi liwet'), findsOneWidget);
  });

  testWidgets('Pesanan tunggal terpilih dan kegagalan mempertahankan draf',
      (tester) async {
    const id = 'a1b2c3d4-0000-4000-8000-000000000001';
    var loads = 0;
    final request = _FeedRequest(
      (url) async => url.path == '/api/community/reviewable-orders/'
          ? {
              'results': [
                if (++loads == 1)
                  {
                    'id': id,
                    'food_name': 'Roti isi',
                    'merchant_name': 'Dapur Kita',
                    'pickup_date': '2026-11-28',
                    'total_price': '20000.00',
                  },
              ],
            }
          : _page([]),
      publish: (_, data) async {
        expect(data['related_order'], id);
        return {
          'related_order': ['Pesanan tidak tersedia atau sudah diulas.']
        };
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'customer'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tulis ulasan'));
    await tester.pumpAndSettle();
    expect(find.text('Roti isi'), findsOneWidget);
    expect(find.byType(DropdownButton<String>), findsNothing);
    await tester.tap(find.byTooltip('5 bintang'));
    final input = find.byType(TextField);
    await tester.enterText(input, 'Draf ulasan.');
    await tester.tap(find.text('Terbitkan ulasan'));
    await tester.pumpAndSettle();
    expect(
        find.text('Pesanan tidak tersedia atau sudah diulas.'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller?.text, 'Draf ulasan.');
    await tester.tap(find.text('Muat ulang pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesanan selesai yang bisa diulas.'),
        findsOneWidget);
    expect(find.text('Terbitkan ulasan'), findsNothing);
  });

  testWidgets('Guest bisa mengganti kategori dan masuk untuk filter Disukai',
      (tester) async {
    final request = _FeedRequest((_) async => _page([]));
    await _showFeed(tester, request);
    await tester.pumpAndSettle();

    expect(find.text('Belum ada postingan Community.'), findsOneWidget);
    expect(find.text('Milikku'), findsNothing);
    expect(find.text('Masuk untuk berbagi'), findsOneWidget);
    expect(find.text('Tulis Food Hack'), findsNothing);
    expect(find.text('Tulis ulasan'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Food Hack'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada Food Hack.'), findsOneWidget);
    expect(find.text('Disukai'), findsOneWidget);
    expect(request.urls.last.queryParameters['post_type'], 'food_hack');

    await tester.tap(find.text('Disukai'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(request.urls.last.queryParameters['liked'], isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Ulasan'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada ulasan terverifikasi.'), findsOneWidget);
    expect(request.urls.last.queryParameters['post_type'], 'review');
  });

  testWidgets('Ulasan yang belum terkonfirmasi mengharuskan muat ulang pesanan',
      (tester) async {
    var loads = 0;
    var submissions = 0;
    final request = _FeedRequest(
      (url) async => url.path == '/api/community/reviewable-orders/'
          ? {
              'results': [
                if (++loads == 1)
                  {
                    'id': 'a1b2c3d4-0000-4000-8000-000000000001',
                    'food_name': 'Roti isi',
                    'merchant_name': 'Dapur Kita',
                    'pickup_date': '2026-11-28',
                    'total_price': '20000.00',
                  },
              ],
            }
          : _page([]),
      publish: (_, __) async {
        submissions++;
        return <String, dynamic>{};
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'customer'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tulis ulasan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Rotinya masih hangat.');
    await tester.tap(find.byTooltip('4 bintang'));
    final submit = find.widgetWithText(FilledButton, 'Terbitkan ulasan');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('5 bintang'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(submissions, 1);
    expect(find.text('Rotinya masih hangat.'), findsOneWidget);
    await tester.tap(find.text('Muat ulang pesanan'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesanan selesai yang bisa diulas.'),
        findsOneWidget);
    expect(submissions, 1);
  });

  testWidgets('Coba lagi memulihkan feed setelah jaringan gagal',
      (tester) async {
    var offline = true;
    final request = _FeedRequest((_) async {
      if (offline) throw Exception('Server offline');
      return _page([_foodHack('Olah roti sisa'), _review]);
    });
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    expect(find.text('Feed Community gagal dimuat.'), findsOneWidget);

    offline = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Olah roti sisa'), findsOneWidget);
    expect(find.text('Paket makan siang'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    expect(request.urls, hasLength(2));
    expect(request.urls.first, request.urls.last);
  });

  testWidgets('Respons error JSON tidak ditampilkan sebagai daftar kosong',
      (tester) async {
    final request =
        _FeedRequest((_) async => {'detail': 'Service unavailable'});
    await _showFeed(tester, request);
    await tester.pumpAndSettle();

    expect(find.text('Feed Community gagal dimuat.'), findsOneWidget);
    expect(find.text('Belum ada postingan Community.'), findsNothing);
  });

  testWidgets('Kembali dari halaman masuk mempertahankan pencarian Guest',
      (tester) async {
    final request = _FeedRequest((_) async => _page([]));
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'roti');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    final signIn = find.text('Masuk untuk berbagi');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'roti');
    expect(find.text('Tidak ada postingan yang cocok.'), findsOneWidget);
    expect(request.urls, hasLength(2));
  });

  testWidgets('Pencarian mereset halaman dan mengabaikan respons yang lama',
      (tester) async {
    final pendingPage = Completer<Map<String, dynamic>>();
    final request = _FeedRequest((url) async {
      if (url.queryParameters['page'] == '2') return pendingPage.future;
      if (url.queryParameters.containsKey('q')) {
        return _page([_foodHack('Hasil pencarian')]);
      }
      return _page([_foodHack('Postingan awal')], totalPages: 2);
    });
    await _showFeed(tester, request);
    await tester.pumpAndSettle();

    final nextPage = find.byTooltip('Halaman berikutnya');
    await tester.ensureVisible(nextPage);
    await tester.tap(nextPage);
    await tester.pump();
    expect(request.urls.last.queryParameters['page'], '2');

    await tester.enterText(find.byType(TextField), 'roti');
    await tester.pump(const Duration(milliseconds: 150));
    await tester.enterText(find.byType(TextField), 'roti & pisang');
    await tester.pump(const Duration(milliseconds: 200));
    expect(request.urls, hasLength(2));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(request.urls.last.queryParameters['q'], 'roti & pisang');
    expect(request.urls.last.queryParameters['page'], '1');
    expect(find.text('Hasil pencarian'), findsOneWidget);

    pendingPage
        .complete(_page([_foodHack('Postingan lama')], page: 2, totalPages: 2));
    await tester.pumpAndSettle();
    expect(find.text('Postingan lama'), findsNothing);
    expect(find.text('Hasil pencarian'), findsOneWidget);
  });

  testWidgets('Pindah halaman membawa kueri dan mengganti daftar postingan',
      (tester) async {
    final request = _FeedRequest((url) async {
      final page = int.parse(url.queryParameters['page']!);
      return _page(
        [_foodHack('Postingan halaman $page', id: page)],
        page: page,
        totalPages: 2,
      );
    });
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'roti');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    final nextPage = find.byTooltip('Halaman berikutnya');
    await tester.ensureVisible(nextPage);
    await tester.tap(nextPage);
    await tester.pumpAndSettle();

    expect(request.urls.last.queryParameters['q'], 'roti');
    expect(request.urls.last.queryParameters['page'], '2');
    expect(find.text('Postingan halaman 1'), findsNothing);
    expect(find.text('Postingan halaman 2'), findsOneWidget);
    expect(find.text('Halaman 2 dari 2'), findsOneWidget);
    final nextButton = find.byWidgetPredicate(
      (widget) =>
          widget is IconButton && widget.tooltip == 'Halaman berikutnya',
    );
    expect(tester.widget<IconButton>(nextButton).onPressed, isNull);
  });

  testWidgets(
      'Detail memakai data terbaru dan kembali ke posisi feed yang sama',
      (tester) async {
    final request = _FeedRequest((url) async {
      if (url.path == '/api/community/food-hacks/2/') {
        return {
          ..._foodHack('Judul dari detail', id: 2),
          'content': 'Isi terbaru dari Django.',
          'author_id': 30,
          'upvote_count': 7,
          'comment_count': 2,
          'has_upvoted': false,
          'can_edit': false,
        };
      }
      final page = int.parse(url.queryParameters['page']!);
      return _page(
        [_foodHack('Postingan halaman $page', id: page)],
        page: page,
        totalPages: 2,
      );
    },
        comments: (url) async => {
              'results': [_comment(1, 'Bagus!'), _comment(2, 'Terima kasih.')],
              'can_comment': false,
            });
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Food Hack'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'roti');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    final nextPage = find.byTooltip('Halaman berikutnya');
    await tester.ensureVisible(nextPage);
    await tester.tap(nextPage);
    await tester.pumpAndSettle();

    final card = find.text('Postingan halaman 2');
    await tester.ensureVisible(card);
    final feedScroll = tester
        .widget<CustomScrollView>(find.byType(CustomScrollView))
        .controller!;
    final offset = feedScroll.offset;
    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(find.byType(FoodHackDetailPage), findsOneWidget);
    expect(find.text('Judul dari detail'), findsOneWidget);
    expect(find.text('Isi terbaru dari Django.'), findsOneWidget);
    expect(find.byTooltip('Opsi Food Hack'), findsNothing);
    expect(find.textContaining('7 suka'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '7 suka'), findsOneWidget);
    expect(find.text('2 komentar'), findsOneWidget);
    final requestCount = request.urls.length;

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(card, findsOneWidget);
    expect(find.text('Halaman 2 dari 2'), findsOneWidget);
    expect(find.text('roti'), findsOneWidget);
    final tab = find.widgetWithText(ChoiceChip, 'Food Hack');
    expect(tester.widget<ChoiceChip>(tab).selected, isTrue);
    expect(feedScroll.offset, offset);
    expect(request.urls, hasLength(requestCount));
  });

  testWidgets('Detail bisa dicoba lagi dan menampilkan posting yang terhapus',
      (tester) async {
    var detailRequests = 0;
    final request = _FeedRequest((url) async {
      if (url.path == '/api/community/food-hacks/1/') {
        detailRequests++;
        if (detailRequests == 1) throw Exception('Server offline');
        return {'code': 'food_hack_not_found'};
      }
      return _page([_foodHack('Olah roti sisa')]);
    });
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Olah roti sisa'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Food Hack gagal dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Food Hack tidak ditemukan.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    expect(find.text('Kembali ke Community'), findsNothing);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Olah roti sisa'), findsOneWidget);
  });

  testWidgets(
      'Customer dapat menerbitkan satu post dari form lalu membuka detail',
      (tester) async {
    final saved = Completer<Map<String, dynamic>>();
    final postBodies = <Map<String, dynamic>>[];
    final request = _FeedRequest(
      (url) async {
        if (url.path == '/api/community/food-hacks/42/') {
          return {
            ..._foodHack('Simpan roti', id: 42),
            'content': 'Gunakan wadah tertutup.',
            'author_id': 1,
            'comment_count': 0,
            'has_upvoted': false,
            'can_edit': true,
          };
        }
        return _page([]);
      },
      publish: (url, body) {
        expect(url.path, '/api/community/food-hacks/');
        postBodies.add(body);
        return saved.future;
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'customer'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tulis Food Hack'));
    await tester.pumpAndSettle();
    expect(find.byType(FoodHackFormPage), findsOneWidget);

    final button = find.text('Terbitkan');
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, '   ');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Judul wajib diisi.'), findsOneWidget);
    expect(find.text('Isi Food Hack wajib diisi.'), findsOneWidget);

    await tester.enterText(fields.first, 'x' * 256);
    await tester.enterText(fields.last, 'Gunakan wadah tertutup.');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Judul maksimal 255 karakter.'), findsOneWidget);
    expect(postBodies, isEmpty);

    await tester.enterText(fields.first, '  Simpan roti  ');
    await tester.enterText(fields.last, '  Gunakan wadah tertutup.  ');
    await tester.tap(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Menerbitkan…'), findsOneWidget);
    expect(postBodies, [
      {'title': 'Simpan roti', 'content': 'Gunakan wadah tertutup.'},
    ]);

    saved.complete({'id': 42});
    await tester.pumpAndSettle();
    expect(find.byType(FoodHackDetailPage), findsOneWidget);
    expect(find.text('Simpan roti'), findsOneWidget);
    expect(find.text('Food Hack berhasil diterbitkan.'), findsOneWidget);
    expect(request.urls.where((url) => url.path == '/api/community/feed/'),
        hasLength(2));
  });

  testWidgets('Merchant melihat error server tanpa kehilangan isian',
      (tester) async {
    final request = _FeedRequest(
      (_) async => _page([]),
      publish: (url, body) async => {
        'content': ['Isi perlu diperbaiki.']
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'merchant'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tulis Food Hack'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'Simpan roti');
    await tester.enterText(fields.last, 'Gunakan wadah tertutup.');
    await tester.tap(find.text('Terbitkan'));
    await tester.pumpAndSettle();

    expect(find.text('Isi perlu diperbaiki.'), findsOneWidget);
    expect(find.text('Simpan roti'), findsOneWidget);
    expect(find.text('Gunakan wadah tertutup.'), findsOneWidget);
    await tester.enterText(fields.last, 'Simpan dalam wadah kering.');
    await tester.pumpAndSettle();
    expect(find.text('Isi perlu diperbaiki.'), findsNothing);
  });

  testWidgets('Owner bisa mengedit dengan isian awal dan melihat hasil di feed',
      (tester) async {
    var title = 'Simpan roti';
    var content = 'Panggang sampai renyah.';
    final request = _FeedRequest(
      (url) async {
        final post = {..._foodHack(title), 'content': content};
        if (url.path == '/api/community/food-hacks/1/') {
          return {
            ...post,
            'author_id': 1,
            'comment_count': 2,
            'has_upvoted': false,
            'can_edit': true,
          };
        }
        return _page([post]);
      },
      publish: (url, fields) async {
        expect(url.path, '/api/community/food-hacks/1/edit/');
        title = fields['title'] as String;
        content = fields['content'] as String;
        return {'id': 1};
      },
    );
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsNothing);
    await _chooseOption(tester, 'Opsi Food Hack', 'Edit');

    final fields = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(fields.first).controller?.text, title);
    expect(tester.widget<TextFormField>(fields.last).controller?.text, content);
    await tester.enterText(fields.first, '  Bekukan roti  ');
    await tester.enterText(fields.last, 'Masukkan ke dalam freezer.');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    expect(find.text('Bekukan roti'), findsOneWidget);
    expect(find.text('Masukkan ke dalam freezer.'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('Bekukan roti'), findsOneWidget);
    expect(find.text('Simpan roti'), findsNothing);
  });

  testWidgets(
      'Hapus hanya mengubah feed setelah konfirmasi dan sukses dari API',
      (tester) async {
    var attempts = 0;
    var deleted = false;
    final post = _foodHack('Simpan roti');
    final request = _FeedRequest(
      (url) async {
        if (url.path == '/api/community/food-hacks/1/') {
          return {
            ...post,
            'author_id': 1,
            'comment_count': 0,
            'has_upvoted': false,
            'can_edit': true,
          };
        }
        return _page(deleted ? [] : [post]);
      },
      publish: (url, fields) async {
        expect(url.path, '/api/community/food-hacks/1/delete/');
        expect(fields, isEmpty);
        attempts++;
        if (attempts == 1) return {'detail': 'Gagal menghapus.'};
        deleted = true;
        return {'id': 1};
      },
    );
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus'), findsNothing);
    final confirm = find.widgetWithText(FilledButton, 'Hapus');
    await _chooseOption(tester, 'Opsi Food Hack', 'Hapus');
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(attempts, 0);
    expect(find.text('Simpan roti'), findsOneWidget);

    await _chooseOption(tester, 'Opsi Food Hack', 'Hapus');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Gagal menghapus.'), findsOneWidget);
    expect(find.text('Simpan roti'), findsOneWidget);

    await _chooseOption(tester, 'Opsi Food Hack', 'Hapus');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.text('Simpan roti'), findsNothing);
    expect(find.text('Belum ada postingan Community.'), findsOneWidget);
  });

  testWidgets('Suka memakai hasil Django dan menyelaraskan detail dan feed',
      (tester) async {
    final firstUpvote = Completer<void>();
    var count = 3;
    var hasUpvoted = false;
    var attempts = 0;
    final request = _FeedRequest(
      (url) async {
        final post = {
          ..._foodHack('Simpan roti'),
          'upvote_count': count,
          'has_upvoted': hasUpvoted,
        };
        if (url.path == '/api/community/food-hacks/1/') {
          return {
            ...post,
            'author_id': 1,
            'comment_count': 0,
            'can_upvote': true,
            'can_edit': false,
          };
        }
        return _page([post]);
      },
      publish: (url, fields) async {
        expect(url.path, '/api/community/food-hacks/1/upvote/');
        expect(fields, isEmpty);
        attempts++;
        if (attempts == 1) {
          await firstUpvote.future;
          count = 8;
          hasUpvoted = true;
        } else if (attempts == 2) {
          return {'detail': 'Suka gagal diperbarui.'};
        } else {
          count = 7;
          hasUpvoted = false;
        }
        return {'post_id': 1, 'upvote_count': count, 'has_upvoted': hasUpvoted};
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'customer'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    final card = find.text('Simpan roti');
    await tester.tap(card);
    await tester.pumpAndSettle();

    final initialButton = find.widgetWithText(FilledButton, '3 suka');
    await tester.tap(initialButton);
    await tester.tap(initialButton);
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(tester.widget<FilledButton>(initialButton).onPressed, isNull);

    firstUpvote.complete();
    await tester.pumpAndSettle();
    final votedButton = find.widgetWithText(FilledButton, '8 suka');
    expect(votedButton, findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('8 suka'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Sudah disukai')), findsWidgets);
    await tester.tap(card);
    await tester.pumpAndSettle();

    await tester.tap(votedButton);
    await tester.pumpAndSettle();
    expect(find.text('Suka gagal diperbarui.'), findsOneWidget);
    expect(votedButton, findsOneWidget);

    await tester.tap(votedButton);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, '7 suka'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('7 suka'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Sudah disukai')), findsNothing);
  });

  testWidgets(
      'Feed membedakan ulasan tanpa rating dan Food Hack tanpa jumlah komentar',
      (tester) async {
    final request = _FeedRequest((_) async => _page([
          {..._review, 'rating': null},
          {..._foodHack('Roti panggang'), 'author_is_merchant': true},
        ]));
    await _showFeed(tester, request);
    await tester.pumpAndSettle();

    expect(find.text('✓ Ulasan terverifikasi'), findsOneWidget);
    expect(find.textContaining('Bima · Dapur Kita ·'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.byIcon(Icons.star_border_rounded), findsNothing);
    expect(find.text('Merchant'), findsOneWidget);
    expect(find.text('3 suka'), findsOneWidget);
    expect(find.byIcon(Icons.chat_bubble_outline), findsNothing);
  });

  testWidgets('Detail memeriksa ulang suka setelah respons POST terputus',
      (tester) async {
    var submissions = 0;
    var detailLoads = 0;
    final request = _FeedRequest(
      (url) async {
        final post = {
          ..._foodHack('Simpan roti'),
          'upvote_count': submissions == 0 ? 3 : 4,
          'has_upvoted': submissions > 0,
        };
        if (url.path.endsWith('/food-hacks/1/')) {
          detailLoads++;
          return {
            ...post,
            'author_id': 1,
            'comment_count': 0,
            'can_upvote': true,
            'can_edit': false,
          };
        }
        return _page([post]);
      },
      publish: (_, fields) async {
        submissions++;
        throw TimeoutException('Respons terputus');
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'customer'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '3 suka'));
    await tester.pumpAndSettle();

    expect(submissions, 1);
    expect(detailLoads, 2);
    expect(find.widgetWithText(FilledButton, '4 suka'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('4 suka'), findsOneWidget);
  });

  testWidgets('Guest bisa membaca komentar dan balasan dari web setelah retry',
      (tester) async {
    var loads = 0;
    final request = _FeedRequest(
      (url) async => url.path == '/api/community/food-hacks/1/'
          ? {
              ..._foodHack('Simpan roti'),
              'author_id': 1,
              'comment_count': 2,
              'can_edit': false,
            }
          : _page([_foodHack('Simpan roti')]),
      comments: (url) async {
        if (++loads == 1) throw Exception('Offline');
        return {
          'results': [
            _comment(1, 'Tipsnya berguna.',
                author: 'Raka', authorIsMerchant: true, likeCount: 4),
            _comment(2, 'Terima kasih!',
                parentId: 1, parentAuthor: 'Raka', isPostAuthor: true),
          ],
          'can_comment': false,
        };
      },
    );
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();
    expect(loads, 1);
    expect(find.text('Simpan roti'), findsOneWidget);
    expect(find.text('Komentar'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Komentar gagal dimuat.'), findsOneWidget);
    await tester.tap(find.text('Coba muat komentar lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Tipsnya berguna.'), findsOneWidget);
    expect(find.text('Membalas Raka'), findsOneWidget);
    expect(find.text('Merchant'), findsOneWidget);
    expect(find.text('Penulis Food Hack'), findsOneWidget);
    expect(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Terima kasih!'),
              matching: find.byType(Column),
            )
            .first,
        matching: find.text('Penulis Food Hack'),
      ),
      findsOneWidget,
    );
    expect(find.text('Masuk untuk berkomentar'), findsOneWidget);
    expect(find.byTooltip('Kirim komentar'), findsNothing);
    expect(find.text('Balas'), findsNWidgets(2));
    expect(find.byTooltip('Opsi komentar'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
    expect(find.text('4 suka'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '4 suka'), findsOneWidget);
  });

  testWidgets('Komentar valid mengubah daftar dan hitungan setelah sukses',
      (tester) async {
    final response = Completer<void>();
    final items = <Map<String, dynamic>>[];
    final submitted = <String>[];
    final request = _FeedRequest(
      (url) async {
        final post = {
          ..._foodHack('Simpan roti'),
          'comment_count': items.length
        };
        return url.path == '/api/community/food-hacks/1/'
            ? {...post, 'author_id': 1, 'can_edit': false}
            : _page([post]);
      },
      comments: (url) async => {
        'results': List<Map<String, dynamic>>.of(items),
        'can_comment': true,
      },
      publish: (url, fields) async {
        expect(url.path, '/api/community/food-hacks/1/comments/');
        expect(fields, isNot(contains('parent_id')));
        submitted.add(fields['content'] as String);
        if (submitted.length == 1) {
          return {
            'content': ['Isi perlu diperbaiki.']
          };
        }
        await response.future;
        items.add(_comment(1, submitted.last));
        return {'id': 1, 'comment_count': 1};
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'customer'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada komentar.'), findsOneWidget);

    final input = find.byType(TextField);
    final send = find.byTooltip('Kirim komentar');
    await tester.enterText(input, '   ');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Komentar wajib diisi.'), findsOneWidget);
    await tester.enterText(input, 'x' * 2001);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Komentar maksimal 2.000 karakter.'), findsOneWidget);
    expect(submitted, isEmpty);

    await tester.enterText(input, '  Tipsnya berguna.  ');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Isi perlu diperbaiki.'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller?.text,
        '  Tipsnya berguna.  ');
    expect(find.text('0 komentar'), findsOneWidget);

    await tester.tap(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mengirim…'), findsOneWidget);
    expect(submitted, ['Tipsnya berguna.', 'Tipsnya berguna.']);
    expect(find.text('0 komentar'), findsOneWidget);

    response.complete();
    await tester.pumpAndSettle();
    expect(find.text('1 komentar'), findsOneWidget);
    expect(find.text('Tipsnya berguna.'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller?.text, isEmpty);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('3 suka'), findsOneWidget);
    expect(find.text('1 komentar'), findsOneWidget);
  });

  testWidgets('Edit komentar memuat isi lama dan mempertahankan draft utama',
      (tester) async {
    var content = 'Komentar awal.';
    var saves = 0;
    final request = _FeedRequest(
      (url) async {
        final post = {..._foodHack('Simpan roti'), 'comment_count': 1};
        return url.path == '/api/community/food-hacks/1/'
            ? {...post, 'author_id': 1, 'can_edit': false}
            : _page([post]);
      },
      comments: (url) async => {
        'results': [_comment(1, content, canEdit: true)],
        'can_comment': true,
      },
      publish: (url, fields) async {
        expect(url.path, '/api/community/food-hacks/1/comments/1/edit/');
        saves++;
        if (saves == 1) {
          return {
            'content': ['Isi perlu diperbaiki.']
          };
        }
        content = fields['content'] as String;
        return {'id': 1, 'comment_count': 1};
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'customer'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();

    final input = find.byType(TextField);
    expect(find.text('Balas'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
    await tester.enterText(input, 'Draft belum dikirim.');
    await _chooseOption(tester, 'Opsi komentar', 'Edit');
    expect(tester.widget<TextField>(input).controller?.text, 'Komentar awal.');
    await tester.tap(find.text('Batal edit'));
    await tester.pumpAndSettle();
    expect(saves, 0);
    expect(tester.widget<TextField>(input).controller?.text,
        'Draft belum dikirim.');

    await _chooseOption(tester, 'Opsi komentar', 'Edit');
    await tester.enterText(input, 'Komentar baru.');
    await tester.tap(find.byTooltip('Simpan komentar'));
    await tester.pumpAndSettle();
    expect(find.text('Isi perlu diperbaiki.'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller?.text, 'Komentar baru.');
    await tester.tap(find.byTooltip('Simpan komentar'));
    await tester.pumpAndSettle();
    expect(find.text('Komentar baru.'), findsOneWidget);
    expect(find.text('Komentar awal.'), findsNothing);
    expect(tester.widget<TextField>(input).controller?.text,
        'Draft belum dikirim.');
    expect(find.text('1 komentar'), findsOneWidget);
  });

  testWidgets('Hapus komentar memerlukan konfirmasi dan mempertahankan balasan',
      (tester) async {
    var deleted = false;
    var deletes = 0;
    final request = _FeedRequest(
      (url) async {
        final post = {
          ..._foodHack('Simpan roti'),
          'comment_count': deleted ? 1 : 2
        };
        return url.path == '/api/community/food-hacks/1/'
            ? {...post, 'author_id': 1, 'can_edit': false}
            : _page([post]);
      },
      comments: (url) async => {
        'results': [
          if (!deleted) _comment(1, 'Komentar induk.', canEdit: true),
          _comment(
            2,
            'Balasan yang tetap ada.',
            parentId: deleted ? null : 1,
            parentAuthor: deleted ? null : 'Nadia',
          ),
        ],
        'can_comment': true,
      },
      publish: (url, fields) async {
        expect(url.path, '/api/community/food-hacks/1/comments/1/delete/');
        expect(fields, isEmpty);
        if (++deletes == 1) return {'detail': 'Gagal menghapus komentar.'};
        deleted = true;
        return {'id': 1, 'comment_count': 1};
      },
    )
      ..loggedIn = true
      ..jsonData = {'role': 'merchant'};
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Opsi komentar'), findsOneWidget);
    expect(find.text('Hapus'), findsNothing);
    final confirm = find.widgetWithText(FilledButton, 'Hapus');

    await _chooseOption(tester, 'Opsi komentar', 'Hapus');
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(deletes, 0);
    expect(find.text('2 komentar'), findsOneWidget);

    await _chooseOption(tester, 'Opsi komentar', 'Hapus');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Gagal menghapus komentar.'), findsOneWidget);
    expect(find.text('Komentar induk.'), findsOneWidget);

    await _chooseOption(tester, 'Opsi komentar', 'Hapus');
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(deletes, 2);
    expect(find.text('Komentar induk.'), findsNothing);
    expect(find.text('Balasan yang tetap ada.'), findsOneWidget);
    expect(find.text('Membalas Nadia'), findsNothing);
    expect(find.text('1 komentar'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('3 suka'), findsOneWidget);
    expect(find.text('1 komentar'), findsOneWidget);
  });

  testWidgets('Balas komentar, pindah target yang hilang dan pertahankan draft',
      (tester) async {
    final items = [
      _comment(1, 'Komentar pertama.'),
      _comment(2, 'Komentar kedua.'),
    ];
    final targets = <int>[];
    final request = _FeedRequest(
      (url) async {
        final post = {
          ..._foodHack('Simpan roti'),
          'comment_count': items.length,
        };
        return url.path == '/api/community/food-hacks/1/'
            ? {...post, 'author_id': 1, 'can_edit': false}
            : _page([post]);
      },
      comments: (_) async => {'results': items, 'can_comment': true},
      publish: (url, fields) async {
        expect(url.path, '/api/community/food-hacks/1/comments/');
        expect(fields['content'], 'Balasan saya.');
        targets.add(fields['parent_id'] as int);
        if (targets.length == 1) {
          items.removeWhere((item) => item['id'] == 2);
          return {'code': 'food_hack_comment_not_found'};
        }
        items.add(
            _comment(3, 'Balasan saya.', parentId: 1, parentAuthor: 'Nadia'));
        return {'id': 3, 'comment_count': items.length};
      },
    )..loggedIn = true;
    await _showFeed(tester, request, width: 320);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();

    final input = find.byType(TextField);
    final reply = find.text('Balas');
    final send = find.byTooltip('Kirim balasan');
    await tester.enterText(input, 'Draft utama.');
    tester.testTextInput.hide();
    await tester.ensureVisible(reply.first);
    await tester.tap(reply.first);
    await tester.pumpAndSettle();
    expect(find.text('Membalas kepada Nadia'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller?.text, isEmpty);
    await tester.tap(find.text('Batal balas'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(input).controller?.text, 'Draft utama.');
    expect(targets, isEmpty);

    await tester.ensureVisible(reply.last);
    await tester.tap(reply.last);
    await tester.pumpAndSettle();
    await tester.enterText(input, '  Balasan saya.  ');
    tester.testTextInput.hide();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.textContaining('sudah tidak tersedia'), findsOneWidget);
    expect(find.text('Komentar kedua.'), findsNothing);
    expect(
        tester.widget<TextField>(input).controller?.text, '  Balasan saya.  ');

    await tester.ensureVisible(reply);
    await tester.tap(reply);
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(targets, [2, 1]);
    expect(find.text('Membalas Nadia'), findsOneWidget);
    expect(find.text('Balasan saya.'), findsOneWidget);
    expect(find.text('2 komentar'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller?.text, 'Draft utama.');
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('3 suka'), findsOneWidget);
    expect(find.text('2 komentar'), findsOneWidget);
  });

  testWidgets('Balasan dari web tampil berurutan di bawah komentar induk',
      (tester) async {
    final post = {..._foodHack('Simpan roti'), 'comment_count': 5};
    final request = _FeedRequest(
      (url) async => url.path == '/api/community/food-hacks/1/'
          ? {...post, 'author_id': 1, 'can_edit': false}
          : _page([post]),
      comments: (_) async => {
        'results': [
          _comment(1, 'Induk'),
          _comment(2, 'Komentar lain'),
          _comment(3, 'Balasan pertama', parentId: 1, parentAuthor: 'Nadia'),
          _comment(4, 'Balasan bertingkat', parentId: 3, parentAuthor: 'Nadia'),
          _comment(5, 'Balasan kedua', parentId: 1, parentAuthor: 'Nadia'),
        ],
        'can_comment': false,
      },
    );
    await _showFeed(tester, request, width: 320);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();

    const ordered = [
      'Induk',
      'Balasan pertama',
      'Balasan bertingkat',
      'Balasan kedua',
      'Komentar lain',
    ];
    final positions = [
      for (final label in ordered) tester.getTopLeft(find.text(label)),
    ];
    expect(
        positions.map((offset) => offset.dy),
        orderedEquals(
          positions.map((offset) => offset.dy).toList()..sort(),
        ));
    expect(positions[0].dx, lessThan(positions[1].dx));
    expect(positions[1].dx, lessThan(positions[2].dx));
    expect(positions[1].dx, positions[3].dx);
    expect(positions[0].dx, positions[4].dx);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Refresh komentar tidak menimpa respons suka yang lebih baru',
      (tester) async {
    final refresh = Completer<void>();
    var loads = 0;
    final post = {..._foodHack('Simpan roti'), 'comment_count': 1};
    final request = _FeedRequest(
      (url) async => url.path.endsWith('/food-hacks/1/')
          ? {...post, 'author_id': 1, 'can_edit': false}
          : _page([post]),
      comments: (_) async {
        loads++;
        if (loads == 2) await refresh.future;
        return {
          'can_comment': true,
          'results': [
            _comment(1, 'Tips lama', likeCount: 1),
            if (loads == 2) _comment(2, 'Tips baru'),
          ],
        };
      },
      publish: (url, fields) async {
        if (url.path.endsWith('/1/like/')) {
          return {'comment_id': 1, 'like_count': 2, 'has_liked': true};
        }
        return {'id': 2, 'comment_count': 2};
      },
    )..loggedIn = true;
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tips baru');
    await tester.tap(find.byTooltip('Kirim komentar'));
    await tester.pump();
    await tester.pump();
    expect(loads, 2);

    // Request daftar sudah berjalan ketika pengguna menekan suka.
    await tester.tap(find.widgetWithText(FilledButton, '1 suka'));
    await tester.pump();
    await tester.pump();
    expect(find.text('2 suka'), findsOneWidget);
    refresh.complete();
    await tester.pumpAndSettle();
    expect(find.text('Tips baru'), findsOneWidget);
    expect(find.text('2 suka'), findsOneWidget);
    expect(find.text('1 suka'), findsNothing);
  });

  testWidgets('Suka komentar memakai hasil server dan terkunci per komentar',
      (tester) async {
    final firstLike = Completer<void>();
    final requests = <String>[];
    var rootCount = 1;
    var rootLiked = false;
    var replyLiked = false;
    final post = {..._foodHack('Simpan roti'), 'comment_count': 2};
    final request = _FeedRequest(
      (url) async => url.path == '/api/community/food-hacks/1/'
          ? {...post, 'author_id': 1, 'can_edit': false, 'can_upvote': true}
          : _page([post]),
      comments: (_) async => {
        'results': [
          _comment(1, 'Induk', likeCount: rootCount, hasLiked: rootLiked),
          _comment(2, 'Balasan',
              parentId: 1,
              parentAuthor: 'Nadia',
              likeCount: replyLiked ? 6 : 5,
              hasLiked: replyLiked),
        ],
        'can_comment': true,
      },
      publish: (url, fields) async {
        expect(fields, isEmpty);
        requests.add(url.path);
        if (url.path.endsWith('/2/like/')) {
          replyLiked = true;
          return {'comment_id': 2, 'like_count': 6, 'has_liked': true};
        }
        expect(url.path, '/api/community/food-hacks/1/comments/1/like/');
        if (requests.length == 1) {
          await firstLike.future;
          rootCount = 7;
          rootLiked = true;
        } else if (requests.length == 3) {
          return {'detail': 'Gagal memperbarui suka komentar.'};
        } else {
          rootCount = 6;
          rootLiked = false;
        }
        return {
          'comment_id': 1,
          'like_count': rootCount,
          'has_liked': rootLiked
        };
      },
    )..loggedIn = true;
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();

    final root = find.widgetWithText(FilledButton, '1 suka');
    final reply = find.widgetWithText(FilledButton, '5 suka');
    await tester.ensureVisible(root);
    await tester.tap(root);
    await tester.tap(root);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(root).onPressed, isNull);
    expect(requests, hasLength(1));
    await tester.ensureVisible(reply);
    await tester.tap(reply);
    await tester.pumpAndSettle();
    expect(requests.last, '/api/community/food-hacks/1/comments/2/like/');
    expect(find.text('6 suka'), findsOneWidget);
    expect(find.text('1 suka'), findsOneWidget);

    firstLike.complete();
    await tester.pumpAndSettle();
    final likedRoot = find.widgetWithText(FilledButton, '7 suka');
    await tester.ensureVisible(likedRoot);
    await tester.tap(likedRoot);
    await tester.pumpAndSettle();
    expect(find.text('Gagal memperbarui suka komentar.'), findsOneWidget);
    expect(likedRoot, findsOneWidget);
    await tester.tap(likedRoot);
    await tester.pumpAndSettle();
    expect(likedRoot, findsNothing);
    expect(find.text('6 suka'), findsNWidgets(2));
    expect(find.text('3 suka'), findsOneWidget);
    expect(find.text('2 komentar'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.text('3 suka'), findsOneWidget);
    expect(find.text('2 komentar'), findsOneWidget);
    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();
    expect(find.text('6 suka'), findsNWidgets(2));
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets(
      'Detail dan komentar bergulir bersama, kolom tulis tetap di atas keyboard',
      (tester) async {
    final post = {..._foodHack('Simpan roti'), 'comment_count': 12};
    final request = _FeedRequest(
      (url) async => url.path.endsWith('/food-hacks/1/')
          ? {...post, 'author_id': 1, 'can_edit': false}
          : _page([post]),
      comments: (_) async => {
        'results': [for (var i = 1; i <= 12; i++) _comment(i, 'Tips $i')],
        'can_comment': true,
      },
    )..loggedIn = true;
    await _showFeed(tester, request, width: 320);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan roti'));
    await tester.pumpAndSettle();

    tester.view.physicalSize = const Size(320, 670);
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final composer = find.byType(TextField);
    final inputPosition = tester.getBottomLeft(composer);
    final list = find.ancestor(
      of: find.text('Tips 1'),
      matching: find.byType(SingleChildScrollView),
    );
    expect(find.text('Simpan roti').hitTestable(), findsOneWidget);
    await tester.drag(list, const Offset(0, -450));
    await tester.pumpAndSettle();

    expect(find.text('Simpan roti').hitTestable(), findsNothing);
    expect(
        find.textContaining(RegExp(r'^Tips \d+$')).hitTestable(), findsWidgets);
    expect(tester.getBottomLeft(composer), inputPosition);
    expect(inputPosition.dy, lessThan(tester.view.physicalSize.height - 220));
    expect(composer.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pindah tab mereset filter dan urutan khusus', (tester) async {
    final request = _FeedRequest((_) async => _page([]))..loggedIn = true;
    await _showFeed(tester, request);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'roti');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Milikku'));
    await tester.pumpAndSettle();
    expect(request.urls.last.queryParameters['mine'], '1');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Food Hack'));
    await tester.pumpAndSettle();
    expect(request.urls.last.queryParameters['mine'], isNull);
    await tester.tap(find.byType(DropdownButton<CommunityFeedSort>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suka terbanyak').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Disukai'));
    await tester.pumpAndSettle();
    expect(request.urls.last.queryParameters['sort'], 'likes');
    expect(request.urls.last.queryParameters['liked'], '1');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Ulasan'));
    await tester.pumpAndSettle();
    expect(request.urls.last.queryParameters['liked'], isNull);
    expect(request.urls.last.queryParameters['sort'], 'newest');
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5 bintang').last);
    await tester.pumpAndSettle();
    expect(request.urls.last.queryParameters['rating'], '5');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pumpAndSettle();
    expect(request.urls.last.queryParameters['rating'], isNull);
    expect(request.urls.last.queryParameters['q'], 'roti');
    expect(request.urls.last.queryParameters['page'], '1');
  });
}
