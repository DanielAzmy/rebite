import 'package:flutter/material.dart';
import '../../../app/brand.dart';

void openScreen(BuildContext context, Widget screen) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.width = 160});
  final double width;
  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/logo.png',
    filterQuality: FilterQuality.high,
    width: width,
    semanticLabel: 'ReBite',
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: const TextStyle(
      color: brandGreen,
      fontSize: 28,
      fontWeight: FontWeight.w800,
      height: 1.5,
    ),
  );
}

class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.children,
    this.back = true,
    this.logo = true,
    this.title,
    this.subtitle,
  });
  final List<Widget> children;
  final bool back, logo;
  final String? title, subtitle;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
            children: [
              if (back)
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'رجوع',
                    icon: const Icon(
                      Icons.arrow_back,
                      textDirection: TextDirection.ltr,
                    ),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                ),
              if (!back) const SizedBox(height: 54),
              if (title != null) PageHeading(title!),
              if (subtitle != null)
                Text(subtitle!, textAlign: TextAlign.center),
              if (logo)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: BrandLogo()),
                ),
              ...children,
            ],
          ),
        ),
      ),
    ),
  );
}

class EntryField extends StatefulWidget {
  const EntryField(
    this.label, {
    super.key,
    this.hint,
    this.password = false,
    this.keyboard,
    this.validator,
    this.controller,
    this.lines = 1,
  });
  final String label;
  final String? hint;
  final bool password;
  final int lines;
  final TextInputType? keyboard;
  final FormFieldValidator<String>? validator;
  final TextEditingController? controller;
  @override
  State<EntryField> createState() => _EntryFieldState();
}

class _EntryFieldState extends State<EntryField> {
  bool hidden = true;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(widget.label, style: const TextStyle(fontSize: 13)),
          ),
        TextFormField(
          controller: widget.controller,
          keyboardType: widget.keyboard,
          maxLines: widget.lines,
          obscureText: widget.password && hidden,
          autocorrect: !widget.password,
          enableSuggestions: !widget.password,
          decoration: InputDecoration(
            hintText: widget.hint,
            suffixIcon: widget.password
                ? IconButton(
                    tooltip: hidden ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                    icon: Icon(
                      hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () => setState(() => hidden = !hidden),
                  )
                : null,
          ),
          validator:
              widget.validator ??
              (value) => value == null || value.trim().isEmpty
                  ? 'هذا الحقل مطلوب'
                  : null,
        ),
      ],
    ),
  );
}

String? emailError(String? value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
    ? null
    : 'أدخل بريدًا إلكترونيًا صحيحًا';

void offlineNotice(BuildContext context) =>
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('الخدمة غير متصلة بعد. لم يتم إرسال بياناتك.'),
      ),
    );

class SocialButtons extends StatelessWidget {
  const SocialButtons({super.key});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 22),
      const Text('أو الاستمرار مع'),
      const SizedBox(height: 10),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Wrap(
          spacing: 8,
          children: [
            for (final name in ['Google', 'Apple ID'])
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xffefefed),
                ),
                onPressed: null,
                icon: name == 'Google'
                    ? const Text(
                        'G',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      )
                    : const Icon(Icons.apple),
                label: Text(name),
              ),
          ],
        ),
      ),
    ],
  );
}
