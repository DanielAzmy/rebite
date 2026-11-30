import 'meal_offer.dart';

abstract interface class OfferRepository {
  Future<List<MealOffer>> fetchOffers();
}
