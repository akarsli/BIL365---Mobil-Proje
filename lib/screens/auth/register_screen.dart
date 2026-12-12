import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user.dart';
import '../../services/auth_provider.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/snackbar.dart';
import '../../utils/validators.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/role_selector.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _departmentController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  UserRole _role = UserRole.student;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _departmentController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final error = await context.read<AuthProvider>().register(
          fullName: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          role: _role,
          department: _departmentController.text,
        );
    if (!mounted) return;
    if (error != null) {
      showAppSnackBar(context, error, isError: true);
      return;
    }
    showAppSnackBar(context, 'Kayıt başarılı, hoş geldiniz!');
    // AuthGate rolüne göre paneli açar; kayıt ekranını yığından kaldır.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<AuthProvider>().isBusy;

    return Scaffold(
      appBar: AppBar(title: const Text('Kayıt Ol')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppLogo(subtitle: 'Yeni hesap oluşturun'),
                    const SizedBox(height: 24),
                    const Text('Hesap türü', style: AppTextStyles.subtitle),
                    const SizedBox(height: 8),
                    RoleSelector(
                      selected: _role,
                      onChanged: (r) => setState(() => _role = r),
                    ),
                    const SizedBox(height: 20),
                    AppTextField(
                      key: const Key('register_name'),
                      controller: _nameController,
                      label: 'Ad Soyad',
                      prefixIcon: Icons.badge_outlined,
                      textInputAction: TextInputAction.next,
                      validator: Validators.fullName,
                    ),
                    AppTextField(
                      key: const Key('register_email'),
                      controller: _emailController,
                      label: 'E-posta',
                      hint: 'ornek@universite.edu.tr',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: Validators.email,
                    ),
                    AppTextField(
                      key: const Key('register_department'),
                      controller: _departmentController,
                      label: 'Bölüm (isteğe bağlı)',
                      prefixIcon: Icons.apartment_outlined,
                      textInputAction: TextInputAction.next,
                    ),
                    AppTextField(
                      key: const Key('register_password'),
                      controller: _passwordController,
                      label: 'Şifre',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      textInputAction: TextInputAction.next,
                      validator: Validators.password,
                    ),
                    AppTextField(
                      key: const Key('register_confirm'),
                      controller: _confirmController,
                      label: 'Şifre (tekrar)',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      validator: Validators.confirmPassword(
                          () => _passwordController.text),
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 8),
                    PrimaryButton(
                      key: const Key('register_button'),
                      label: '${_role.label} olarak kayıt ol',
                      icon: Icons.person_add_alt_1,
                      isLoading: isBusy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
