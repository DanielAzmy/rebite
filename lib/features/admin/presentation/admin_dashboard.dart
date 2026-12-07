import 'package:flutter/material.dart';
import '../domain/admin_repository.dart';
import 'admin_view_model.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key, required this.repository});
  final AdminRepository repository;
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late final model = AdminViewModel(widget.repository)..addListener(changed);
  late Future<AdminSnapshot> data = model.load();
  final search = TextEditingController();
  int section = 0;
  String status = 'all', role = 'all';
  static const titles = [
    'نظرة عامة',
    'الحسابات',
    'الوجبات',
    'الطلبات',
    'الشكاوى',
  ];
  static const icons = [
    Icons.dashboard_outlined,
    Icons.people_outline,
    Icons.restaurant_menu,
    Icons.receipt_long_outlined,
    Icons.support_agent,
  ];
  static const labels = {
    'pending_review': 'قيد المراجعة',
    'active': 'نشط',
    'rejected': 'مرفوض',
    'suspended': 'موقوف',
    'published': 'منشور',
    'paused': 'متوقف مؤقتاً',
    'hidden': 'مخفي',
    'removed': 'محذوف',
    'requested': 'طلب جديد',
    'accepted': 'مقبول',
    'ready': 'جاهز',
    'out_for_delivery': 'في الطريق',
    'completed': 'مكتمل',
    'cancelled': 'ملغي',
    'open': 'مفتوحة',
    'in_progress': 'قيد المعالجة',
    'resolved': 'تم الحل',
    'closed': 'مغلقة',
    'customer': 'عميل',
    'provider': 'مقدم طعام',
    'charity': 'مؤسسة خيرية',
    'admin': 'مدير',
    'approve': 'الموافقة',
    'reject': 'رفض الحساب',
    'suspend': 'إيقاف الحساب',
    'reinstate': 'إعادة التفعيل',
  };
  String label(String value) => labels[value] ?? value;
  void changed() {
    if (mounted) setState(() {});
  }

  void choose(int value) {
    setState(() {
      section = value;
      status = 'all';
      role = 'all';
      search.clear();
    });
  }

  Future<void> refresh() async {
    setState(() => data = model.load());
    await data;
  }

  @override
  void dispose() {
    model.dispose();
    search.dispose();
    super.dispose();
  }

  Future<void> execute(Future<bool?> Function() command) async {
    final success = await command();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success == true
              ? 'تم حفظ التغيير'
              : model.error ?? 'تعذر إتمام الإجراء',
        ),
      ),
    );
    if (success == true) {
      try {
        await refresh();
      } catch (_) {
        /* FutureBuilder presents load errors. */
      }
    }
  }

  Future<String?> confirm(String title, {bool reasonRequired = false}) async {
    final reason = TextEditingController();
    final form = GlobalKey<FormState>();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('سيتم تطبيق هذا التغيير فوراً.'),
              if (reasonRequired) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: reason,
                  decoration: const InputDecoration(labelText: 'سبب القرار'),
                  maxLines: 3,
                  maxLength: 1000,
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'السبب مطلوب' : null,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(ctx, reason.text.trim());
              }
            },
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    // Wait until the dialog's reverse transition finishes before releasing its controller.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    reason.dispose();
    return result;
  }

  Future<void> decide(AdminAccount account, String action) async {
    final reason = await confirm(
      '${label(action)}: ${account.account.name}',
      reasonRequired: ['reject', 'suspend'].contains(action),
    );
    if (reason != null && mounted) {
      await execute(() => model.decide(account, action, reason));
    }
  }

  Future<void> moderate(ModeratedOffer offer, bool visible) async {
    final reason = await confirm(
      '${visible ? 'إعادة نشر' : 'إخفاء'}: ${offer.title}',
      reasonRequired: !visible,
    );
    if (reason != null && mounted) {
      await execute(() => model.moderate(offer, visible, reason));
    }
  }

  Widget badge(String value) {
    final good = [
      'active',
      'published',
      'completed',
      'resolved',
    ].contains(value);
    final pending = ['pending_review', 'requested', 'open'].contains(value);
    final color = good
        ? const Color(0xff246443)
        : pending
        ? const Color(0xff9d620d)
        : const Color(0xff666b74);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label(value),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget empty() => const Padding(
    padding: EdgeInsets.all(36),
    child: Column(
      children: [
        Icon(Icons.search_off, size: 42, color: Colors.grey),
        SizedBox(height: 12),
        Text('لا توجد نتائج مطابقة'),
      ],
    ),
  );
  bool matches(String value) =>
      value.toLowerCase().contains(search.text.trim().toLowerCase());
  Widget filters(List<String> statuses, {bool accounts = false}) => Column(
    children: [
      TextField(
        controller: search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: section == 1
              ? 'ابحث بالاسم أو البريد أو المؤسسة'
              : 'بحث...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: search.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () => setState(search.clear),
                  icon: const Icon(Icons.close),
                ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final value in ['all', ...statuses])
            ChoiceChip(
              label: Text(value == 'all' ? 'الكل' : label(value)),
              selected: status == value,
              onSelected: (_) => setState(() => status = value),
            ),
        ],
      ),
      if (accounts)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: DropdownButtonFormField<String>(
            initialValue: role,
            decoration: const InputDecoration(labelText: 'نوع الحساب'),
            items: [
              for (final value in [
                'all',
                'provider',
                'charity',
                'customer',
                'admin',
              ])
                DropdownMenuItem(
                  value: value,
                  child: Text(value == 'all' ? 'كل الحسابات' : label(value)),
                ),
            ],
            onChanged: (v) => setState(() => role = v!),
          ),
        ),
    ],
  );
  Future<void> accountDetails(AdminAccount item) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.account.name,
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              badge(item.account.status),
              for (final entry in [
                ('نوع الحساب', label(item.account.role)),
                ('البريد الإلكتروني', item.account.email),
                ('الهاتف', item.phone),
                ('المؤسسة', item.organization),
                ('المدينة', item.account.city ?? ''),
                ('العنوان', item.address),
                ('الوصف', item.description),
              ])
                if (entry.$2.isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.$1),
                    subtitle: SelectableText(entry.$2),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> complaintDetails(AdminComplaint complaint) async {
    final reply = TextEditingController();
    var messages = model.messages(complaint.id);
    bool sending = false;
    String? error;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(ctx).height * .65,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    complaint.subject,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  Text(complaint.user),
                  Expanded(
                    child: FutureBuilder<List<ComplaintMessage>>(
                      future: messages,
                      builder: (_, s) {
                        if (s.hasError) {
                          return Center(
                            child: TextButton(
                              onPressed: () => update(
                                () => messages = model.messages(complaint.id),
                              ),
                              child: const Text('إعادة المحاولة'),
                            ),
                          );
                        }
                        if (!s.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        return ListView(
                          children: [
                            for (final m in s.requireData)
                              Card(
                                child: ListTile(
                                  title: Text(m.body),
                                  subtitle: Text(
                                    '${m.at.day}/${m.at.month}/${m.at.year} · ${m.at.hour}:${m.at.minute.toString().padLeft(2, '0')}',
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
                  TextField(
                    controller: reply,
                    enabled: !sending,
                    maxLength: 5000,
                    minLines: 1,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'الرد على الشكوى',
                    ),
                  ),
                  FilledButton(
                    onPressed: sending
                        ? null
                        : () async {
                            update(() => sending = true);
                            final ok = await model.reply(
                              complaint.id,
                              reply.text,
                            );
                            if (!ctx.mounted) return;
                            update(() {
                              sending = false;
                              error = ok == true ? null : model.error;
                              if (ok == true) {
                                reply.clear();
                                messages = model.messages(complaint.id);
                              }
                            });
                          },
                    child: Text(sending ? 'جارٍ الإرسال...' : 'إرسال الرد'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    reply.dispose();
  }

  List<Widget> content(AdminSnapshot snapshot) {
    if (section == 0) {
      return [
        ExpansionTile(
          title: const Text('سجل قرارات الحسابات'),
          children: [
            if (snapshot.reviews.isEmpty)
              const ListTile(title: Text('لا توجد قرارات بعد')),
            for (final review in snapshot.reviews.reversed)
              ListTile(
                title: Text('${label(review.action)} · ${review.account}'),
                subtitle: Text(
                  '${review.reason}\n${review.reviewer} · ${review.at.toString().substring(0, 16)}',
                ),
              ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xff204c38),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'إدارة ReBite',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${snapshot.pending} حسابات تنتظر المراجعة · ${snapshot.openComplaints} شكاوى تحتاج المتابعة',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: () {
                  choose(1);
                  setState(() => status = 'pending_review');
                },
                child: const Text('مراجعة الحسابات'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (_, box) => Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final metric in [
                (
                  'إجمالي الحسابات',
                  '${snapshot.accounts.length}',
                  Icons.people_outline,
                ),
                (
                  'بانتظار المراجعة',
                  '${snapshot.pending}',
                  Icons.fact_check_outlined,
                ),
                ('وجبات متاحة', '${snapshot.activeOffers}', Icons.restaurant),
                (
                  'إجمالي الطلبات',
                  '${snapshot.orders.length}',
                  Icons.shopping_bag_outlined,
                ),
                (
                  'مبيعات مدفوعة',
                  '${snapshot.sales.toStringAsFixed(2)} ج.م',
                  Icons.payments_outlined,
                ),
                (
                  'شكاوى مفتوحة',
                  '${snapshot.openComplaints}',
                  Icons.support_agent,
                ),
              ])
                SizedBox(
                  width: box.maxWidth > 700
                      ? (box.maxWidth - 24) / 3
                      : (box.maxWidth - 12) / 2,
                  child: Card.outlined(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(metric.$3, color: const Color(0xff2a6848)),
                          const SizedBox(height: 14),
                          Text(
                            metric.$2,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(metric.$1),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'آخر الطلبات',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        if (snapshot.orders.isEmpty) empty(),
        for (final order in snapshot.orders.reversed.take(5))
          Card.outlined(
            child: ListTile(
              title: Text(order.title),
              subtitle: Text('${order.quantity} وجبات · ${order.total} ج.م'),
              trailing: badge(order.status),
            ),
          ),
      ];
    }
    if (section == 1) {
      final items = snapshot.accounts
          .where(
            (a) =>
                (status == 'all' || a.account.status == status) &&
                (role == 'all' || a.account.role == role) &&
                matches(
                  '${a.account.name} ${a.account.email} ${a.organization}',
                ),
          )
          .toList();
      return [
        filters([
          'pending_review',
          'active',
          'suspended',
          'rejected',
        ], accounts: true),
        const SizedBox(height: 16),
        Text('${items.length} حساب'),
        if (items.isEmpty) empty(),
        for (final item in items)
          Card.outlined(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(child: Icon(Icons.person_outline)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.account.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            Text(label(item.account.role)),
                          ],
                        ),
                      ),
                      badge(item.account.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(item.account.email),
                  if (item.organization.isNotEmpty) Text(item.organization),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        onPressed: () => accountDetails(item),
                        child: const Text('التفاصيل'),
                      ),
                      for (final action in item.actions)
                        TextButton(
                          onPressed: model.busy
                              ? null
                              : () => decide(item, action),
                          child: Text(label(action)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ];
    }
    if (section == 2) {
      final items = snapshot.offers
          .where(
            (o) =>
                (status == 'all' || o.status == status) &&
                matches('${o.title} ${o.provider}'),
          )
          .toList();
      return [
        filters(['published', 'paused', 'hidden', 'removed']),
        const SizedBox(height: 16),
        Text('${items.length} وجبة'),
        if (items.isEmpty) empty(),
        for (final item in items)
          Card.outlined(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(item.provider),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      badge(item.status),
                      if (item.expired)
                        const Chip(label: Text('منتهية الصلاحية')),
                    ],
                  ),
                  Text('${item.available} حصص متاحة · ${item.price} ج.م'),
                  if (item.reason.isNotEmpty)
                    Text('سبب الإشراف: ${item.reason}'),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed:
                          model.busy ||
                              item.status == 'removed' ||
                              item.status != 'published' && item.expired
                          ? null
                          : () => moderate(item, item.status != 'published'),
                      icon: Icon(
                        item.status == 'published'
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      label: Text(
                        item.status == 'published'
                            ? 'إخفاء الوجبة'
                            : 'إعادة النشر',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ];
    }
    if (section == 3) {
      final items = snapshot.orders
          .where(
            (o) =>
                (status == 'all' || o.status == status) &&
                matches('${o.title} ${o.id}'),
          )
          .toList();
      return [
        filters([
          'requested',
          'accepted',
          'ready',
          'out_for_delivery',
          'completed',
          'cancelled',
          'rejected',
        ]),
        const SizedBox(height: 16),
        Text('${items.length} طلب'),
        if (items.isEmpty) empty(),
        for (final order in items.reversed)
          Card.outlined(
            child: ListTile(
              title: Text(order.title),
              subtitle: Text(
                '${order.quantity} وجبات · ${order.total} ج.م\n${order.id}',
              ),
              isThreeLine: true,
              trailing: badge(order.status),
            ),
          ),
      ];
    }
    final items = snapshot.complaints
        .where(
          (c) =>
              (status == 'all' || c.status == status) &&
              matches('${c.subject} ${c.user} ${c.message}'),
        )
        .toList();
    return [
      filters(['open', 'in_progress', 'resolved', 'closed']),
      const SizedBox(height: 16),
      Text('${items.length} شكوى'),
      if (items.isEmpty) empty(),
      for (final complaint in items.reversed)
        Card.outlined(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  complaint.subject,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(complaint.user),
                Text(
                  complaint.message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                badge(complaint.status),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => complaintDetails(complaint),
                      child: const Text('المحادثة'),
                    ),
                    PopupMenuButton<String>(
                      enabled: !model.busy,
                      onSelected: (value) async {
                        final confirmed = await confirm(
                          'تغيير الحالة إلى ${label(value)}',
                        );
                        if (confirmed != null && mounted) {
                          await execute(
                            () => model.setStatus(complaint, value),
                          );
                        }
                      },
                      itemBuilder: (_) => [
                        for (final value in [
                          'open',
                          'in_progress',
                          'resolved',
                          'closed',
                        ])
                          if (value != complaint.status)
                            PopupMenuItem(
                              value: value,
                              child: Text(label(value)),
                            ),
                      ],
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('تغيير الحالة'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 850;
      return Column(
        children: [
          if (model.busy) const LinearProgressIndicator(),
          Expanded(
            child: Row(
              children: [
                if (wide)
                  NavigationRail(
                    selectedIndex: section,
                    onDestinationSelected: choose,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (var i = 0; i < titles.length; i++)
                        NavigationRailDestination(
                          icon: Icon(icons[i]),
                          label: Text(titles[i]),
                        ),
                    ],
                  ),
                if (wide) const VerticalDivider(width: 1),
                Expanded(
                  child: FutureBuilder<AdminSnapshot>(
                    future: data,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${snapshot.error}'),
                              TextButton(
                                onPressed: refresh,
                                child: const Text('إعادة المحاولة'),
                              ),
                            ],
                          ),
                        );
                      }
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return RefreshIndicator(
                        onRefresh: refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.all(wide ? 28 : 16),
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    titles[section],
                                    style: Theme.of(
                                      context,
                                    ).textTheme.headlineSmall,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'تحديث البيانات',
                                  onPressed: model.busy ? null : refresh,
                                  icon: const Icon(Icons.refresh),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ...content(snapshot.requireData),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          if (!wide)
            NavigationBar(
              selectedIndex: section,
              onDestinationSelected: choose,
              destinations: [
                for (var i = 0; i < titles.length; i++)
                  NavigationDestination(icon: Icon(icons[i]), label: titles[i]),
              ],
            ),
        ],
      );
    },
  );
}
