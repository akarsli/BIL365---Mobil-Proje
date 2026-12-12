# OfisSaati

Öğrencilerin öğretim üyelerinin ofis saatlerinden randevu almasını sağlayan
Flutter + SQLite mobil uygulaması.

## Roller

| Rol | Hesap nasıl açılır | Yapabildikleri |
|---|---|---|
| Öğrenci | Uygulamadaki **Kayıt Ol** ekranından | Boş dilimleri görür, randevu alır/iptal eder |
| Öğretim Üyesi | **Yalnızca yönetici** açabilir | Zaman dilimi ekler/siler, randevuları onaylar/reddeder |
| Yönetici | Veritabanı oluşturulurken otomatik açılır (tek hesap) | Öğretim üyelerini listeler ve yeni öğretim üyesi ekler |

Varsayılan yönetici hesabı:

- E-posta: `admin@ofissaati.com`
- Şifre: `Admin123`

> Bu bilgiler repoda açıkça yazılı. Uygulama gerçek kullanıma açılacaksa
> varsayılan şifre değiştirilmelidir (`DatabaseService.adminDefaultPassword`).

## Çalıştırma

```bash
flutter pub get
flutter run
flutter test
```

### Simülatör / cihaz testi

`integration_test/auth_flow_test.dart`, uygulamayı gerçek bir simülatörde ya da
cihazda gerçek SQLite ve oturum kaydıyla çalıştırır; kayıt, giriş, çıkış,
oturumun korunması, yanlış şifre, aynı e-postayla ikinci kayıt ve rol bazlı
yönlendirmeyi uçtan uca dener.

```bash
flutter devices                                   # cihaz kimliğini bul
flutter test integration_test -d <cihaz-kimliği>
```

> Test her çalıştığında cihazdaki veritabanına benzersiz e-postalı iki deneme
> hesabı ekler (`ogrenci…@uni.edu.tr`, `hoca…@uni.edu.tr`, şifre `deneme123`).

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
│   ├── admin/                Yönetici paneli (öğretim üyesi ekleme)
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
| `AuthService.register` | Herkes (yalnızca öğrenci hesabı açar) |
| `AuthService.createAcademic` | Yönetici |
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
  - Servis katmanı (`Authorization`): öğretim üyesi hesabını yalnızca
    yönetici açabilir, öğrenci dilim oluşturamaz, akademisyen randevu
    alamaz, kullanıcı başkasının kaydını değiştiremez.
  - Veritabanı tetikleyicileri: servis atlanırsa bile öğrenci adına dilim
    veya akademisyen adına randevu eklenemez, ikinci bir yönetici
    oluşturulamaz, rol sonradan değiştirilemez.
- Veritabanı sürümlüdür (`DatabaseService.dbVersion`). Sürüm 1'den 2'ye
  geçişte mevcut kullanıcılar, zaman dilimleri ve randevular korunur.
- Tekil kısmi indeks, aynı dilime ikinci bir aktif randevu alınmasını engeller.
- Tüm sorgular parametreli (SQL injection'a karşı).
