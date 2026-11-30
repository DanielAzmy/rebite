import 'package:flutter/foundation.dart';

import '../domain/meal_offer.dart';
import '../domain/offer_repository.dart';

class OffersViewModel extends ChangeNotifier {
  OffersViewModel(this._repository) {
    offers = _repository.fetchOffers();
  }

  final OfferRepository _repository;
  late Future<List<MealOffer>> offers;
  OfferType? _filter;
  OfferType? get filter => _filter;

  Iterable<MealOffer> visibleOffers(List<MealOffer> items) =>
      items.where((offer) => _filter == null || offer.type == _filter);

  void selectFilter(OfferType? value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  void reload() {
    offers = _repository.fetchOffers();
    notifyListeners();
  }
}
