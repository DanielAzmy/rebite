import 'dart:typed_data';

class OfferChoice {
  const OfferChoice(this.id, this.label);
  final String id, label;
}

class OfferOptions {
  const OfferOptions(this.categories, this.cities);
  final List<OfferChoice> categories, cities;
}

class OfferPhoto {
  const OfferPhoto(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

class OfferDraft {
  const OfferDraft({
    required this.title,
    required this.description,
    required this.donation,
    required this.portions,
    required this.priceMinor,
    required this.category,
    required this.city,
    required this.preparedAt,
    required this.expiresAt,
    required this.address,
    this.photoId,
    this.fulfillment = const ['pickup'],
  });
  final String title, description, category, city, address;
  final bool donation;
  final int portions, priceMinor;
  final DateTime preparedAt, expiresAt;
  final String? photoId;
  final List<String> fulfillment;
}

class ProviderOffer {
  const ProviderOffer(
    this.id,
    this.status,
    this.available,
    this.draft, {
    this.photo,
  });
  final String id, status;
  final int available;
  final OfferDraft draft;
  final Uint8List? photo;
  bool get expired => !draft.expiresAt.isAfter(DateTime.now());
  bool get active => status == 'published' && !expired && available > 0;
  bool get canToggle => status == 'published' || status == 'paused';
  int get committed => draft.portions - available;
}
