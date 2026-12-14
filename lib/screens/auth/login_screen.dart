import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../services/auth_provider.dart';
import '../../utils/snackbar.dart';
import '../../utils/validators.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/auth_form_layout.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final error = await context.read<AuthProvider>().login(
      _emailController.text,
      _passwordController.text,
    );
    if (!mounted) return;
    if (error != null) showAppSnackBar(context, error, isError: true);
    // Başarılıysa AuthGate kullanıcıyı rolüne göre yönlendirir.
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.select<AuthProvider, bool>((a) => a.isBusy);

    // Bu ekranda AppBar olmadığı için durum çubuğu stilini kendimiz veriyoruz;
    // yoksa koyu AppBar'lı Kayıt Ol ekranından dönünce ikonlar beyaz kalır.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: AuthFormLayout(
          topFraction: 0.12,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppLogo(
                  subtitle: 'Ofis saati randevularınızı kolayca yönetin',
                ),
                const SizedBox(height: 32),
                AppTextField(
                  key: const Key('login_email'),
                  controller: _emailController,
                  label: 'E-posta',
                  hint: 'ornek@universite.edu.tr',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: Validators.email,
                ),
                AppTextField(
                  key: const Key('login_password'),
                  controller: _passwordController,
                  label: 'Şifre',
                  hint: 'Şifrenizi girin',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) => Validators.required(v, field: 'Şifre'),
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 8),
                PrimaryButton(
                  key: const Key('login_button'),
                  label: 'Giriş Yap',
                  icon: Icons.login,
                  isLoading: isBusy,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Hesabınız yok mu?'),
                    TextButton(
                      onPressed: isBusy
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const RegisterScreen(),
                              ),
                            ),
                      child: const Text('Kayıt Ol'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
