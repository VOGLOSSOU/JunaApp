/// Élément de composition d'un plat (ex. "Riz blanc" x1). Toujours inclus
/// dans le prix du plat, jamais un supplément payant séparé.
class JunaIncludedItemEntity {
  final String label;
  final int? quantity;
  const JunaIncludedItemEntity({required this.label, this.quantity});
}

class JunaOfferProviderEntity {
  final String id;
  final String businessName;
  final String? logo;
  final String status;
  final bool acceptsDelivery;
  final bool acceptsPickup;

  const JunaOfferProviderEntity({
    required this.id,
    required this.businessName,
    this.logo,
    required this.status,
    required this.acceptsDelivery,
    required this.acceptsPickup,
  });
}

class JunaOfferMealEntity {
  final String id;
  final String name;
  final String? description;
  final double? price;
  final String? imageUrl;
  final String mealType;
  final bool isActive;
  final List<JunaIncludedItemEntity> includedItems;
  final JunaOfferProviderEntity provider;

  const JunaOfferMealEntity({
    required this.id,
    required this.name,
    this.description,
    this.price,
    this.imageUrl,
    required this.mealType,
    required this.isActive,
    this.includedItems = const [],
    required this.provider,
  });
}

class JunaOfferItemEntity {
  final String id;
  final String mealId;
  final JunaOfferMealEntity meal;
  const JunaOfferItemEntity(
      {required this.id, required this.mealId, required this.meal});
}

class JunaOfferEntity {
  final String id;
  final String name;
  final double price;
  final int mealsIncluded;
  final String mealType; // LUNCH ou DINNER
  final int validityDays;
  final int bonusMeals;
  final String? promoLabel;
  final bool isActive;
  final List<JunaOfferItemEntity> items;

  const JunaOfferEntity({
    required this.id,
    required this.name,
    required this.price,
    required this.mealsIncluded,
    required this.mealType,
    required this.validityDays,
    this.bonusMeals = 0,
    this.promoLabel,
    required this.isActive,
    this.items = const [],
  });

  int get totalMeals => mealsIncluded + bonusMeals;

  /// Restaurants partenaires de ce pass, sans doublon.
  List<JunaOfferProviderEntity> get providers {
    final seen = <String>{};
    final result = <JunaOfferProviderEntity>[];
    for (final item in items) {
      if (seen.add(item.meal.provider.id)) result.add(item.meal.provider);
    }
    return result;
  }
}
