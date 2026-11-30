import 'package:flutter/material.dart';

import '../domain/meal_offer.dart';
import '../domain/offer_repository.dart';
import 'offers_view_model.dart';

const _labels = {
  null: 'الكل',
  OfferType.donation: 'تبرعات مجانية',
  OfferType.discounted: 'وجبات مخفضة',
};

class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key, required this.repository});
  final OfferRepository repository;

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  late OffersViewModel model = OffersViewModel(widget.repository);

  @override
  void didUpdateWidget(OffersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      model.dispose();
      model = OffersViewModel(widget.repository);
    }
  }

  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('ReBite'), centerTitle: false),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListenableBuilder(
              listenable: model,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'الوجبات المتاحة',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text('عرض تجريبي ببيانات توضيحية'),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final entry in _labels.entries)
                        ChoiceChip(
                          label: Text(entry.value),
                          selected: model.filter == entry.key,
                          onSelected: (_) => model.selectFilter(entry.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<List<MealOffer>>(
                    future: model.offers,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Column(
                          children: [
                            const Text('تعذر تحميل الوجبات'),
                            TextButton(
                              onPressed: model.reload,
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        );
                      }
                      final items = model.visibleOffers(snapshot.requireData);
                      if (items.isEmpty) {
                        return const Text('لا توجد وجبات متاحة');
                      }
                      return Column(
                        children: [
                          for (final offer in items) _OfferCard(offer: offer),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});
  final MealOffer offer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.filled(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              child: Icon(
                offer.type == OfferType.donation
                    ? Icons.volunteer_activism_outlined
                    : Icons.restaurant_outlined,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(offer.meal, style: theme.textTheme.titleLarge),
                  Text('${offer.provider} · ${offer.portions} حصة'),
                  Text(
                    _labels[offer.type]!,
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
