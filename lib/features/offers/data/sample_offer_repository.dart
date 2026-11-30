import '../domain/meal_offer.dart';
import '../domain/offer_repository.dart';

class SampleOfferRepository implements OfferRepository {
  const SampleOfferRepository();

  @override
  Future<List<MealOffer>> fetchOffers() async => const [
    MealOffer(
      meal: 'أرز بالخضروات',
      provider: 'مطبخ الدار',
      portions: 18,
      type: OfferType.donation,
    ),
    MealOffer(
      meal: 'فطائر مشكلة',
      provider: 'مخبز الحي',
      portions: 12,
      type: OfferType.discounted,
    ),
    MealOffer(
      meal: 'شوربة عدس',
      provider: 'مطعم الريحان',
      portions: 20,
      type: OfferType.donation,
    ),
  ];
}
