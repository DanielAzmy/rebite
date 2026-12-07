import 'package:flutter/material.dart';
import '../domain/account_repository.dart';
import '../domain/provider_offer.dart';
import '../../../core/domain/account.dart';

class ProviderDashboard extends StatefulWidget {
  const ProviderDashboard({
    super.key,
    required this.overview,
    required this.busy,
    required this.onEdit,
    required this.onToggle,
    required this.onTransition,
    required this.onRefresh,
  });
  final AccountOverview overview;
  final bool busy;
  final void Function(ProviderOffer?) onEdit;
  final void Function(ProviderOffer, bool) onToggle;
  final void Function(Order, String) onTransition;
  final Future<void> Function() onRefresh;
  @override
  State<ProviderDashboard> createState() => _ProviderDashboardState();
}

class _ProviderDashboardState extends State<ProviderDashboard> {
  int tab = 0;
  String filter = 'all';
  static const labels = {
    'requested': 'طلب جديد',
    'accepted': 'تم القبول',
    'ready': 'جاهز للاستلام',
    'out_for_delivery': 'في الطريق',
    'completed': 'مكتمل',
    'cancelled': 'ملغي',
    'rejected': 'مرفوض',
    'published': 'منشور',
    'paused': 'متوقف',
    'hidden': 'مخفي بواسطة الإدارة',
    'removed': 'محذوف بواسطة الإدارة',
  };
  static const actions = {
    'accept': 'قبول',
    'reject': 'رفض',
    'mark_ready': 'جاهز للاستلام',
    'dispatch': 'إرسال للتوصيل',
    'complete': 'تأكيد التسليم',
  };
  @override
  Widget build(BuildContext context) {
    final overview = widget.overview;
    final active = overview.offers.where((o) => o.active).length;
    final stock = overview.offers
        .where((o) => o.active)
        .fold<int>(0, (sum, o) => sum + o.available);
    final incoming = overview.orders
        .where(
          (o) => [
            'requested',
            'accepted',
            'ready',
            'out_for_delivery',
          ].contains(o.status),
        )
        .length;
    return Column(
      children: [
        if (widget.busy) const LinearProgressIndicator(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: widget.onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'أهلاً، ${overview.account.name}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Text('أدر وجباتك وطلبات عملائك من مكان واحد'),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final stat in [
                      ('وجبات نشطة', active),
                      ('حصص متاحة', stock),
                      ('طلبات جارية', incoming),
                    ])
                      Container(
                        width: 145,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xffedf5e8),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${stat.$2}',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(stat.$1),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                if (tab == 0) ...[
                  FilledButton.icon(
                    onPressed: widget.busy ? null : () => widget.onEdit(null),
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة وجبة'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final f in [
                        ('all', 'الكل'),
                        ('active', 'نشطة'),
                        ('paused', 'متوقفة'),
                        ('expired', 'منتهية'),
                      ])
                        ChoiceChip(
                          label: Text(f.$2),
                          selected: filter == f.$1,
                          onSelected: (_) => setState(() => filter = f.$1),
                        ),
                    ],
                  ),
                  if (overview.offers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'لم تضف وجبات بعد. انشر أول وجبة لتظهر للعملاء.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final offer in overview.offers.where(
                    (o) =>
                        filter == 'all' ||
                        filter == 'active' && o.active ||
                        filter == 'paused' && o.status == 'paused' ||
                        filter == 'expired' && o.expired,
                  ))
                    Card(
                      margin: const EdgeInsets.only(top: 12),
                      clipBehavior: Clip.antiAlias,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (offer.photo?.isNotEmpty == true)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.memory(
                                  offer.photo!,
                                  height: 140,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const Icon(Icons.restaurant),
                                ),
                              ),
                            Text(
                              offer.draft.title,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              offer.expired
                                  ? 'منتهية الصلاحية'
                                  : labels[offer.status] ?? offer.status,
                            ),
                            Text(
                              'المتاح ${offer.available} من ${offer.draft.portions} · ${offer.draft.donation ? 'تبرع مجاني' : '${(offer.draft.priceMinor / 100).toStringAsFixed(2)} ج.م'}',
                            ),
                            Wrap(
                              spacing: 12,
                              children: [
                                TextButton.icon(
                                  onPressed: widget.busy
                                      ? null
                                      : () => widget.onEdit(offer),
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('تعديل'),
                                ),
                                if (offer.canToggle)
                                  TextButton.icon(
                                    onPressed:
                                        widget.busy ||
                                            offer.expired &&
                                                offer.status == 'paused'
                                        ? null
                                        : () => widget.onToggle(
                                            offer,
                                            offer.status != 'published',
                                          ),
                                    icon: Icon(
                                      offer.status == 'published'
                                          ? Icons.pause
                                          : Icons.play_arrow,
                                    ),
                                    label: Text(
                                      offer.status == 'published'
                                          ? 'إيقاف مؤقت'
                                          : 'إعادة النشر',
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ] else ...[
                  if (overview.orders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'لا توجد طلبات حتى الآن',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final order in overview.orders.reversed)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            Text(
                              '${order.quantity} وجبات · ${order.total} ج.م',
                            ),
                            Text(labels[order.status] ?? order.status),
                            Text(
                              'الكمية: ${order.quantity} · الإجمالي: ${order.total} ج.م',
                            ),
                            Text(
                              order.fulfillment == 'delivery'
                                  ? 'توصيل: ${order.address}'
                                  : 'استلام من الفرع',
                            ),
                            if (order.customerName.isNotEmpty)
                              Text('العميل: ${order.customerName}'),
                            if (order.customerPhone.isNotEmpty)
                              SelectableText(
                                'هاتف العميل: ${order.customerPhone}',
                              ),
                            Text(
                              order.paymentStatus == 'paid'
                                  ? 'تم الدفع'
                                  : order.paymentStatus == 'not_required'
                                  ? 'تبرع مجاني'
                                  : 'يُحصّل نقداً عند التسليم',
                            ),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final action in order.providerActions)
                                  TextButton(
                                    onPressed: widget.busy
                                        ? null
                                        : () async {
                                            final confirmed =
                                                await showDialog<bool>(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    title: Text(
                                                      actions[action]!,
                                                    ),
                                                    content: Text(
                                                      'تأكيد الإجراء للطلب ${order.title}؟',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              ctx,
                                                              false,
                                                            ),
                                                        child: const Text(
                                                          'رجوع',
                                                        ),
                                                      ),
                                                      FilledButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              ctx,
                                                              true,
                                                            ),
                                                        child: const Text(
                                                          'تأكيد',
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                            if (confirmed == true) {
                                              widget.onTransition(
                                                order,
                                                action,
                                              );
                                            }
                                          },
                                    child: Text(actions[action]!),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (value) => setState(() => tab = value),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.restaurant_menu),
              label: 'وجباتي',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              label: 'الطلبات',
            ),
          ],
        ),
      ],
    );
  }
}
