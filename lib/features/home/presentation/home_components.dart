import 'package:flutter/material.dart';
import '../../../app/brand.dart';
import '../domain/home_catalog.dart';

class HomePhoto extends StatelessWidget {
  const HomePhoto(this.name, {super.key, this.radius = 25});
  final String name;
  final double radius;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundImage: name.isEmpty ? null : AssetImage('assets/home/$name.jpg'),
    child: name.isEmpty ? const Icon(Icons.restaurant) : null,
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        if (action != null) TextButton(onPressed: onTap, child: Text(action!)),
      ],
    ),
  );
}

class HealthBanner extends StatelessWidget {
  const HealthBanner({super.key, required this.onOpen});
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(
        colors: [Color(0xff20452f), Color(0xff406b46)],
      ),
    ),
    padding: const EdgeInsets.all(16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'برنامج الصحة الوقائية',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const Text(
                'حدد أكلك المناسب لصحتك 🌿',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const Text(
                'وجبات مخصصة لمرضى السكر والقلب بنصف السعر ومطبوخة بعناية',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(backgroundColor: Colors.white),
                onPressed: onOpen,
                child: const Text('ابدأ الآن ←'),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const HomePhoto('health', radius: 36),
      ],
    ),
  );
}

class RestaurantTile extends StatelessWidget {
  const RestaurantTile(this.restaurant, {super.key, required this.onTap});
  final NearbyRestaurant restaurant;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 10),
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        side: const BorderSide(color: Color(0xffe5e6e2)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onTap,
      child: Column(
        children: [
          HomePhoto(restaurant.image),
          Text(
            restaurant.name,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(restaurant.distance, style: const TextStyle(fontSize: 12)),
        ],
      ),
    ),
  );
}

class MealTile extends StatelessWidget {
  const MealTile({
    super.key,
    required this.meal,
    required this.saved,
    required this.left,
    required this.onOpen,
    required this.onSave,
  });
  final HomeMeal meal;
  final bool saved;
  final int left;
  final VoidCallback onOpen, onSave;
  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: const EdgeInsets.only(bottom: 14),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            if (meal.imageBytes?.isNotEmpty == true)
              Image.memory(
                meal.imageBytes!,
                height: 164,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const SizedBox(height: 164, child: Icon(Icons.restaurant)),
              )
            else if (meal.photo.isEmpty)
              const SizedBox(
                height: 164,
                child: Center(child: Icon(Icons.restaurant, size: 64)),
              )
            else
              Image.asset(
                'assets/home/${meal.photo}.jpg',
                height: 164,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _Tag(
                    meal.donation ? 'تبرع' : 'وجبة مخفضة',
                    const Color(0xffcc893c),
                  ),
                  _Tag('متبقي $left وجبات', Colors.black54),
                ],
              ),
            ),
            Positioned(
              left: 10,
              bottom: 8,
              child: _Tag(meal.restaurant.distance, Colors.black54),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      meal.restaurant.name,
                      style: const TextStyle(
                        color: brandGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: saved ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
                    icon: Icon(
                      saved ? Icons.favorite : Icons.favorite_border,
                      color: brandGreen,
                    ),
                    onPressed: onSave,
                  ),
                ],
              ),
              Text(
                meal.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'ميعاد الاستلام: ${meal.pickup}',
                style: const TextStyle(fontSize: 13),
              ),
              const Divider(),
              Row(
                children: [
                  Text(
                    '${meal.price} ج.م',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: brandGreen,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (meal.originalPrice > meal.price)
                    Text(
                      '${meal.originalPrice} ج.م',
                      style: const TextStyle(
                        decoration: TextDecoration.lineThrough,
                        color: Colors.grey,
                      ),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: left == 0 ? null : onOpen,
                    child: Text(left == 0 ? 'نفدت الوجبة' : 'حجز الوجبة'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, this.color);
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    ),
  );
}
