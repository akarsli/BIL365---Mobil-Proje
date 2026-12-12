# OfisSaati

Öğrencilerin öğretim üyelerinin ofis saatlerinden randevu almasını sağlayan
Flutter + SQLite mobil uygulaması.

## Çalıştırma

```bash
flutter pub get
flutter run
flutter test
```

> Not: Proje klasörünün yolunda Türkçe karakter (Ü, ö…) varsa `flutter analyze`
> çökebiliyor (Dart analiz sunucusunun bir hatası). Uygulamayı çalıştırmayı
> etkilemez; analiz için projeyi ASCII bir yola kopyalayabilirsiniz.

## Klasör yapısı

```
lib/
├── main.dart                 Uygulama girişi, Provider kurulumu
├── models/                   User, TimeSlot, Appointment
├── services/
│   ├── database_service.dart SQLite: tablolar, kısıtlar, tetikleyiciler
│   ├── auth_service.dart     Kayıt, giriş, çıkış, oturum geri yükleme
│   ├── auth_provider.dart    Oturum durumu (ChangeNotifier)
│   ├── authorization.dart    Rol bazlı yetki kontrolleri
│   ├── time_slot_service.dart     Zaman dilimi işlemleri
│   ├── appointment_service.dart   Randevu işlemleri
│   ├── password_hasher.dart  Tuzlu SHA-256 şifre özetleme
│   ├── session_store.dart    Oturumu cihazda saklama
│   └── exceptions.dart       Servis hataları
├── screens/
│   ├── auth_gate.dart        Role göre otomatik yönlendirme
│   ├── auth/                 Giriş ve Kayıt ekranları
│   ├── student/              Öğrenci paneli
│   ├── academic/             Akademisyen paneli
│   └── common/               Profil, açılış ekranı
├── widgets/                  Ortak bileşenler (buton, input, yükleme…)
├── theme/                    Renkler, yazı tipleri, tema
└── utils/                    Doğrulayıcılar, tarih biçimi, snackbar
```

## Ekip için kullanım

Oturumdaki kullanıcı:

```dart
final user = context.watch<AuthProvider>().currentUser;
```

Servisler Provider ile verilir ve her metot `currentUser` alır. Rol uygun
değilse `AuthorizationException` fırlatır:

```dart
final slots = context.read<TimeSlotService>();
await slots.createSlot(currentUser: user, start: s, end: e, location: 'B-204');

final appts = context.read<AppointmentService>();
try {
  await appts.book(currentUser: user, slotId: id, topic: 'Proje danışma');
} on AppException catch (e) {
  showAppSnackBar(context, e.message, isError: true);
}
```

| Servis metodu | Rol |
|---|---|
| `TimeSlotService.createSlot / deleteSlot / getMySlots` | Öğretim Üyesi |
| `TimeSlotService.getAvailableSlots` | Giriş yapmış herkes |
| `AppointmentService.book / cancel / getMyAppointments` | Öğrenci |
| `AppointmentService.approve / reject / getPendingForAcademic / getAcademicAppointmentsForDay` | Öğretim Üyesi |

Panellerdeki geçici sekmeler (`PlaceholderTab`)
`screens/student/student_home_screen.dart` ve
`screens/academic/academic_home_screen.dart` içinde gerçek ekranlarla
değiştirilmelidir.

## Güvenlik

- Şifreler tuzlu ve çok turlu SHA-256 ile özetlenir, düz metin saklanmaz.
- Rol kontrolü iki katmanda yapılır:
  - Servis katmanı (`Authorization`): öğrenci dilim oluşturamaz,
    akademisyen randevu alamaz, kullanıcı başkasının kaydını değiştiremez.
  - Veritabanı tetikleyicileri: servis atlanırsa bile öğrenci adına dilim
    veya akademisyen adına randevu eklenemez; rol sonradan değiştirilemez.
- Tekil kısmi indeks, aynı dilime ikinci bir aktif randevu alınmasını engeller.
- Tüm sorgular parametreli (SQL injection'a karşı).
