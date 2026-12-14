import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofis_saati/main.dart';
import 'package:ofis_saati/services/appointment_service.dart';
import 'package:ofis_saati/services/auth_provider.dart';
import 'package:ofis_saati/services/auth_service.dart';
import 'package:ofis_saati/services/database_service.dart';
import 'package:ofis_saati/services/password_hasher.dart';
import 'package:ofis_saati/services/time_slot_service.dart';

import 'test_helpers.dart';

void main() {
  late DatabaseService db;

  setUp(() => db = createTestDatabase());
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(OfisSaatiApp(
      timeSlotService: TimeSlotService(database: db),
      appointmentService: AppointmentService(database: db),
      authProvider: AuthProvider(
        authService: AuthService(
            database: db, hasher: const PasswordHasher(iterations: 10)),
      ),
    ));
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
  }

  Future<void> tapAndWait(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }

  testWidgets('kayıt → akademisyen paneli → profil → çıkış → giriş',
      (tester) async {
    await pumpApp(tester);
    expect(find.text('Giriş Yap'), findsOneWidget);

    // Kayıt ekranı, rol seçimi: Öğretim Üyesi
    await tapAndWait(tester, find.text('Kayıt Ol'));
    await tester.tap(find.text('Öğretim Üyesi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register_name')).last, 'Ayşe Hoca');
    await tester.enterText(find.byKey(const Key('register_email')).last, 'hoca@uni.edu.tr');
    await tester.enterText(find.byKey(const Key('register_password')).last, 'sifre123');
    await tester.enterText(find.byKey(const Key('register_confirm')).last, 'sifre123');
    await tapAndWait(tester, find.byKey(const Key('register_button')));

    // Role göre otomatik yönlendirme
    expect(find.text('Talepler'), findsOneWidget);
    expect(find.text('Merhaba, Ayşe Hoca'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // SnackBar kapansın
    await tester.pumpAndSettle();

    // Profil ve çıkış
    await tapAndWait(tester, find.byKey(const Key('profile_button')));
    expect(find.text('hoca@uni.edu.tr'), findsOneWidget);
    await tapAndWait(tester, find.byKey(const Key('logout_button')));
    await tapAndWait(tester, find.byKey(const Key('confirm_logout')));
    expect(find.byKey(const Key('login_button')), findsOneWidget);

    // Yanlış şifre
    await tester.enterText(find.byKey(const Key('login_email')), 'hoca@uni.edu.tr');
    await tester.enterText(find.byKey(const Key('login_password')), 'yanlis1');
    await tapAndWait(tester, find.byKey(const Key('login_button')));
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);

    // Doğru şifre
    await tester.enterText(find.byKey(const Key('login_password')), 'sifre123');
    await tapAndWait(tester, find.byKey(const Key('login_button')));
    expect(find.text('Talepler'), findsOneWidget);
  });

  testWidgets('kayıt formu doğrulaması', (tester) async {
    await pumpApp(tester);
    await tapAndWait(tester, find.text('Kayıt Ol'));
    await tapAndWait(tester, find.byKey(const Key('register_button')));
    expect(find.text('Ad soyad boş bırakılamaz'), findsOneWidget);
    expect(find.text('E-posta boş bırakılamaz'), findsOneWidget);
  });
}
