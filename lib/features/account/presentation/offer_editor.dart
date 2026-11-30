import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import '../domain/account_repository.dart';
import '../domain/provider_offer.dart';
import 'offer_editor_view_model.dart';

class OfferEditor extends StatefulWidget {
  const OfferEditor({super.key, required this.repository, this.existing});
  final AccountRepository repository;
  final ProviderOffer? existing;
  @override
  State<OfferEditor> createState() => _OfferEditorState();
}

class _OfferEditorState extends State<OfferEditor> {
  final form = GlobalKey<FormState>();
  late final model = OfferEditorViewModel(
    widget.repository,
    existing: widget.existing,
  )..addListener(changed);
  final title = TextEditingController(),
      description = TextEditingController(),
      quantity = TextEditingController(),
      price = TextEditingController(),
      address = TextEditingController();
  late DateTime prepared, expires;
  bool donation = false, readingPhoto = false;
  String? category, city, localError;
  @override
  void initState() {
    super.initState();
    final draft = widget.existing?.draft;
    title.text = draft?.title ?? '';
    description.text = draft?.description ?? '';
    quantity.text = '${draft?.portions ?? 1}';
    price.text = ((draft?.priceMinor ?? 0) / 100).toStringAsFixed(2);
    address.text = draft?.address ?? '';
    donation = draft?.donation ?? false;
    category = draft?.category;
    city = draft?.city;
    prepared = draft?.preparedAt ?? DateTime.now();
    expires = draft?.expiresAt ?? DateTime.now().add(const Duration(hours: 4));
    model.load();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    model.dispose();
    for (final c in [title, description, quantity, price, address]) {
      c.dispose();
    }
    super.dispose();
  }

  String dateLabel(DateTime value) =>
      '${value.day}/${value.month}/${value.year}  ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  Future<void> pickDate(bool expiry) async {
    final current = expiry ? expires : prepared;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    setState(() {
      final value = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      if (expiry) {
        expires = value;
      } else {
        prepared = value;
      }
    });
  }

  Future<void> pickPhoto() async {
    setState(() => readingPhoto = true);
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(
            label: 'Meal photo',
            extensions: ['jpg', 'jpeg', 'png'],
            uniformTypeIdentifiers: ['public.jpeg', 'public.png'],
            mimeTypes: ['image/jpeg', 'image/png'],
          ),
        ],
      );
      if (file == null) return;
      if (await file.length() > 5 * 1024 * 1024) {
        if (mounted) {
          setState(() => localError = 'الحد الأقصى للصورة 5 ميجابايت.');
        }
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      model.selectPhoto(OfferPhoto(file.name, bytes));
      setState(() => localError = null);
    } catch (_) {
      if (mounted) {
        setState(() => localError = 'تعذر قراءة الصورة. اختر ملف JPG أو PNG.');
      }
    } finally {
      if (mounted) setState(() => readingPhoto = false);
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate() || model.busy) return;
    setState(() => localError = null);
    final amount = double.tryParse(price.text.trim()) ?? 0;
    final success = await model.save(
      OfferDraft(
        title: title.text.trim(),
        description: description.text.trim(),
        donation: donation,
        portions: int.parse(quantity.text),
        priceMinor: donation ? 0 : (amount * 100).round(),
        category: category!,
        city: city!,
        preparedAt: prepared,
        expiresAt: expires,
        address: address.text.trim(),
        photoId: widget.existing?.draft.photoId,
        fulfillment: widget.existing?.draft.fulfillment ?? const ['pickup'],
      ),
    );
    if (mounted && success == true) Navigator.pop(context, true);
  }

  Widget field(
    String label,
    TextEditingController controller, {
    TextInputType? keyboard,
    int lines = 1,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
      validator:
          validator ??
          (v) => (v?.trim().isEmpty ?? true) ? 'هذا الحقل مطلوب' : null,
    ),
  );
  @override
  Widget build(BuildContext context) {
    final image = model.photo?.bytes ?? widget.existing?.photo;
    return PopScope(
      canPop: !model.busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.existing == null ? 'إضافة وجبة' : 'تعديل الوجبة'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (model.busy) const LinearProgressIndicator(),
                  if (model.options == null) ...[
                    if (model.error != null) Text(model.error!),
                    TextButton(
                      onPressed: model.busy ? null : model.load,
                      child: const Text('تحميل خيارات الوجبة'),
                    ),
                  ] else
                    AbsorbPointer(
                      absorbing: model.busy || readingPhoto,
                      child: Form(
                        key: form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 180,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: const Color(0xfff0f5eb),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: image != null && image.isNotEmpty
                                  ? Image.memory(
                                      image,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.broken_image_outlined,
                                        size: 50,
                                      ),
                                    )
                                  : const Icon(Icons.restaurant, size: 64),
                            ),
                            TextButton.icon(
                              onPressed: pickPhoto,
                              icon: const Icon(
                                Icons.add_photo_alternate_outlined,
                              ),
                              label: Text(
                                readingPhoto
                                    ? 'جارٍ قراءة الصورة...'
                                    : 'اختيار صورة · JPG / PNG · حتى 5 MB',
                              ),
                            ),
                            const SizedBox(height: 12),
                            field(
                              'اسم الوجبة',
                              title,
                              validator: (v) => (v?.trim().length ?? 0) < 2
                                  ? 'اكتب اسماً من حرفين على الأقل'
                                  : null,
                            ),
                            field(
                              'وصف الوجبة والمكونات',
                              description,
                              lines: 3,
                              validator: (_) => null,
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('تبرع مجاني'),
                              subtitle: const Text(
                                'أوقف الخيار لبيع الوجبة بسعر مخفض',
                              ),
                              value: donation,
                              onChanged: (v) => setState(() => donation = v),
                            ),
                            if (!donation)
                              field(
                                'سعر الوجبة بالجنيه',
                                price,
                                keyboard: const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                validator: (v) =>
                                    RegExp(
                                          r'^\d+(\.\d{1,2})?$',
                                        ).hasMatch(v?.trim() ?? '') &&
                                        (double.tryParse(v!) ?? 0) > 0
                                    ? null
                                    : 'أدخل سعراً موجباً حتى منزلتين عشريتين',
                              ),
                            field(
                              'إجمالي عدد الوجبات',
                              quantity,
                              keyboard: TextInputType.number,
                              validator: (v) => (int.tryParse(v ?? '') ?? 0) > 0
                                  ? null
                                  : 'أدخل عدداً صحيحاً أكبر من صفر',
                            ),
                            if (widget.existing != null)
                              Text(
                                'محجوز بالفعل: ${widget.existing!.committed} · الكمية الإجمالية تشمل المحجوز',
                              ),
                            const SizedBox(height: 12),
                            for (final isCity in [false, true])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: DropdownButtonFormField<String>(
                                  initialValue: isCity ? city : category,
                                  decoration: InputDecoration(
                                    labelText: isCity ? 'المدينة' : 'التصنيف',
                                  ),
                                  items: [
                                    for (final option
                                        in isCity
                                            ? model.options!.cities
                                            : model.options!.categories)
                                      DropdownMenuItem(
                                        value: option.id,
                                        child: Text(option.label),
                                      ),
                                  ],
                                  onChanged: (v) => setState(() {
                                    if (isCity) {
                                      city = v;
                                    } else {
                                      category = v;
                                    }
                                  }),
                                  validator: (v) =>
                                      v == null ? 'اختر أحد الخيارات' : null,
                                ),
                              ),
                            field('عنوان الاستلام', address),
                            const Text(
                              'الاستلام من مقر مقدم الطعام. لا توجد رسوم توصيل.',
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('وقت التحضير'),
                              subtitle: Text(dateLabel(prepared)),
                              trailing: const Icon(Icons.schedule),
                              onTap: () => pickDate(false),
                            ),
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('انتهاء الصلاحية'),
                              subtitle: Text(dateLabel(expires)),
                              trailing: const Icon(Icons.event),
                              onTap: () => pickDate(true),
                            ),
                            if (localError ?? model.error
                                case final String error)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Text(
                                  error,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            FilledButton.icon(
                              onPressed: save,
                              icon: const Icon(Icons.check),
                              label: Text(
                                model.busy
                                    ? 'جارٍ الحفظ...'
                                    : widget.existing == null
                                    ? 'نشر الوجبة'
                                    : 'حفظ التعديلات',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
