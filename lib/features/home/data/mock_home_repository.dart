import '../domain/home_catalog.dart';

class MockHomeRepository implements HomeRepository {
  const MockHomeRepository();
  static const tahrir = NearbyRestaurant('كشري التحرير', '1.2 كم', 'tahrir');
  static const simonds = NearbyRestaurant('سيموندس 1898', '650 م', 'simonds');
  static const oasis = NearbyRestaurant('واحة المشويات', '800 م', 'oasis');
  static const fresh = NearbyRestaurant('فريش بيكري', '1.5 كم', 'fresh');
  @override
  Future<HomeCatalog> load() async => const HomeCatalog(
    [tahrir, simonds, oasis, fresh],
    [
      HomeMeal(
        id: 'koshary',
        title: 'وجبة كشري عائلي فاخرة مع دقة وصلصة',
        restaurant: tahrir,
        category: MealCategory.egyptian,
        photo: 'koshary',
        price: 40,
        originalPrice: 80,
        stock: 3,
        pickup: 'اليوم من 8:00 إلى 10:00 م',
      ),
      HomeMeal(
        id: 'chicken',
        title: 'نصف فرخة مشوية على الفحم مع أرز وسلطة خضراء',
        restaurant: oasis,
        category: MealCategory.grill,
        photo: 'chicken',
        price: 70,
        originalPrice: 140,
        stock: 2,
        pickup: 'الليلة من 9:00 م حتى الإغلاق',
      ),
      HomeMeal(
        id: 'pastries',
        title: 'صندوق مخبوزات طازجة (كرواسون ومعجنات فرنسية)',
        restaurant: simonds,
        category: MealCategory.bakery,
        photo: 'bakery',
        price: 60,
        originalPrice: 120,
        stock: 4,
        pickup: 'اليوم من 7:30 إلى 9:30 م',
      ),
    ],
  );
}
