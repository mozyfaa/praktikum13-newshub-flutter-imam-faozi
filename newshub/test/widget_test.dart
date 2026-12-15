import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:newshub/api.dart';
import 'package:newshub/auth.dart';
import 'package:newshub/main.dart';

void main() {
  tearDown(() {
    api.token = null;
    api.user = null;
  });

  group('Api client', () {
    test('login, authenticated request, and logout manage token and role', () async {
      String? seenToken;
      String? seenAction;
      final testApi = Api(
        clientFactory: () => MockClient((req) async {
          seenAction = req.url.queryParameters['action'];
          seenToken = req.headers['X-Auth-Token'];
          if (seenAction == 'login') {
            return http.Response(
              jsonEncode({
                'token': 'a' * 64,
                'user': {
                  'id': 2,
                  'name': 'Pembaca Demo',
                  'email': 'member@example.com',
                  'role': 'member',
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          if (seenAction == 'logout') {
            return http.Response(
              jsonEncode({'message': 'Logout berhasil'}),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({'data': []}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      expect(testApi.member, isFalse);
      expect(testApi.admin, isFalse);

      await testApi.login('member@example.com', 'NewsDemo2026!');
      expect(testApi.token, 'a' * 64);
      expect(testApi.member, isTrue);
      expect(testApi.admin, isFalse);

      await testApi.list('bookmarks');
      expect(seenToken, 'a' * 64);
      expect(seenAction, 'bookmarks');

      await testApi.logout();
      expect(testApi.token, isNull);
      expect(testApi.user, isNull);
      expect(testApi.member, isFalse);
    });

    test('non-2xx API error throws descriptive HTTP exception', () async {
      final testApi = Api(
        clientFactory: () => MockClient((_) async {
          return http.Response(
            jsonEncode({'message': 'Kategori masih dipakai berita'}),
            409,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      await expectLater(
        testApi.request('DELETE', 'categories', id: 1),
        throwsA(
          predicate<Exception>(
            (e) => e.toString().contains('HTTP 409: Kategori masih dipakai berita'),
          ),
        ),
      );
    });
  });

  group('Multi-role navigation and forms', () {
    testWidgets('Guest sees Beranda, Eksplorasi, and Masuk destinations', (tester) async {
      await tester.pumpWidget(const NewsHub());

      expect(find.text('NewsHub.'), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Eksplorasi'), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Tersimpan'), findsNothing);
      expect(find.text('Dashboard'), findsNothing);
      expect(find.byTooltip('Kelola member'), findsNothing);

      await tester.tap(find.text('Masuk'));
      await tester.pump();
      expect(find.text('Login / Register'), findsOneWidget);
    });

    testWidgets('Member sees Tersimpan and Profil without Admin menus', (tester) async {
      api.user = {
        'id': 2,
        'name': 'Pembaca Demo',
        'email': 'member@example.com',
        'role': 'member',
      };
      api.token = 'b' * 64;

      await tester.pumpWidget(const NewsHub());

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Eksplorasi'), findsOneWidget);
      expect(find.text('Tersimpan'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Dashboard'), findsNothing);
      expect(find.byTooltip('Kelola member'), findsNothing);
    });

    testWidgets('Admin sees Dashboard, Berita, Kategori, Komentar, Profil, and member icon', (tester) async {
      api.user = {
        'id': 1,
        'name': 'Redaksi NewsHub',
        'email': 'admin@example.com',
        'role': 'admin',
      };
      api.token = 'c' * 64;

      await tester.pumpWidget(const NewsHub());

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Berita'), findsOneWidget);
      expect(find.text('Kategori'), findsOneWidget);
      expect(find.text('Komentar'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Beranda'), findsNothing);
      expect(find.byTooltip('Kelola member'), findsOneWidget);
    });

    testWidgets('AuthPage validates login and toggles to register mode', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: AuthPage()),
      );

      expect(find.text('Selamat datang'), findsOneWidget);

      final loginBtn = find.widgetWithText(FilledButton, 'Masuk');
      await tester.ensureVisible(loginBtn);
      await tester.tap(loginBtn);
      await tester.pump();

      expect(find.text('Masukkan email valid'), findsOneWidget);
      expect(find.text('Minimal 8 karakter'), findsOneWidget);

      final toggleBtn = find.text('Belum punya akun? Daftar');
      await tester.ensureVisible(toggleBtn);
      await tester.tap(toggleBtn);
      await tester.pump();

      expect(find.text('Buat akun baru'), findsOneWidget);
      expect(find.text('Nama lengkap'), findsOneWidget);

      final registerBtn = find.widgetWithText(FilledButton, 'Daftar sekarang');
      await tester.ensureVisible(registerBtn);
      await tester.tap(registerBtn);
      await tester.pump();

      expect(find.text('Masukkan nama lengkap'), findsOneWidget);
    });
  });
}
