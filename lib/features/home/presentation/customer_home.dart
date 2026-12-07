import '../../../app/app_dependencies.dart';
import '../../profile/presentation/profile_screen.dart';
import 'package:flutter/material.dart';
import '../../../app/brand.dart';
import '../../../shared/presentation/entrance_motion.dart';
import '../../auth/presentation/login_screen.dart';
import '../domain/home_catalog.dart';
import 'home_components.dart';
import '../domain/customer_repository.dart';
import 'home_view_model.dart';

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key, required this.repository});
  final HomeRepository repository;
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  late Future<HomeCatalog> catalog = load();
  late final HomeViewModel? live = widget.repository is CustomerRepository
      ? (HomeViewModel(widget.repository as CustomerRepository)
          ..addListener(changed))
      : null;
  bool get busy => live?.busy ?? false;
  void changed() {
    if (mounted) setState(() {});
  }

  Future<HomeCatalog> load() async {
    final data = await widget.repository.load();
    if (live != null) {
      saved
        ..clear()
        ..addAll(live!.favorites);
    }
    return data;
  }

  void reload() {
    setState(() => catalog = load());
  }

  Future<void> perform(Future<void> Function() action) async {
    if (live == null || busy) return;
    final success = await live!.perform(action);
    if (!mounted) return;
    if (success == true) {
      reload();
    } else if (live!.error != null) {
      message(live!.error!);
    }
  }

  Future<void> logout() async {
    await live?.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  int tab = 0;
  final search = TextEditingController();
  final saved = <String>{};
  final reserved = <String, int>{};
  MealCategory category = MealCategory.all;
  NearbyRestaurant? restaurant;
  @override
  void dispose() {
    live?.dispose();
    search.dispose();
    super.dispose();
  }

  void resetFilters() {
    category = MealCategory.all;
    restaurant = null;
    search.clear();
  }

  void chooseTab(int value) => setState(() {
    tab = value;
    if (value == 0) resetFilters();
  });
  Future<void> details(HomeMeal meal) async {
    final left = meal.stock - (reserved[meal.id] ?? 0);
    int quantity = 1;
    String fulfillment = meal.fulfillment.contains('pickup')
        ? 'pickup'
        : 'delivery';
    String address = '';
    final confirm = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (meal.imageBytes?.isNotEmpty == true)
                  Image.memory(
                    meal.imageBytes!,
                    height: 164,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 164,
                      child: Icon(Icons.restaurant),
                    ),
                  )
                else if (meal.photo.isEmpty)
                  const Icon(Icons.restaurant, size: 80)
                else
                  Image.asset(
                    'assets/home/${meal.photo}.jpg',
                    height: 150,
                    fit: BoxFit.cover,
                  ),
                Text(meal.title, style: Theme.of(ctx).textTheme.titleLarge),
                Text(meal.restaurant.name),
                Text('عنوان الاستلام: ${meal.pickup}'),
                Row(
                  children: [
                    const Text('الكمية'),
                    IconButton(
                      onPressed: quantity > 1
                          ? () => update(() => quantity--)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Text('$quantity'),
                    IconButton(
                      onPressed: quantity < left
                          ? () => update(() => quantity++)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                DropdownButtonFormField<String>(
                  initialValue: fulfillment,
                  items: [
                    for (final method in meal.fulfillment)
                      DropdownMenuItem(
                        value: method,
                        child: Text(
                          method == 'pickup'
                              ? 'استلام من مقدم الطعام'
                              : 'توصيل',
                        ),
                      ),
                  ],
                  onChanged: (v) => update(() => fulfillment = v!),
                ),
                if (fulfillment == 'delivery')
                  TextField(
                    onChanged: (v) => update(() => address = v),
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      labelText: 'عنوان التوصيل بالتفصيل',
                    ),
                  ),
                Text(
                  'الإجمالي: ${(meal.price * quantity).toStringAsFixed(2)} ج.م',
                ),
                Text(
                  live == null
                      ? 'حجز تجريبي على هذا الجهاز فقط'
                      : meal.donation
                      ? 'تبرع مجاني'
                      : 'الدفع نقداً عند الاستلام',
                ),
                FilledButton(
                  onPressed:
                      left <= 0 ||
                          !meal.available ||
                          (fulfillment == 'delivery' &&
                              address.trim().length < 5)
                      ? null
                      : () => Navigator.pop(ctx, true),
                  child: Text(
                    left == 0
                        ? 'نفدت الوجبة'
                        : live == null
                        ? 'تأكيد الحجز التجريبي'
                        : 'تأكيد الحجز',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirm == true && mounted) {
      if (live != null) {
        await perform(
          () => live!.reserve(
            meal,
            quantity: quantity,
            fulfillment: fulfillment,
            address: address,
          ),
        );
      } else {
        setState(
          () => reserved.update(
            meal.id,
            (v) => v + quantity,
            ifAbsent: () => quantity,
          ),
        );
      }
    }
  }

  void restaurantFilter(NearbyRestaurant r) => setState(() {
    resetFilters();
    restaurant = r;
    tab = 1;
  });
  Future<void> selectCategory() async {
    final value = await showModalBottomSheet<MealCategory>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final c in MealCategory.values)
              ListTile(
                title: Text(c.label),
                selected: c == category,
                onTap: () => Navigator.pop(ctx, c),
              ),
          ],
        ),
      ),
    );
    if (value != null && mounted) {
      setState(() {
        category = value;
        tab = 1;
      });
    }
  }

  Future<void> showRestaurants(HomeCatalog data) async {
    final r = await showModalBottomSheet<NearbyRestaurant>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final r in data.restaurants)
              ListTile(
                leading: HomePhoto(r.image),
                title: Text(r.name),
                trailing: Text(r.distance),
                onTap: () => Navigator.pop(ctx, r),
              ),
          ],
        ),
      ),
    );
    if (r != null && mounted) restaurantFilter(r);
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            children: [
              Expanded(
                child: FutureBuilder<HomeCatalog>(
                  future: catalog,
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${snap.error}', textAlign: TextAlign.center),
                            TextButton(
                              onPressed: reload,
                              child: const Text('إعادة المحاولة'),
                            ),
                            if (live != null)
                              TextButton(
                                onPressed: logout,
                                child: const Text('تسجيل الدخول مجدداً'),
                              ),
                          ],
                        ),
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final data = snap.requireData;
                    final query = search.text.trim();
                    final meals = data.meals
                        .where(
                          (m) => switch (tab) {
                            2 => saved.contains(m.id),
                            3 => reserved.containsKey(m.id),
                            _ =>
                              (live == null || m.available && m.stock > 0) &&
                                  (category == MealCategory.all ||
                                      category == m.category) &&
                                  (restaurant == null ||
                                      restaurant == m.restaurant) &&
                                  (m.title.contains(query) ||
                                      m.restaurant.name.contains(query)),
                          },
                        )
                        .toList();
                    final content = ListView(
                      key: ValueKey(tab),
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                      children: [
                        if (tab == 0) ...[
                          Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: Color(0xffedf7df),
                                child: Icon(
                                  Icons.location_on,
                                  color: brandGreen,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'موقع التوصيل أو الاستلام',
                                      style: TextStyle(fontSize: 11),
                                    ),
                                    Text(
                                      live?.account?.city ?? 'القاهرة، المعادي',
                                      style: TextStyle(
                                        color: brandGreen,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'الإشعارات',
                                onPressed: () => message(
                                  live == null || live!.notifications.isEmpty
                                      ? 'لا توجد إشعارات جديدة'
                                      : live!.notifications.join('\n'),
                                ),
                                icon: const Icon(Icons.notifications_none),
                              ),
                              IconButton(
                                tooltip: 'تصفية',
                                onPressed: selectCategory,
                                icon: const Icon(Icons.tune),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'أهلاً بك، ${live?.account?.name ?? 'كير'} 👋',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: brandGreen,
                                      ),
                                    ),
                                    Text(
                                      'أنقذ وجباتك المفضلة اليوم بأسعار مميزة ووفر الهدر',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              if (live != null &&
                                  AppScope.of(context).profile != null)
                                ProfileAvatar(
                                  key: ValueKey(catalog),
                                  repository: AppScope.of(context).profile!,
                                )
                              else
                                const CircleAvatar(child: Icon(Icons.person)),
                            ],
                          ),
                        ] else
                          Text(
                            ['', 'البحث', 'المفضلة', 'طلباتي', 'حسابي'][tab],
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        if (tab < 2) ...[
                          const SizedBox(height: 14),
                          TextField(
                            controller: search,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.search),
                              hintText: 'ابحث عن مطعم أو وجبة...',
                              suffixIcon: query.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(Icons.close),
                                      onPressed: () => setState(search.clear),
                                    ),
                            ),
                          ),
                          if (tab == 0 && live == null) ...[
                            const SizedBox(height: 20),
                            HealthBanner(
                              onOpen: () => showModalBottomSheet<void>(
                                context: context,
                                showDragHandle: true,
                                builder: (_) => const SafeArea(
                                  child: Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'تحديد الأكل المناسب',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'بيانات المكونات والتفضيلات الغذائية ستتوفر عند ربط قوائم المطاعم.',
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          SectionTitle(
                            'التصنيفات',
                            action: 'تصفح الكل',
                            onTap: selectCategory,
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final c in MealCategory.values)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: 8,
                                    ),
                                    child: ChoiceChip(
                                      label: Text(c.label),
                                      selected: category == c,
                                      onSelected: (_) =>
                                          setState(() => category = c),
                                      showCheckmark: false,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (tab == 0) ...[
                            SectionTitle(
                              live == null
                                  ? 'مطاعم مميزة بقربك'
                                  : 'مقدمو الطعام',
                              action: 'عرض المزيد',
                              onTap: () => showRestaurants(data),
                            ),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final r in data.restaurants)
                                    RestaurantTile(
                                      r,
                                      onTap: () => restaurantFilter(r),
                                    ),
                                ],
                              ),
                            ),
                          ],
                          if (restaurant != null)
                            Align(
                              alignment: Alignment.centerRight,
                              child: InputChip(
                                label: Text(restaurant!.name),
                                onDeleted: () =>
                                    setState(() => restaurant = null),
                              ),
                            ),
                          SectionTitle(
                            tab == 0 ? 'وجبات متبقية اليوم' : 'نتائج البحث',
                          ),
                        ],
                        if (busy) const LinearProgressIndicator(),
                        if (live != null && tab == 3) ...[
                          if (live!.orders.isEmpty)
                            const ListTile(title: Text('لا توجد طلبات بعد')),
                          for (final order in live!.orders)
                            ListTile(
                              title: Text(order.title),
                              subtitle: Text(
                                'الكمية ${order.quantity} · ${order.statusLabel} · ${order.total} ج.م',
                              ),
                              trailing:
                                  [
                                    'requested',
                                    'accepted',
                                  ].contains(order.status)
                                  ? TextButton(
                                      onPressed: busy
                                          ? null
                                          : () => perform(() async {
                                              await live!.cancel(order);
                                            }),
                                      child: const Text('إلغاء'),
                                    )
                                  : null,
                            ),
                        ] else if (tab < 4) ...[
                          if (meals.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Text(switch (tab) {
                                2 => 'لم تضف وجبات إلى المفضلة بعد',
                                3 => 'لا توجد حجوزات تجريبية بعد',
                                _ => 'لا توجد وجبات مطابقة',
                              }, textAlign: TextAlign.center),
                            ),
                          for (final meal in meals)
                            if (tab == 3)
                              ListTile(
                                leading: HomePhoto(meal.photo),
                                title: Text(meal.title),
                                subtitle: Text(
                                  'حجز تجريبي · الكمية ${reserved[meal.id]}',
                                ),
                              )
                            else
                              MealTile(
                                meal: meal,
                                saved: saved.contains(meal.id),
                                left: meal.stock - (reserved[meal.id] ?? 0),
                                onOpen: () {
                                  if (!busy) details(meal);
                                },
                                onSave: () {
                                  if (live != null) {
                                    perform(
                                      () => live!.favorite(
                                        meal,
                                        !saved.contains(meal.id),
                                      ),
                                    );
                                    return;
                                  }
                                  setState(() {
                                    if (!saved.remove(meal.id)) {
                                      saved.add(meal.id);
                                    }
                                  });
                                },
                              ),
                        ] else ...[
                          ListTile(
                            leading: const Icon(Icons.account_circle_outlined),
                            title: Text(live?.account?.name ?? 'حساب تجريبي'),
                            subtitle: Text(
                              live?.account?.email ?? 'بيانات محلية',
                            ),
                          ),
                          if (live != null &&
                              AppScope.of(context).profile != null)
                            OutlinedButton(
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => ProfileScreen(
                                      repository: AppScope.of(context).profile!,
                                    ),
                                  ),
                                );
                                if (mounted) reload();
                              },
                              child: const Text('تعديل الملف الشخصي'),
                            ),
                          if (live != null)
                            OutlinedButton(
                              onPressed: logout,
                              child: const Text('تسجيل الخروج'),
                            ),
                          if (live == null)
                            OutlinedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => const LoginScreen(),
                                ),
                              ),
                              child: const Text('فتح تسجيل الدخول'),
                            ),
                        ],
                      ],
                    );
                    if (live != null) {
                      return RefreshIndicator(
                        onRefresh: () async {
                          reload();
                          await catalog;
                        },
                        child: content,
                      );
                    }
                    if (tab != 0) return content;
                    return EntranceMotion(
                      duration: const Duration(milliseconds: 380),
                      rise: 14,
                      child: content,
                    );
                  },
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: NavigationBar(
                  height: 66,
                  backgroundColor: brandGreen,
                  indicatorColor: Colors.white24,
                  selectedIndex: tab,
                  onDestinationSelected: chooseTab,
                  labelTextStyle: const WidgetStatePropertyAll(
                    TextStyle(color: Colors.white, fontSize: 11),
                  ),
                  destinations: [
                    for (final item in const [
                      (Icons.home_outlined, 'الرئيسية'),
                      (Icons.search, 'البحث'),
                      (Icons.favorite_border, 'المفضلة'),
                      (Icons.shopping_cart_outlined, 'طلباتي'),
                      (Icons.person_outline, 'حسابي'),
                    ])
                      NavigationDestination(
                        icon: Icon(item.$1, color: Colors.white),
                        label: item.$2,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
