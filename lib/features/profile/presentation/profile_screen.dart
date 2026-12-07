import '../../auth/presentation/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import '../domain/profile_repository.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.repository});
  final ProfileRepository repository;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      address = TextEditingController(),
      description = TextEditingController();
  Profile? profile;
  String city = 'cairo';
  String? error;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final p = await widget.repository.load();
      if (!mounted) return;
      setState(() {
        profile = p;
        name.text = p.name;
        address.text = p.address;
        description.text = p.description;
        city = ['cairo', 'giza', 'alexandria'].contains(p.city)
            ? p.city
            : 'cairo';
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> run(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      await load();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> changePassword() async {
    final current = TextEditingController(), next = TextEditingController();
    String? failure;
    bool saving = false;
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: const Text('تغيير كلمة المرور'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: current,
                obscureText: true,
                enabled: !saving,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور الحالية',
                ),
              ),
              TextField(
                controller: next,
                obscureText: true,
                enabled: !saving,
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور الجديدة (10 أحرف على الأقل)',
                ),
              ),
              if (failure != null) Text(failure!),
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (next.text.length < 10 || next.text.length > 72) {
                        update(() => failure = 'استخدم 10 إلى 72 حرفاً');
                        return;
                      }
                      update(() => saving = true);
                      try {
                        await widget.repository.changePassword(
                          current.text,
                          next.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        if (ctx.mounted) {
                          update(() {
                            saving = false;
                            failure = '$e';
                          });
                        }
                      }
                    },
              child: Text(saving ? 'جارٍ الحفظ...' : 'حفظ وتسجيل الخروج'),
            ),
          ],
        ),
      ),
    );
    current.dispose();
    next.dispose();
    if (changed == true && mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  @override
  void dispose() {
    name.dispose();
    address.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الملف الشخصي')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: profile == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (error != null) ...[
                    Text(error!),
                    TextButton(
                      onPressed: load,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ] else
                    const CircularProgressIndicator(),
                ],
              )
            : Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 46,
                        backgroundImage: profile!.photo == null
                            ? null
                            : MemoryImage(profile!.photo!),
                        child: profile!.photo == null
                            ? const Icon(Icons.person, size: 46)
                            : null,
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final file = await openFile(
                                    acceptedTypeGroups: [
                                      const XTypeGroup(
                                        label: 'Images',
                                        extensions: ['jpg', 'jpeg', 'png'],
                                        uniformTypeIdentifiers: [
                                          'public.jpeg',
                                          'public.png',
                                        ],
                                      ),
                                    ],
                                  );
                                  if (file == null || !mounted) return;
                                  await run(() async {
                                    await widget.repository.uploadPhoto(
                                      file.name,
                                      await file.readAsBytes(),
                                    );
                                  });
                                },
                          child: const Text('تغيير الصورة'),
                        ),
                        if (profile!.photo != null)
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => run(widget.repository.removePhoto),
                            child: const Text('حذف الصورة'),
                          ),
                      ],
                    ),
                    Text(profile!.email, textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: name,
                      enabled: !busy,
                      decoration: const InputDecoration(labelText: 'الاسم'),
                      validator: (v) =>
                          (v?.trim().length ?? 0) < 2 ? 'أدخل الاسم' : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: city,
                      items: const [
                        DropdownMenuItem(
                          value: 'cairo',
                          child: Text('القاهرة'),
                        ),
                        DropdownMenuItem(value: 'giza', child: Text('الجيزة')),
                        DropdownMenuItem(
                          value: 'alexandria',
                          child: Text('الإسكندرية'),
                        ),
                      ],
                      onChanged: busy ? null : (v) => city = v!,
                      decoration: const InputDecoration(labelText: 'المدينة'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: address,
                      enabled: !busy,
                      maxLength: 1000,
                      decoration: const InputDecoration(labelText: 'العنوان'),
                    ),
                    TextFormField(
                      controller: description,
                      enabled: !busy,
                      maxLength: 2000,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'نبذة'),
                    ),
                    if (error != null)
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () async {
                              if (!form.currentState!.validate()) return;
                              await run(
                                () => widget.repository.save(
                                  name.text,
                                  city,
                                  address.text,
                                  description.text,
                                ),
                              );
                              if (context.mounted && error == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('تم حفظ الملف الشخصي'),
                                  ),
                                );
                              }
                            },
                      child: Text(busy ? 'جارٍ الحفظ...' : 'حفظ'),
                    ),
                    OutlinedButton(
                      onPressed: busy ? null : changePassword,
                      child: const Text('تغيير كلمة المرور'),
                    ),
                  ],
                ),
              ),
      ),
    ),
  );
}

class ProfileAvatar extends StatefulWidget {
  const ProfileAvatar({super.key, required this.repository});
  final ProfileRepository repository;
  @override
  State<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<ProfileAvatar> {
  late final data = widget.repository.load();
  @override
  Widget build(BuildContext context) => FutureBuilder<Profile>(
    future: data,
    builder: (_, s) => CircleAvatar(
      radius: 26,
      backgroundImage: s.data?.photo == null
          ? null
          : MemoryImage(s.data!.photo!),
      child: s.data?.photo == null ? const Icon(Icons.person) : null,
    ),
  );
}
