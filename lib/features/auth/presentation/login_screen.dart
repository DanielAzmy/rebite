import 'package:flutter/material.dart';
import 'auth_widgets.dart';
import 'registration_screen.dart';
import '../../../app/app_dependencies.dart';
import 'login_view_model.dart';
import '../../home/presentation/customer_home.dart';
import '../../account/presentation/role_home.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  LoginViewModel? _model;
  LoginViewModel get model => _model!;
  bool get busy => model.busy;
  String? get error => model.error;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _model ??= LoginViewModel(AppScope.of(context).auth)..addListener(changed);
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    model.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate() || busy) return;
    final account = await model.login(email.text, password.text);
    if (!mounted || account == null) return;
    final dependencies = AppScope.of(context);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => account.isCustomer
            ? CustomerHome(repository: dependencies.customer)
            : RoleHome(repository: dependencies.account),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    back: false,
    title: 'تسجيل الدخول هنا',
    subtitle: 'مرحباً بعودتك، لقد افتقدناك!',
    children: [
      Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EntryField(
              'البريد الإلكتروني - Email Address',
              hint: 'example@email.com',
              controller: email,
              keyboard: TextInputType.emailAddress,
              validator: emailError,
            ),
            EntryField(
              'كلمة المرور - Password',
              hint: 'إدخال كلمة المرور',
              password: true,
              controller: password,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('استعادة كلمة المرور غير متاحة حالياً.'),
                  ),
                ),
                child: const Text('نسيت كلمة السر؟'),
              ),
            ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              onPressed: busy ? null : submit,
              child: Text(busy ? 'جارٍ تسجيل الدخول...' : 'تسجيل الدخول'),
            ),
          ],
        ),
      ),
      TextButton(
        onPressed: () => openScreen(context, const AccountOptions()),
        child: const Text(
          'إنشاء حساب جديد',
          style: TextStyle(decoration: TextDecoration.underline),
        ),
      ),
      const SocialButtons(),
    ],
  );
}
