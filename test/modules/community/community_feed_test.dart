import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/auth/screens/login_page.dart';
import 'package:lastbite_mobile/core/api_config.dart';
import 'package:lastbite_mobile/modules/community/screens/community_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

final _hacksUrl = ApiConfig.url('/api/community/food-hacks/');
final _reviewsUrl = ApiConfig.url('/api/community/reviews/');

Map<String, dynamic> _foodHack(String title) => {
      'id': 1,
      'title': title,
      'content': 'Panggang sampai renyah.',
      'author': 'Nadia',
      'upvote_count': 3,
      'created_at': '2026-12-02T04:30:00Z',
    };

const _review = {
  'id': 2,
  'title': 'Paket makan siang',
  'content': 'Porsinya pas.',
  'author': 'Bima',
  'merchant_name': 'Dapur Kita',
  'rating': 5,
  'created_at': '2026-12-02T05:30:00Z',
};

class _FeedRequest extends CookieRequest {
  _FeedRequest(this.respond);

  final Future<dynamic> Function(String url) respond;
  final urls = <String>[];

  @override
  Future<dynamic> get(String url) {
    urls.add(url);
    return respond(url);
  }
}

Widget _app(_FeedRequest request) => Provider<CookieRequest>.value(
      value: request,
      child: const MaterialApp(home: CommunityPage()),
    );

void main() {
  testWidgets(
      'Guest memuat kedua jenis posting dan dapat menarik untuk refresh',
      (tester) async {
    final initialHacks = Completer<List<Map<String, dynamic>>>();
    var hacks = initialHacks.future;
    final request = _FeedRequest((url) async {
      if (url == _hacksUrl) return hacks;
      return [_review];
    });

    await tester.pumpWidget(_app(request));
    expect(find.bySemanticsLabel('Memuat Community'), findsOneWidget);
    expect(request.urls, [_hacksUrl, _reviewsUrl]);

    initialHacks.complete([_foodHack('Olah roti sisa')]);
    await tester.pumpAndSettle();
    expect(find.text('Olah roti sisa'), findsOneWidget);
    expect(find.text('3 apresiasi'), findsOneWidget);
    expect(find.text('Paket makan siang'), findsOneWidget);
    expect(find.text('Bima · Dapur Kita'), findsOneWidget);
    expect(find.bySemanticsLabel('5 dari 5 bintang'), findsOneWidget);
    expect(request.urls, [_hacksUrl, _reviewsUrl]);

    hacks = Future.value([_foodHack('Olah roti dan pisang')]);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Olah roti dan pisang'), findsOneWidget);
    expect(find.text('Olah roti sisa'), findsNothing);
    expect(request.urls, [_hacksUrl, _reviewsUrl, _hacksUrl, _reviewsUrl]);
  });

  testWidgets('Tampilkan kondisi kosong untuk tiap jenis posting',
      (tester) async {
    await tester.pumpWidget(_app(_FeedRequest((_) async => [])));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada Food Hack.'), findsOneWidget);
    expect(find.text('Belum ada ulasan terverifikasi.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('Coba lagi memulihkan feed setelah jaringan gagal',
      (tester) async {
    var offline = true;
    final request = _FeedRequest((url) async {
      if (offline) throw Exception('Server offline');
      return url == _hacksUrl ? [_foodHack('Olah roti sisa')] : [_review];
    });
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();
    expect(find.text('Feed Community gagal dimuat.'), findsOneWidget);

    offline = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Olah roti sisa'), findsOneWidget);
    expect(find.text('Paket makan siang'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    expect(request.urls, [_hacksUrl, _reviewsUrl, _hacksUrl, _reviewsUrl]);
  });

  testWidgets('Respons error JSON tidak ditampilkan sebagai daftar kosong',
      (tester) async {
    final request = _FeedRequest((url) async {
      return url == _hacksUrl ? {'detail': 'Service unavailable'} : [];
    });
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.text('Feed Community gagal dimuat.'), findsOneWidget);
    expect(find.text('Belum ada Food Hack.'), findsNothing);
  });

  testWidgets('Ajakan untuk Guest membuka halaman masuk Flutter',
      (tester) async {
    await tester.pumpWidget(_app(_FeedRequest((_) async => [])));
    await tester.pumpAndSettle();

    final signIn = find.text('Masuk untuk ikut berbagi');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
  });
}
