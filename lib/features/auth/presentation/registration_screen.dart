import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../../../app/brand.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';
import '../../../app/app_dependencies.dart';
import '../domain/auth_repository.dart';
import 'registration_view_model.dart';

enum AccountKind {
  customer(
    'حساب العميل',
    'اكسب وجبات لذيذة بسعر منخفض وقدم طعامك المفضل بسهولة',
  ),
  provider(
    'حساب مقدم الطعام',
    'اعرض فائض الطعام للبيع بسعر مخفض أو تبرع به للمحتاجين',
  ),
  charity(
    'حساب المؤسسات الخيرية',
    'اكتشف التبرعات الغذائية المتاحة ونسّق استلامها وتوزيعها على المستفيدين',
  );

  const AccountKind(this.label, this.description);
  final String label, description;
}

class AccountOptions extends StatelessWidget {
  const AccountOptions({super.key});
  @override
  Widget build(BuildContext context) => AuthPage(
    title: 'اختيار نوع الحساب',
    subtitle: 'حدد نوع الحساب الذي يناسبك',
    children: [
      for (final kind in AccountKind.values)
        Container(
          padding: const EdgeInsets.all(18),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            border: Border.all(color: brandGreen),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                '${kind.index + 1} - ${kind.label}',
                style: const TextStyle(
                  color: brandGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(kind.description, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              SizedBox(
                width: 180,
                child: kind == AccountKind.customer
                    ? FilledButton(
                        onPressed: () =>
                            openScreen(context, RegistrationScreen(kind: kind)),
                        child: const Text('متابعة'),
                      )
                    : OutlinedButton(
                        onPressed: () =>
                            openScreen(context, RegistrationScreen(kind: kind)),
                        child: const Text('متابعة'),
                      ),
              ),
            ],
          ),
        ),
    ],
  );
}

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({
    super.key,
    required this.kind,
    this.profile = false,
    this.account,
  });
  final RegistrationAccount? account;
  final AccountKind kind;
  final bool profile;
  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final form = GlobalKey<FormState>();
  final password = TextEditingController();
  final fields = <String, TextEditingController>{};
  TextEditingController field(String key) =>
      fields.putIfAbsent(key, TextEditingController.new);
  String? city, type, beneficiary;
  XFile? logoFile, documentFile;
  String? localError;
  RegistrationViewModel? _model;
  RegistrationViewModel get model => _model!;
  bool get busy => model.busy;
  String? get error => localError ?? model.error;
  RegistrationOptions? get options => model.options;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_model == null) {
      _model = RegistrationViewModel(AppScope.of(context).auth)
        ..addListener(changed);
      loadOptions();
    }
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> loadOptions() => model.loadOptions();

  Widget choice(String label, String key, ValueChanged<String?> changed) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: DropdownButtonFormField<String>(
          decoration: InputDecoration(labelText: label),
          items: [
            for (final item in options?.choices[key] ?? <RegistrationChoice>[])
              DropdownMenuItem(value: item.id, child: Text(item.name)),
          ],
          onChanged: changed,
          validator: (v) => v == null ? 'اختر أحد الخيارات' : null,
        ),
      );
  bool accepted = false;
  bool get customer => widget.kind == AccountKind.customer;
  bool get charity => widget.kind == AccountKind.charity;
  @override
  void dispose() {
    model.dispose();
    password.dispose();
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> next() async {
    if (!form.currentState!.validate() || busy || options == null) return;
    final account = widget.profile
        ? widget.account!
        : RegistrationAccount(
            name: field('name').text.trim(),
            email: field('email').text.trim(),
            phone: field('phone').text.trim(),
            password: password.text,
            role: widget.kind.name,
          );
    if (!customer && !widget.profile) {
      openScreen(
        context,
        RegistrationScreen(kind: widget.kind, profile: true, account: account),
      );
      return;
    }
    if (!accepted) {
      setState(
        () => localError = 'يرجى الموافقة على شروط الخدمة وسياسة الخصوصية',
      );
      return;
    }
    setState(() => localError = null);
    RegistrationFile? logo, document;
    try {
      if (logoFile != null) {
        logo = RegistrationFile(logoFile!.name, await logoFile!.readAsBytes());
      }
      if (documentFile != null) {
        document = RegistrationFile(
          documentFile!.name,
          await documentFile!.readAsBytes(),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => localError = 'تعذر قراءة الملف المحدد. اختر الملف مجدداً.',
        );
      }
      return;
    }
    if (!mounted) return;
    final active = await model.register(
      account: account,
      city: city!,
      logo: logo,
      document: document,
      profile: customer
          ? null
          : OrganizationProfile(
              name: field('organization').text.trim(),
              type: type!,
              address: field('address').text.trim(),
              description: field('description').text.trim(),
              phone: field('business_phone').text.trim(),
              registrationNumber: field('registration').text.trim(),
              beneficiary: beneficiary,
            ),
    );
    if (!mounted || active == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          active
              ? 'تم إنشاء حسابك. يمكنك تسجيل الدخول.'
              : 'تم إرسال حسابك للمراجعة.',
        ),
      ),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = customer
        ? 'إنشاء حساب العميل'
        : charity
        ? 'إنشاء حساب المؤسسة'
        : 'إنشاء حساب المقدم';
    final finalStep = customer || widget.profile;
    return AuthPage(
      title: title,
      subtitle: customer
          ? 'انضم إلى ReBite ووفر مقابل طعام جيد'
          : 'معلومات الحساب · الخطوة ${widget.profile ? 2 : 1} من 2',
      children: [
        Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.profile) ...[
                EntryField(
                  customer
                      ? 'الاسم بالكامل - Full Name'
                      : 'اسم المسؤول - Full Name',
                  hint: 'الاسم بالكامل',
                  controller: field(widget.profile ? 'organization' : 'name'),
                ),
                EntryField(
                  customer
                      ? 'البريد الإلكتروني - Email Address'
                      : 'البريد الإلكتروني الرسمي - Work Email',
                  hint: 'example@email.com',
                  controller: field('email'),
                  keyboard: TextInputType.emailAddress,
                  validator: emailError,
                ),
                _PhoneField(controller: field('phone')),
                EntryField(
                  'كلمة المرور - Password',
                  hint: 'إنشاء كلمة المرور',
                  password: true,
                  controller: password,
                  validator: (v) => (v?.length ?? 0) < 8
                      ? 'كلمة المرور 8 أحرف على الأقل'
                      : null,
                ),
                EntryField(
                  'تأكيد كلمة المرور - Confirm Password',
                  hint: 'تأكيد كلمة المرور',
                  password: true,
                  validator: (v) => v == password.text && v!.isNotEmpty
                      ? null
                      : 'كلمتا المرور غير متطابقتين',
                ),
                if (customer) choice('المدينة', 'cities', (v) => city = v),
              ] else ...[
                EntryField(
                  charity
                      ? 'اسم المؤسسة - Organization Name'
                      : 'اسم المنشأة - Business Name',
                  hint: 'الاسم بالكامل',
                  controller: field(widget.profile ? 'organization' : 'name'),
                ),
                choice(
                  'نوع المنشأة',
                  charity ? 'organization_types' : 'business_types',
                  (v) => type = v,
                ),
                if (charity)
                  EntryField(
                    'رقم التسجيل الرسمي - Registration Number',
                    hint: 'رقم التسجيل الرسمي',
                    controller: field('registration'),
                  )
                else
                  _PhoneField(
                    business: true,
                    controller: field('business_phone'),
                  ),
                choice('المدينة', 'cities', (v) => city = v),
                EntryField(
                  charity
                      ? 'عنوان المؤسسة - Organization Address'
                      : 'عنوان المنشأة - Business Address',
                  hint: 'المدينة، المنطقة، الشارع',
                  controller: field('address'),
                ),
                if (charity)
                  choice(
                    'المستفيدون',
                    'beneficiary_groups',
                    (v) => beneficiary = v,
                  ),
                EntryField(
                  charity
                      ? 'نبذة عن المؤسسة - Organization Description'
                      : 'نبذة عن المنشأة - Business Description',
                  hint: 'اكتب نبذة مختصرة',
                  controller: field('description'),
                  lines: 3,
                ),
                _UploadField(
                  label: charity
                      ? 'شعار المؤسسة - Organization Logo'
                      : 'شعار المنشأة - Business Logo',
                  imageOnly: true,
                  onChanged: (file) {
                    logoFile = file;
                    model.clearLogo();
                  },
                ),
                _UploadField(
                  onChanged: (file) {
                    documentFile = file;
                    model.clearDocument();
                  },
                  label: 'مستند إثبات التسجيل - Official Registration Document',
                ),
              ],
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (options == null)
                TextButton(
                  onPressed: loadOptions,
                  child: const Text('تحميل خيارات التسجيل'),
                ),
              FilledButton(
                onPressed: busy || options == null ? null : next,
                child: Text(
                  busy
                      ? 'جارٍ التسجيل...'
                      : finalStep
                      ? 'التسجيل'
                      : 'التالي',
                ),
              ),
              if (finalStep)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: accepted,
                  onChanged: (v) => setState(() => accepted = v ?? false),
                  title: const Text(
                    'من خلال المتابعة فإنك توافق على شروط الخدمة وسياسة الخصوصية الخاصة بـ ReBite.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              if (customer) const SocialButtons(),
            ],
          ),
        ),
      ],
    );
  }
}

class _PhoneField extends StatelessWidget {
  const _PhoneField({this.business = false, this.controller});
  final TextEditingController? controller;
  final bool business;
  @override
  Widget build(BuildContext context) => EntryField(
    business ? 'هاتف المنشأة - Business Phone' : 'رقم الهاتف - Phone Number',
    hint: '🇪🇬   +20 1x xxx xxxx',
    keyboard: TextInputType.phone,
    controller: controller,
    validator: (v) =>
        RegExp(r'^\+?[0-9٠-٩\s()-]{7,20}$').hasMatch(v?.trim() ?? '')
        ? null
        : 'أدخل رقم هاتف صحيحًا',
  );
}

class _UploadField extends StatelessWidget {
  const _UploadField({
    required this.label,
    this.imageOnly = false,
    required this.onChanged,
  });
  final ValueChanged<XFile> onChanged;
  final String label;
  final bool imageOnly;
  @override
  Widget build(BuildContext context) => FormField<XFile>(
    validator: (file) => file == null ? 'اختر ملفًا' : null,
    builder: (state) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 92),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              final types = XTypeGroup(
                label: 'Files',
                extensions: ['jpg', 'jpeg', 'png', if (!imageOnly) 'pdf'],
                uniformTypeIdentifiers: [
                  'public.jpeg',
                  'public.png',
                  if (!imageOnly) 'com.adobe.pdf',
                ],
                mimeTypes: [
                  'image/jpeg',
                  'image/png',
                  if (!imageOnly) 'application/pdf',
                ],
              );
              final file = await openFile(acceptedTypeGroups: [types]);
              if (file != null && state.mounted) {
                state.didChange(file);
                onChanged(file);
              }
            },
            icon: Icon(
              imageOnly
                  ? Icons.add_a_photo_outlined
                  : Icons.upload_file_outlined,
            ),
            label: Text(state.value?.name ?? 'اختيار ملف'),
          ),
          if (state.hasError)
            Text(
              state.errorText!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
  );
}
