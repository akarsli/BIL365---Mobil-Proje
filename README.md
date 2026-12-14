# OfisSaati

Öğrencilerin öğretim üyelerinin ofis saatlerinden randevu almasını sağlayan
Flutter + SQLite mobil uygulaması. BIL365 Mobil Programlama dersi final projesidir.

📄 **Proje raporu:** [docs/OfisSaati_Final_Raporu.pdf](docs/OfisSaati_Final_Raporu.pdf)

## Uygulama ne yapıyor?

Öğrenciler, öğretim üyesinin hangi saatte müsait olduğunu bilmeden kapıda beklemek
zorunda kalmasın diye geliştirildi. Öğretim üyesi ofis saati dilimlerini yayınlar,
öğrenci boş bir dilimi seçip görüşme konusunu yazarak talep gönderir, öğretim üyesi
talebi onaylar ya da reddeder. Uygulamada iki rol var; kullanıcı kayıt olurken rolünü
seçer ve giriş yaptığında kendi paneline yönlendirilir.

**Öğrenci**
- Öğretim üyelerini ad veya bölüme göre arar, her birinin boş dilim sayısını görür.
- Bir öğretim üyesinin gelecekteki boş dilimlerini gün gün listeler.
- Görüşme konusunu yazarak randevu talebi gönderir.
- **Randevularım** ekranında randevularını durumlarına göre (Onay Bekliyor, Onaylandı,
  Reddedildi, İptal Edildi) süzer, başlamamış randevusunu iptal eder.

**Öğretim Üyesi**
- Tarih, başlangıç/bitiş saati ve konumla ofis saati dilimi ekler, randevu almamış
  dilimleri siler.
- Bekleyen talepleri öğrenci adı ve görüşme konusuyla görür, onaylar ya da reddeder.
- **Bugün** sekmesinde seçtiği günün onaylanmış randevularını saat sırasıyla görür.

Aynı dilime aynı anda yalnızca bir aktif randevu alınabilir. Reddedilen ya da iptal
edilen randevunun dilimi yeniden boşa çıkar.

| Giriş | Öğretim üyeleri | Randevu talebi | Randevularım |
|---|---|---|---|
| <img src="docs/ekranlar/01_giris.jpg" width="180"> | <img src="docs/ekranlar/03_ogr_hocalar.jpg" width="180"> | <img src="docs/ekranlar/05_ogr_randevu_formu.jpg" width="180"> | <img src="docs/ekranlar/06_ogr_randevularim.jpg" width="180"> |

| Bugün | Talepler | Zaman dilimleri | Dilim ekleme |
|---|---|---|---|
| <img src="docs/ekranlar/07_hoca_bugun.jpg" width="180"> | <img src="docs/ekranlar/08_hoca_talepler.jpg" width="180"> | <img src="docs/ekranlar/09_hoca_dilimler.jpg" width="180"> | <img src="docs/ekranlar/10_hoca_dilim_ekle.jpg" width="180"> |

## Kullanılan teknolojiler

Flutter / Dart, SQLite (`sqflite`), Provider, `crypto` (şifre özetleme),
`shared_preferences` (oturum), `intl` ve `flutter_localizations` (Türkçe tarih/saat),
Material Design 3, GitHub Actions (her push'ta analiz ve testler).

## Ekip

| Üye | Sorumluluk |
|---|---|
| Abdulkadir Karslı | Proje lideri: mimari, veritabanı, kimlik doğrulama, rol yönlendirme, güvenlik, tema |
| Zeynep Özge Temel | Öğrenci modülü, GitHub Actions test iş akışı |
| Mustafa Emin Çebi | Öğretim üyesi modülü |

## Demo hesaplar

| Rol | E-posta | Şifre |
|---|---|---|
| Öğrenci | `ogrenci@test.com` | `ogr123` |
| Öğretim Üyesi | `hoca@test.com` | `hoca123` |

> Veritabanı her cihazda ayrı tutulur. Bu hesaplar yalnızca hazırlandıkları
> simülatörde vardır; yeni bir kurulumda yoktur. Başka bir cihazda
> **Kayıt Ol** ekranından aynı bilgilerle açabilirsiniz.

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

## Güvenlik

- Şifreler tuzlu ve çok turlu SHA-256 ile özetlenir, düz metin saklanmaz.
- Rol kontrolü iki katmanda yapılır:
  - Servis katmanı (`Authorization`): öğrenci dilim oluşturamaz,
    akademisyen randevu alamaz, kullanıcı başkasının kaydını değiştiremez.
  - Veritabanı tetikleyicileri: servis atlanırsa bile öğrenci adına dilim
    veya akademisyen adına randevu eklenemez; rol sonradan değiştirilemez.
- Tekil kısmi indeks, aynı dilime ikinci bir aktif randevu alınmasını engeller.
- Tüm sorgular parametreli (SQL injection'a karşı).
