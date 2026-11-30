import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/brand.dart';
import 'auth_widgets.dart';

class RecoveryStart extends StatefulWidget {
  const RecoveryStart({super.key});
  @override
  State<RecoveryStart> createState() => _RecoveryStartState();
}

class _RecoveryStartState extends State<RecoveryStart> {
  final form = GlobalKey<FormState>();
  Future<void> start() async {
    if (!form.currentState!.validate()) return;
    final preview = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('معاينة استعادة الحساب'),
        content: const Text(
          'خدمة الإرسال غير متصلة. يمكنك تجربة الخطوات باستخدام الرمز 8520 دون تغيير أي حساب.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('معاينة'),
          ),
        ],
      ),
    );
    if (mounted && preview == true) openScreen(context, const CodeScreen());
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    logo: false,
    title: 'التحقق بكلمة المرور لمرة واحدة',
    subtitle:
        'أدخل البريد الإلكتروني أو رقم الهاتف لإرسال كلمة المرور لمرة واحدة',
    children: [
      const SizedBox(height: 32),
      Form(
        key: form,
        child: EntryField(
          '',
          hint: 'البريد الإلكتروني أو رقم هاتفك',
          validator: (v) =>
              emailError(v) == null ||
                  RegExp(r'^\+?[0-9٠-٩]{7,15}$').hasMatch(v?.trim() ?? '')
              ? null
              : 'أدخل بريدًا إلكترونيًا أو رقم هاتف صحيحًا',
        ),
      ),
      FilledButton(onPressed: start, child: const Text('إرسال')),
    ],
  );
}

class CodeScreen extends StatefulWidget {
  const CodeScreen({super.key});
  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  final nodes = List.generate(4, (_) => FocusNode());
  final digits = List.generate(4, (_) => TextEditingController());
  Timer? timer;
  int seconds = 180;
  String? error;
  @override
  void initState() {
    super.initState();
    countDown();
  }

  void countDown() {
    timer?.cancel();
    seconds = 180;
    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => seconds--);
      if (seconds == 0) timer.cancel();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final node in nodes) {
      node.dispose();
    }
    for (final digit in digits) {
      digit.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    logo: false,
    title: 'رمز التحقق',
    subtitle: 'أدخل رمز المعاينة للتحقق من عنوان بريدك الإلكتروني',
    children: [
      const SizedBox(height: 18),
      Text(
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 38),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            for (int i = 0; i < 4; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: TextField(
                    controller: digits[i],
                    focusNode: nodes[i],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(1),
                    ],
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onChanged: (s) {
                      if (s.isNotEmpty && i < 3) nodes[i + 1].requestFocus();
                      if (s.isEmpty && i > 0) nodes[i - 1].requestFocus();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
      if (error != null)
        Text(
          error!,
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      TextButton(
        onPressed: seconds > 0
            ? null
            : () {
                setState(() {
                  countDown();
                  error = null;
                  for (final d in digits) {
                    d.clear();
                  }
                });
                nodes.first.requestFocus();
              },
        child: const Text('لم تتلق أي رمز؟ إعادة الإرسال'),
      ),
      SizedBox(height: MediaQuery.sizeOf(context).height * .23),
      FilledButton(
        onPressed: () {
          if (seconds == 0 || digits.map((d) => d.text).join() != '8520') {
            setState(() => error = 'رمز غير صحيح أو منتهي الصلاحية');
            return;
          }
          openScreen(context, const ResetPasswordScreen());
        },
        child: const Text('متابعة'),
      ),
    ],
  );
}

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final form = GlobalKey<FormState>();
  final password = TextEditingController();
  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AuthPage(
    logo: false,
    title: 'إعادة تعيين كلمة المرور',
    children: [
      const SizedBox(height: 30),
      Form(
        key: form,
        child: Column(
          children: [
            EntryField(
              '',
              hint: 'كلمة مرور جديدة',
              password: true,
              controller: password,
            ),
            EntryField(
              '',
              hint: 'تأكيد كلمة المرور',
              password: true,
              validator: (v) => v != null && v.isNotEmpty && v == password.text
                  ? null
                  : 'كلمتا المرور غير متطابقتين',
            ),
          ],
        ),
      ),
      FilledButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            openScreen(context, const _RecoverySuccess());
          }
        },
        child: const Text('تحديث'),
      ),
    ],
  );
}

class _RecoverySuccess extends StatelessWidget {
  const _RecoverySuccess();
  @override
  Widget build(BuildContext context) => AuthPage(
    logo: false,
    back: false,
    children: [
      SizedBox(height: MediaQuery.sizeOf(context).height * .18),
      const CircleAvatar(
        radius: 64,
        backgroundColor: brandGreen,
        child: Icon(Icons.check, color: Colors.white, size: 64),
      ),
      const SizedBox(height: 22),
      const PageHeading('نجاح!'),
      const Text(
        'اكتملت المعاينة دون تغيير كلمة المرور.',
        textAlign: TextAlign.center,
      ),
      SizedBox(height: MediaQuery.sizeOf(context).height * .18),
      FilledButton(
        onPressed: () =>
            Navigator.of(context).popUntil((route) => route.isFirst),
        child: const Text('متابعة'),
      ),
    ],
  );
}
