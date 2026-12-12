import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofis_saati/main.dart';
import 'package:ofis_saati/services/auth_provider.dart';
import 'package:ofis_saati/services/database_service.dart';

import 'test_helpers.dart';

void main() {
  late DatabaseService db;

  setUp(() => db = createTestDatabase());
  tearDown(() => db.close());

  Future<void> wait(WidgetTester t) async {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester t) async {
    await t.pumpWidget(OfisSaatiApp(
      authProvider: AuthProvider(authService: createTestAuth(db)),
    ));
    await wait(t);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await wait(t);
  }

  Future<void> dismissSnackBar(WidgetTester t) async {
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
  }

  Future<void> login(WidgetTester t, String mail, String pass) async {
    await t.enterText(find.byKey(const Key('login_email')), mail);
    await t.enterText(find.byKey(const Key('login_password')), pass);
    await tap(t, find.byKey(const Key('login_button')));
  }

  Future<void> logout(WidgetTester t) async {
    await tap(t, find.byKey(const Key('profile_button')));
    await tap(t, find.byKey(const Key('logout_button')));
    await tap(t, find.byKey(const Key('confirm_logout')));
  }

  testWidgets('öğrenci kaydı → panel → profil → çıkış → giriş', (t) async {
    await pumpApp(t);
    await tap(t, find.text('Kayıt Ol'));

    // Kayıt ekranında rol seçimi yok.
    expect(find.text('Öğretim Üyesi'), findsNothing);
    expect(find.textContaining('yönetici tarafından'), findsOneWidget);

    await t.enterText(find.byKey(const Key('register_name')), 'Ali Öğrenci');
    await t.enterText(find.byKey(const Key('register_email')), 'ali@uni.edu.tr');
    await t.enterText(find.byKey(const Key('register_password')), 'sifre123');
    await t.enterText(find.byKey(const Key('register_confirm')), 'sifre123');
    await tap(t, find.byKey(const Key('register_button')));

    expect(find.text('Boş Saatler'), findsOneWidget);
    expect(find.text('Merhaba, Ali Öğrenci'), findsOneWidget);
    await dismissSnackBar(t);

    await tap(t, find.byKey(const Key('profile_button')));
    expect(find.text('ali@uni.edu.tr'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await logout(t);

    await login(t, 'ali@uni.edu.tr', 'yanlis1');
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
    await login(t, 'ali@uni.edu.tr', 'sifre123');
    expect(find.text('Boş Saatler'), findsOneWidget);
  });

  testWidgets('yönetici öğretim üyesi ekler, öğretim üyesi giriş yapar',
      (t) async {
    await pumpApp(t);
    await login(t, DatabaseService.adminEmail,
        DatabaseService.adminDefaultPassword);
    expect(find.text('Merhaba, ${DatabaseService.adminName}'), findsOneWidget);
    expect(find.textContaining('Henüz öğretim üyesi eklenmedi'), findsOneWidget);

    await tap(t, find.text('Yeni Ekle'));
    await t.enterText(find.byKey(const Key('academic_name')), 'Ayşe Hoca');
    await t.enterText(find.byKey(const Key('academic_email')), 'ayse@uni.edu.tr');
    await t.enterText(find.byKey(const Key('academic_password')), 'hoca1234');
    await tap(t, find.byKey(const Key('add_academic_button')));
    expect(find.text('Ayşe Hoca öğretim üyesi olarak eklendi.'), findsOneWidget);
    await dismissSnackBar(t);

    // Aynı e-posta ikinci kez eklenemez.
    await t.enterText(find.byKey(const Key('academic_name')), 'Ayşe Hoca');
    await t.enterText(find.byKey(const Key('academic_email')), 'ayse@uni.edu.tr');
    await t.enterText(find.byKey(const Key('academic_password')), 'hoca1234');
    await tap(t, find.byKey(const Key('add_academic_button')));
    expect(find.text('Bu e-posta adresiyle zaten bir hesap var.'), findsOneWidget);
    await dismissSnackBar(t);

    await tap(t, find.text('Öğretim Üyeleri'));
    expect(find.text('Ayşe Hoca'), findsOneWidget);
    await logout(t);

    await login(t, 'ayse@uni.edu.tr', 'hoca1234');
    expect(find.text('Talepler'), findsOneWidget);
    expect(find.text('Merhaba, Ayşe Hoca'), findsOneWidget);
  });

  testWidgets('kayıt formu doğrulaması', (t) async {
    await pumpApp(t);
    await tap(t, find.text('Kayıt Ol'));
    await tap(t, find.byKey(const Key('register_button')));
    expect(find.text('Ad soyad boş bırakılamaz'), findsOneWidget);
    expect(find.text('E-posta boş bırakılamaz'), findsOneWidget);
  });
}
