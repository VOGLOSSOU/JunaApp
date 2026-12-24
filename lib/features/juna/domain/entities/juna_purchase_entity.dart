import 'juna_offer_entity.dart';

class JunaPurchaseItemSnapshotEntity {
  final String mealId;
  final String providerId;
  final String providerName;
  final String name;
  final String? description;
  final String? imageUrl;
  final List<JunaIncludedItemEntity> includedItems;
  final double priceAtCheckout;
  // Calculé côté serveur à chaque lecture (jamais figé) : disponibilité
  // actuelle du plat, indépendante des droits déjà achetés sur ce pass.
  final bool available;

  const JunaPurchaseItemSnapshotEntity({
    required this.mealId,
    required this.providerId,
    required this.providerName,
    required this.name,
    this.description,
    this.imageUrl,
    this.includedItems = const [],
    required this.priceAtCheckout,
    required this.available,
  });
}

class JunaPurchaseEntity {
  final String id;
  final String offerId;
  final String checkoutId;
  final int mealsTotal;
  final int mealsRemaining;
  final DateTime purchasedAt;
  final DateTime expiresAt;
  final String? offerNameSnapshot;
  final String? mealTypeSnapshot;
  final List<JunaPurchaseItemSnapshotEntity> itemsSnapshot;

  const JunaPurchaseEntity({
    required this.id,
    required this.offerId,
    required this.checkoutId,
    required this.mealsTotal,
    required this.mealsRemaining,
    required this.purchasedAt,
    required this.expiresAt,
    this.offerNameSnapshot,
    this.mealTypeSnapshot,
    this.itemsSnapshot = const [],
  });

  bool get isExpired => expiresAt.isBefore(DateTime.now());
  bool get isExhausted => mealsRemaining <= 0;
  bool get canOrder => !isExpired && !isExhausted;
  int get daysLeft =>
      expiresAt.difference(DateTime.now()).inHours ~/ 24 +
      (expiresAt.difference(DateTime.now()).inHours % 24 > 0 ? 1 : 0);

  /// Restaurants de ce pass, sans doublon, dans l'ordre d'apparition.
  List<String> get providerIds {
    final seen = <String>{};
    for (final item in itemsSnapshot) {
      seen.add(item.providerId);
    }
    return seen.toList();
  }
}

class JunaCheckoutResultEntity {
  final String checkoutId;
  final String paymentId;
  final String? reference;
  final String status; // PENDING | PROCESSING | SUCCESS | FAILED | REFUNDED
  final String? purchaseId;
  final String message;

  const JunaCheckoutResultEntity({
    required this.checkoutId,
    required this.paymentId,
    this.reference,
    required this.status,
    this.purchaseId,
    required this.message,
  });
}
