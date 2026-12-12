import 'package:flutter/material.dart';

/// Giriş ve kayıt ekranlarının ortak yerleşimi.
///
/// İçerik dikeyde ortalanmaz, üstten sabit bir boşlukla yerleşir. Böylece
/// klavye açılıp kapanırken (ekran yüksekliği her karede değişirken) form
/// yeniden ortalanıp titremez. Boşluk `MediaQuery.sizeOf` ile hesaplanır;
/// bu değer klavyeyle değişmediği için klavye animasyonu boyunca ekran
/// yeniden oluşturulmaz.
class AuthFormLayout extends StatelessWidget {
  const AuthFormLayout({
    super.key,
    required this.child,
    this.topFraction = 0.08,
  });

  final Widget child;

  /// Üst boşluğun ekran yüksekliğine oranı.
  final double topFraction;

  @override
  Widget build(BuildContext context) {
    final topGap = MediaQuery.sizeOf(context).height * topFraction;

    return GestureDetector(
      // Boş alana dokununca klavyeyi kapat.
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(24, topGap, 24, 24),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: RepaintBoundary(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
