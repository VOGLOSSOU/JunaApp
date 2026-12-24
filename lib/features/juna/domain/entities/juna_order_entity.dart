import '../../../../core/utils/enums.dart';
import 'juna_offer_entity.dart';

class JunaOrderEntity {
  final String id;
  final String orderNumber;
  final String junaPurchaseId;
  final String? mealId;
  final String? mealNameSnapshot;
  final String? providerIdSnapshot;
  final String? providerNameSnapshot;
  final String? mealDescriptionSnapshot;
  final String? mealImageSnapshot;
  final List<JunaIncludedItemEntity> includedItemsSnapshot;
  final double? mealUnitPriceSnapshot;
  final int quantity;
  final double amount;
  final double providerAmount;
  final OrderStatus status;
  final DeliveryMethod deliveryMethod;
  final String? deliveryAddress;
  final String? deliveryCity;
  final String? pickupLocation;
  final DateTime? acceptedAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final DateTime? autoConfirmAt;
  final DateTime? receivedConfirmedAt;
  // 'CLIENT' | 'AUTOMATIC' | 'SUPPORT'
  final String? receivedConfirmedBy;
  final DateTime? autoConfirmBlockedAt;
  final DateTime createdAt;

  const JunaOrderEntity({
    required this.id,
    required this.orderNumber,
    required this.junaPurchaseId,
    this.mealId,
    this.mealNameSnapshot,
    this.providerIdSnapshot,
    this.providerNameSnapshot,
    this.mealDescriptionSnapshot,
    this.mealImageSnapshot,
    this.includedItemsSnapshot = const [],
    this.mealUnitPriceSnapshot,
    this.quantity = 1,
    required this.amount,
    required this.providerAmount,
    required this.status,
    required this.deliveryMethod,
    this.deliveryAddress,
    this.deliveryCity,
    this.pickupLocation,
    this.acceptedAt,
    this.cancelledAt,
    this.cancellationReason,
    this.autoConfirmAt,
    this.receivedConfirmedAt,
    this.receivedConfirmedBy,
    this.autoConfirmBlockedAt,
    required this.createdAt,
  });

  bool get canCancel => status == OrderStatus.pending;
  bool get canConfirmReceived =>
      status == OrderStatus.accepted && receivedConfirmedAt == null;
}

/// Formulations spécifiques à Le Juna — distinctes de [OrderStatusLabel],
/// qui s'adresse aux commandes d'abonnement.
extension JunaOrderStatusLabel on OrderStatus {
  String get junaLabel {
    switch (this) {
      case OrderStatus.pending:
        return 'En attente du restaurant';
      case OrderStatus.confirmed:
        return 'Confirmée';
      case OrderStatus.active:
        return 'Active';
      case OrderStatus.accepted:
        return 'Acceptée, en préparation';
      case OrderStatus.completed:
        return 'Reçue';
      case OrderStatus.cancelled:
        return 'Annulée';
    }
  }
}
