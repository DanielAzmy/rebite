import 'dart:typed_data';

class NearbyRestaurant {
  const NearbyRestaurant(this.name, this.distance, this.image);
  final String name, distance, image;
}

enum MealCategory {
  all('الكل'),
  grill('مشويات'),
  egyptian('كشري ومصري'),
  bakery('مخبوزات وحلويات');

  const MealCategory(this.label);
  final String label;
}

class HomeMeal {
  const HomeMeal({
    required this.id,
    required this.title,
    required this.restaurant,
    required this.category,
    required this.photo,
    required this.price,
    required this.originalPrice,
    required this.stock,
    required this.pickup,
    this.fulfillment = const ['pickup'],
    this.donation = false,
    this.available = true,
    this.imageBytes,
  });
  final Uint8List? imageBytes;
  final String id, title, photo, pickup;
  final NearbyRestaurant restaurant;
  final MealCategory category;
  final num price, originalPrice;
  final int stock;
  final List<String> fulfillment;
  final bool donation, available;
}

class HomeCatalog {
  const HomeCatalog(this.restaurants, this.meals);
  final List<NearbyRestaurant> restaurants;
  final List<HomeMeal> meals;
}

abstract interface class HomeRepository {
  Future<HomeCatalog> load();
}
