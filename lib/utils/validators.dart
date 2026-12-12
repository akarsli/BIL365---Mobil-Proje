/// Form alanları için ortak doğrulama fonksiyonları.
class Validators {
  Validators._();

  static final RegExp _emailRegex =
      RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

  static String? required(String? value, {String field = 'Bu alan'}) {
    if (value == null || value.trim().isEmpty) return '$field boş bırakılamaz';
    return null;
  }

  static String? fullName(String? value) {
    final error = required(value, field: 'Ad soyad');
    if (error != null) return error;
    if (value!.trim().length < 3) return 'Ad soyad en az 3 karakter olmalı';
    return null;
  }

  static String? email(String? value) {
    final error = required(value, field: 'E-posta');
    if (error != null) return error;
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'Geçerli bir e-posta adresi girin';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Şifre boş bırakılamaz';
    if (value.length < 6) return 'Şifre en az 6 karakter olmalı';
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'\d').hasMatch(value)) {
      return 'Şifre en az bir harf ve bir rakam içermeli';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if (value == null || value.isEmpty) return 'Şifreyi tekrar girin';
      if (value != original()) return 'Şifreler eşleşmiyor';
      return null;
    };
  }
}
