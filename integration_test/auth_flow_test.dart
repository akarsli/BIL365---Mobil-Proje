import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ofis_saati/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final stamp = DateTime.now().millisecondsSinceEpoch;
  final studentMail = 'ogrenci$stamp@uni.edu.tr';
  final academicMail = 'hoca$stamp@uni.edu.tr';

  Future<void> settle(WidgetTester t) async {
    await t.pumpAndSettle(const Duration(milliseconds: 100));
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await settle(t);
    // Veritabanı işlemleri bitsin
    await t.pump(const Duration(milliseconds: 500));
    await settle(t);
  }

  Future<void> register(WidgetTester t, String name, String mail,
      {bool academic = false}) async {
    await tap(t, find.text('Kayıt Ol'));
    if (academic) await tap(t, find.text('Öğretim Üyesi'));
    await t.enterText(find.byKey(const Key('register_name')), name);
    await t.enterText(find.byKey(const Key('register_email')), mail);
    await t.enterText(find.byKey(const Key('register_department')), 'Bilgisayar Müh.');
    await t.enterText(find.byKey(const Key('register_password')), 'deneme123');
    await t.enterText(find.byKey(const Key('register_confirm')), 'deneme123');
    await tap(t, find.byKey(const Key('register_button')));
    await t.pump(const Duration(seconds: 5)); // snackbar kapansın
    await settle(t);
  }

  Future<void> logout(WidgetTester t) async {
    await tap(t, find.byKey(const Key('profile_button')));
    await tap(t, find.byKey(const Key('logout_button')));
    await tap(t, find.byKey(const Key('confirm_logout')));
  }

  Future<void> login(WidgetTester t, String mail, String pass) async {
    await t.enterText(find.byKey(const Key('login_email')), mail);
    await t.enterText(find.byKey(const Key('login_password')), pass);
    await tap(t, find.byKey(const Key('login_button')));
  }

  testWidgets('gerçek cihaz ortamında kayıt / giriş / çıkış', (t) async {
    await t.pumpWidget(const OfisSaatiApp());
    await t.pump(const Duration(seconds: 1));
    await settle(t);

    // Önceki oturum kaldıysa çık
    if (find.byKey(const Key('profile_button')).evaluate().isNotEmpty) {
      await logout(t);
    }
    expect(find.byKey(const Key('login_button')), findsOneWidget);

    // 1) Öğrenci kaydı -> Öğrenci paneli
    await register(t, 'Deneme Öğrenci', studentMail);
    expect(find.text('Öğrenci Paneli'), findsOneWidget);
    expect(find.text('Merhaba, Deneme Öğrenci'), findsOneWidget);

    // 2) Profil bilgileri
    await tap(t, find.byKey(const Key('profile_button')));
    expect(find.text(studentMail), findsOneWidget);
    expect(find.text('Bilgisayar Müh.'), findsOneWidget);
    await t.pageBack();
    await settle(t);

    // 3) Uygulama yeniden açılınca oturum korunuyor mu
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const OfisSaatiApp());
    await t.pump(const Duration(seconds: 1));
    await settle(t);
    expect(find.text('Öğrenci Paneli'), findsOneWidget);

    // 4) Çıkış
    await logout(t);
    expect(find.byKey(const Key('login_button')), findsOneWidget);

    // 5) Yanlış şifre
    await login(t, studentMail, 'yanlis999');
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);

    // 6) Doğru şifre (e-posta büyük harfle)
    await t.pump(const Duration(seconds: 5));
    await settle(t);
    await login(t, studentMail.toUpperCase(), 'deneme123');
    expect(find.text('Öğrenci Paneli'), findsOneWidget);
    await logout(t);

    // 7) Aynı e-postayla ikinci kayıt reddedilir
    await register(t, 'Başka Biri', studentMail);
    expect(find.text('Öğrenci Paneli'), findsNothing);
    await t.pageBack();
    await settle(t);

    // 8) Öğretim üyesi kaydı -> Akademisyen paneli, sonra tekrar giriş
    await register(t, 'Deneme Hoca', academicMail, academic: true);
    expect(find.text('Akademisyen Paneli'), findsOneWidget);
    await logout(t);
    await login(t, academicMail, 'deneme123');
    expect(find.text('Akademisyen Paneli'), findsOneWidget);
    await logout(t);
  });
}
