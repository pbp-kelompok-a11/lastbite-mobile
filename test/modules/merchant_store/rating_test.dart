import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_mobile/modules/merchant_store/screens/store_detail_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

const _detailPath = '/api/merchant-stores/1/';
const _ratePath = '/api/merchant-stores/1/rate/';

/// CookieRequest palsu. [role] null berarti tamu (belum login).
class _FakeRequest extends CookieRequest {
  _FakeRequest({
    required this.getResponses,
    this.postResponses = const {},
    String? role,
  }) {
    if (role != null) {
      loggedIn = true;
      jsonData = {'username': 'tester', 'role': role};
    }
  }

  final Map<String, dynamic> getResponses;
  final Map<String, dynamic> postResponses;
  final List<Map<String, dynamic>> bodies = [];

  @override
  Future<dynamic> get(String url) async => getResponses[Uri.parse(url).path];

  @override
  Future<dynamic> postJson(String url, dynamic data) async {
    bodies.add(Map<String, dynamic>.from(jsonDecode(data as String) as Map));
    return postResponses[Uri.parse(url).path];
  }
}

Map<String, dynamic> _storeJson({bool canRate = true, int userRating = 0}) {
  return {
    'id': 1,
    'name': 'Roti Senja',
    'address': 'Jl. Margonda Raya No. 18, Beji, Depok',
    'opening_time': '10:00',
    'closing_time': '20:00',
    'is_open': true,
    'rating': 4.5,
    'rating_count': 2,
    'can_rate': canRate,
    'user_rating': userRating,
    'bags': [],
  };
}

Widget _app(CookieRequest request) {
  return Provider<CookieRequest>.value(
    value: request,
    child: const MaterialApp(home: StoreDetailPage(storeId: 1)),
  );
}

/// Layar tinggi supaya kartu rating langsung terlihat.
void _useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(2400, 4200);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('customer memberi rating 4 bintang', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      role: 'customer',
      getResponses: {_detailPath: _storeJson()},
      postResponses: {
        _ratePath: {
          'user_rating': 4,
          'rating': 4.3,
          'rating_count': 3,
          'message': 'Rating berhasil disimpan.',
        },
      },
    );
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.text('4,5★ · 2 rating'), findsOneWidget);
    expect(
      find.text('Ketuk bintang sesuai pengalamanmu di toko ini.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Beri 4 bintang'));
    await tester.pumpAndSettle();

    expect(request.bodies.single, {'rating': 4});
    expect(find.text('Rating berhasil disimpan.'), findsOneWidget);
    expect(find.text('4,3★ · 3 rating'), findsOneWidget);
    expect(
      find.text('Rating kamu: 4 bintang. Ketuk bintang lain untuk mengubah.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));
  });

  testWidgets('rating lama customer langsung tampil', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      role: 'customer',
      getResponses: {_detailPath: _storeJson(userRating: 5)},
    );
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(
      find.text('Rating kamu: 5 bintang. Ketuk bintang lain untuk mengubah.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(5));
  });

  testWidgets('pesan error rating dari server tampil', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      role: 'customer',
      getResponses: {_detailPath: _storeJson()},
      postResponses: {
        _ratePath: {
          'rating': ['Rating harus antara 1 sampai 5 bintang.'],
        },
      },
    );
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Beri 2 bintang'));
    await tester.pumpAndSettle();

    expect(
      find.text('Rating harus antara 1 sampai 5 bintang.'),
      findsOneWidget,
    );
    // Rating di layar tidak berubah.
    expect(find.text('4,5★ · 2 rating'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
  });

  testWidgets('merchant tidak bisa memberi rating', (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      role: 'merchant',
      getResponses: {_detailPath: _storeJson(canRate: false)},
    );
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.text('Beri rating'), findsNothing);
    expect(find.byTooltip('Beri 1 bintang'), findsNothing);
  });

  testWidgets('tamu diarahkan untuk login sebelum memberi rating',
      (tester) async {
    _useTallScreen(tester);
    final request = _FakeRequest(
      getResponses: {_detailPath: _storeJson(canRate: false)},
    );
    await tester.pumpWidget(_app(request));
    await tester.pumpAndSettle();

    expect(find.text('Beri rating'), findsOneWidget);
    expect(
      find.text('Masuk sebagai customer untuk memberi rating'),
      findsOneWidget,
    );
    expect(find.byTooltip('Beri 1 bintang'), findsNothing);
  });
}