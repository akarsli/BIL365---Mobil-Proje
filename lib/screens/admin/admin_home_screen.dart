import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user.dart';
import '../../services/auth_provider.dart';
import '../../services/exceptions.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/snackbar.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/auth_form_layout.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/role_home_scaffold.dart';

/// Yönetici paneli: öğretim üyelerini listeler ve yeni öğretim üyesi ekler.
/// Öğretim üyesi hesabı yalnızca buradan açılabilir.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleHomeScaffold(
      accentColor: AppColors.admin,
      tabs: [
        HomeTab(
          label: 'Öğretim Üyeleri',
          icon: Icons.groups_outlined,
          body: AcademicListTab(),
        ),
        HomeTab(
          label: 'Yeni Ekle',
          icon: Icons.person_add_alt_1_outlined,
          body: AddAcademicTab(),
        ),
      ],
    );
  }
}

/// Kayıtlı öğretim üyelerinin listesi. Sekmeye her geçişte yenilenir.
class AcademicListTab extends StatefulWidget {
  const AcademicListTab({super.key});

  @override
  State<AcademicListTab> createState() => _AcademicListTabState();
}

class _AcademicListTabState extends State<AcademicListTab> {
  late Future<List<User>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<User>> _load() =>
      context.read<AuthProvider>().service.getAcademics();

  Future<void> _refresh() async {
    final future = _load();
    setState(() => _future = future);
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<User>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingIndicator();
        }
        if (snapshot.hasError) {
          return const EmptyState(
            message: 'Liste yüklenemedi.',
            icon: Icons.error_outline,
          );
        }
        final academics = snapshot.data!;
        if (academics.isEmpty) {
          return const EmptyState(
            message:
                'Henüz öğretim üyesi eklenmedi.\n'
                '"Yeni Ekle" sekmesinden ekleyebilirsiniz.',
            icon: Icons.groups_outlined,
          );
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: academics.length,
            itemBuilder: (context, i) => _AcademicCard(user: academics[i]),
          ),
        );
      },
    );
  }
}

class _AcademicCard extends StatelessWidget {
  const _AcademicCard({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final initials = user.fullName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.academic,
          child: Text(initials, style: const TextStyle(color: Colors.white)),
        ),
        title: Text(user.fullName, style: AppTextStyles.subtitle),
        subtitle: Text(
          [
            user.email,
            if (user.department != null) user.department!,
          ].join('\n'),
          style: AppTextStyles.caption,
        ),
        isThreeLine: user.department != null,
      ),
    );
  }
}

/// Yeni öğretim üyesi ekleme formu.
class AddAcademicTab extends StatefulWidget {
  const AddAcademicTab({super.key});

  @override
  State<AddAcademicTab> createState() => _AddAcademicTabState();
}

class _AddAcademicTabState extends State<AddAcademicTab> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _departmentController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isBusy = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _departmentController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    setState(() => _isBusy = true);
    try {
      final created = await auth.service.createAcademic(
        currentUser: auth.currentUser,
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        department: _departmentController.text,
      );
      if (!mounted) return;
      showAppSnackBar(
        context,
        '${created.fullName} öğretim üyesi olarak eklendi.',
      );
      _formKey.currentState!.reset();
      _nameController.clear();
      _emailController.clear();
      _departmentController.clear();
      _passwordController.clear();
    } on AppException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormLayout(
      topFraction: 0.02,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Yeni Öğretim Üyesi', style: AppTextStyles.title),
            const SizedBox(height: 4),
            const Text(
              'Hesap bilgilerini öğretim üyesiyle paylaşın; bu e-posta ve '
              'şifreyle giriş yapabilir.',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 20),
            AppTextField(
              key: const Key('academic_name'),
              controller: _nameController,
              label: 'Ad Soyad',
              hint: 'Örn. Dr. Ayşe Yılmaz',
              prefixIcon: Icons.badge_outlined,
              textInputAction: TextInputAction.next,
              validator: Validators.fullName,
            ),
            AppTextField(
              key: const Key('academic_email'),
              controller: _emailController,
              label: 'E-posta',
              hint: 'ornek@universite.edu.tr',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: Validators.email,
            ),
            AppTextField(
              key: const Key('academic_department'),
              controller: _departmentController,
              label: 'Bölüm (isteğe bağlı)',
              hint: 'Örn. Bilgisayar Mühendisliği',
              prefixIcon: Icons.apartment_outlined,
              textInputAction: TextInputAction.next,
            ),
            AppTextField(
              key: const Key('academic_password'),
              controller: _passwordController,
              label: 'Geçici Şifre',
              hint: 'En az 6 karakter, harf ve rakam',
              prefixIcon: Icons.lock_outline,
              isPassword: true,
              textInputAction: TextInputAction.done,
              validator: Validators.password,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              key: const Key('add_academic_button'),
              label: 'Öğretim Üyesini Ekle',
              icon: Icons.person_add_alt_1,
              isLoading: _isBusy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
