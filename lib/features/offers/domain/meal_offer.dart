enum OfferType { donation, discounted }

class MealOffer {
  const MealOffer({
    required this.meal,
    required this.provider,
    required this.portions,
    required this.type,
  });

  final String meal;
  final String provider;
  final int portions;
  final OfferType type;
}
