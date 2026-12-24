import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/storage/cache_service.dart';
import '../../../../core/utils/enums.dart';
import '../../domain/entities/juna_offer_entity.dart';
import '../../domain/entities/juna_order_entity.dart';
import '../../domain/entities/juna_purchase_entity.dart';

final junaRepositoryProvider = Provider<JunaRepository>((ref) {
  return JunaRepository(
    dio: ref.read(dioProvider),
    cacheService: ref.read(cacheServiceProvider),
  );
});

class JunaRepository {
  final Dio _dio;
  final CacheService _cacheService;

  JunaRepository({required Dio dio, required CacheService cacheService})
      : _dio = dio,
        _cacheService = cacheService;

  // ── Offres (catalogue public) ─────────────────────────────────────────────

  Future<List<JunaOfferEntity>> getOffers() async {
    try {
      final response = await _dio.get(ApiEndpoints.junaOffers);
      final data = response.data['data'] as List;
      return data
          .map((e) => _parseOffer(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  Future<JunaOfferEntity> getOfferById(String id,
      {bool forceRefresh = false}) async {
    final cacheKey = 'juna_offer_$id';
    if (!forceRefresh) {
      final cached =
          await _cacheService.get(cacheKey, maxAge: const Duration(minutes: 30));
      if (cached != null) {
        try {
          return _parseOffer(cached as Map<String, dynamic>);
        } catch (_) {}
      }
    }
    try {
      final response = await _dio.get(ApiEndpoints.junaOfferById(id));
      final json = response.data['data'] as Map<String, dynamic>;
      await _cacheService.save(cacheKey, json);
      return _parseOffer(json);
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  // ── Achat d'un pass ───────────────────────────────────────────────────────

  Future<JunaCheckoutResultEntity> purchaseOffer({
    required String offerId,
    required String clientRequestId,
    required String phoneNumber,
    required String provider,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.junaOfferPurchase(offerId),
        options: Options(receiveTimeout: const Duration(seconds: 90)),
        data: {
          'clientRequestId': clientRequestId,
          'phoneNumber': phoneNumber,
          'provider': provider,
        },
      );
      return _parseCheckoutResult(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  Future<JunaCheckoutResultEntity> getCheckoutStatus(String checkoutId) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.junaCheckoutStatus(checkoutId),
        options: Options(receiveTimeout: const Duration(seconds: 45)),
      );
      return _parseCheckoutResult(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  // ── Mes pass ──────────────────────────────────────────────────────────────

  Future<List<JunaPurchaseEntity>> getMyPurchases() async {
    try {
      final response = await _dio.get(ApiEndpoints.myJunaPurchases);
      final data = response.data['data'] as List;
      return data
          .map((e) => _parsePurchase(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  // Le solde et la disponibilité des plats changent à chaque commande :
  // jamais de cache ici, toujours la donnée la plus fraîche.
  Future<JunaPurchaseEntity> getPurchaseById(String id) async {
    try {
      final response = await _dio.get(ApiEndpoints.junaPurchaseById(id));
      return _parsePurchase(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  // ── Commandes Juna ────────────────────────────────────────────────────────

  Future<JunaOrderEntity> createOrder({
    required String clientRequestId,
    required String junaPurchaseId,
    required String mealId,
    int quantity = 1,
    required DeliveryMethod deliveryMethod,
    String? deliveryAddress,
    String? deliveryCity,
    String? pickupLocation,
  }) async {
    try {
      final body = <String, dynamic>{
        'clientRequestId': clientRequestId,
        'junaPurchaseId': junaPurchaseId,
        'mealId': mealId,
        'quantity': quantity,
        'deliveryMethod': deliveryMethod == DeliveryMethod.delivery
            ? 'DELIVERY'
            : 'PICKUP',
      };
      if (deliveryAddress != null) body['deliveryAddress'] = deliveryAddress;
      if (deliveryCity != null) body['deliveryCity'] = deliveryCity;
      if (pickupLocation != null) body['pickupLocation'] = pickupLocation;

      final response = await _dio.post(ApiEndpoints.junaOrders, data: body);
      return _parseOrder(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  Future<List<JunaOrderEntity>> getMyOrders() async {
    try {
      final response = await _dio.get(ApiEndpoints.myJunaOrders);
      final data = response.data['data'] as List;
      return data.map((e) => _parseOrder(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  Future<JunaOrderEntity> getOrderById(String id) async {
    try {
      final response = await _dio.get(ApiEndpoints.junaOrderById(id));
      return _parseOrder(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  Future<JunaOrderEntity> confirmOrderReceived(String id) async {
    try {
      final response =
          await _dio.post(ApiEndpoints.confirmJunaOrderReceived(id));
      return _parseOrder(response.data['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  // Annulation libre avant acceptation : réutilise la route générique
  // DELETE /orders/:id (orderService.cancel), partagée avec les abonnements -
  // elle restitue déjà le crédit au pass Juna côté serveur.
  Future<void> cancelOrder(String id) async {
    try {
      await _dio.delete(ApiEndpoints.orderById(id));
    } on DioException catch (e) {
      throw extractException(e);
    }
  }

  // ── Parsing ───────────────────────────────────────────────────────────────

  static String _str(dynamic v, [String fallback = '']) {
    if (v == null) return fallback;
    if (v is String) return v;
    return v.toString();
  }

  static List<JunaIncludedItemEntity> _parseIncludedItems(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) {
      final item = e as Map<String, dynamic>;
      return JunaIncludedItemEntity(
        label: _str(item['label']),
        quantity: (item['quantity'] as num?)?.toInt(),
      );
    }).toList();
  }

  static JunaOfferProviderEntity _parseOfferProvider(Map<String, dynamic> json) {
    return JunaOfferProviderEntity(
      id: _str(json['id']),
      businessName: _str(json['businessName']),
      logo: json['logo'] as String?,
      status: _str(json['status'], 'APPROVED'),
      acceptsDelivery: json['acceptsDelivery'] as bool? ?? false,
      acceptsPickup: json['acceptsPickup'] as bool? ?? false,
    );
  }

  static JunaOfferMealEntity _parseOfferMeal(Map<String, dynamic> json) {
    return JunaOfferMealEntity(
      id: _str(json['id']),
      name: _str(json['name']),
      description: json['description'] as String?,
      price: (json['price'] as num?)?.toDouble(),
      imageUrl: json['imageUrl'] as String?,
      mealType: _str(json['mealType'], 'LUNCH'),
      isActive: json['isActive'] as bool? ?? true,
      includedItems: _parseIncludedItems(json['includedItems']),
      provider: _parseOfferProvider(
          (json['provider'] as Map?)?.cast<String, dynamic>() ?? const {}),
    );
  }

  static JunaOfferEntity _parseOffer(Map<String, dynamic> json) {
    final items = (json['items'] as List? ?? []).map((e) {
      final item = e as Map<String, dynamic>;
      return JunaOfferItemEntity(
        id: _str(item['id']),
        mealId: _str(item['mealId']),
        meal: _parseOfferMeal(
            (item['meal'] as Map?)?.cast<String, dynamic>() ?? const {}),
      );
    }).toList();

    return JunaOfferEntity(
      id: _str(json['id']),
      name: _str(json['name']),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      mealsIncluded: (json['mealsIncluded'] as num?)?.toInt() ?? 0,
      mealType: _str(json['mealType'], 'LUNCH'),
      validityDays: (json['validityDays'] as num?)?.toInt() ?? 0,
      bonusMeals: (json['bonusMeals'] as num?)?.toInt() ?? 0,
      promoLabel: json['promoLabel'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      items: items,
    );
  }

  static JunaPurchaseItemSnapshotEntity _parsePurchaseItem(
      Map<String, dynamic> json) {
    return JunaPurchaseItemSnapshotEntity(
      mealId: _str(json['mealId']),
      providerId: _str(json['providerId']),
      providerName: _str(json['providerName']),
      name: _str(json['name']),
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      includedItems: _parseIncludedItems(json['includedItems']),
      priceAtCheckout: (json['priceAtCheckout'] as num?)?.toDouble() ?? 0,
      available: json['available'] as bool? ?? false,
    );
  }

  static JunaPurchaseEntity _parsePurchase(Map<String, dynamic> json) {
    final checkout =
        (json['checkout'] as Map?)?.cast<String, dynamic>() ?? const {};
    final itemsSnapshot = (checkout['itemsSnapshot'] as List? ?? [])
        .map((e) => _parsePurchaseItem(e as Map<String, dynamic>))
        .toList();
    return JunaPurchaseEntity(
      id: _str(json['id']),
      offerId: _str(json['offerId']),
      checkoutId: _str(json['checkoutId']),
      mealsTotal: (json['mealsTotal'] as num?)?.toInt() ?? 0,
      mealsRemaining: (json['mealsRemaining'] as num?)?.toInt() ?? 0,
      purchasedAt:
          DateTime.tryParse(_str(json['purchasedAt'])) ?? DateTime.now(),
      expiresAt: DateTime.tryParse(_str(json['expiresAt'])) ?? DateTime.now(),
      offerNameSnapshot: checkout['offerNameSnapshot'] as String?,
      mealTypeSnapshot: checkout['mealTypeSnapshot'] as String?,
      itemsSnapshot: itemsSnapshot,
    );
  }

  static JunaCheckoutResultEntity _parseCheckoutResult(
      Map<String, dynamic> json) {
    return JunaCheckoutResultEntity(
      checkoutId: _str(json['checkoutId']),
      paymentId: _str(json['paymentId']),
      reference: json['reference'] as String?,
      status: _str(json['status'], 'PROCESSING'),
      purchaseId: json['purchaseId'] as String?,
      message: _str(json['message']),
    );
  }

  static OrderStatus _parseOrderStatus(String status) {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return OrderStatus.confirmed;
      case 'ACTIVE':
        return OrderStatus.active;
      case 'ACCEPTED':
        return OrderStatus.accepted;
      case 'COMPLETED':
        return OrderStatus.completed;
      case 'CANCELLED':
        return OrderStatus.cancelled;
      case 'PENDING':
      default:
        return OrderStatus.pending;
    }
  }

  static DeliveryMethod _parseDeliveryMethod(String method) {
    return method.toUpperCase() == 'PICKUP'
        ? DeliveryMethod.pickup
        : DeliveryMethod.delivery;
  }

  static JunaOrderEntity _parseOrder(Map<String, dynamic> json) {
    final content =
        (json['mealContentSnapshot'] as Map?)?.cast<String, dynamic>();
    return JunaOrderEntity(
      id: _str(json['id']),
      orderNumber: _str(json['orderNumber']),
      junaPurchaseId: _str(json['junaPurchaseId']),
      mealId: json['mealId'] as String?,
      mealNameSnapshot: json['mealNameSnapshot'] as String?,
      providerIdSnapshot: json['junaProviderIdSnapshot'] as String?,
      providerNameSnapshot: json['junaProviderNameSnapshot'] as String?,
      mealDescriptionSnapshot: content?['description'] as String?,
      mealImageSnapshot: content?['imageUrl'] as String?,
      includedItemsSnapshot: _parseIncludedItems(content?['includedItems']),
      mealUnitPriceSnapshot: (json['mealUnitPriceSnapshot'] as num?)?.toDouble(),
      quantity: (json['junaQuantity'] as num?)?.toInt() ?? 1,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      providerAmount: (json['providerAmount'] as num?)?.toDouble() ?? 0,
      status: _parseOrderStatus(_str(json['status'], 'PENDING')),
      deliveryMethod: _parseDeliveryMethod(_str(json['deliveryMethod'], 'DELIVERY')),
      deliveryAddress: json['deliveryAddress'] as String?,
      deliveryCity: json['deliveryCity'] as String?,
      pickupLocation: json['pickupLocation'] as String?,
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.tryParse(_str(json['acceptedAt']))
          : null,
      cancelledAt: json['cancelledAt'] != null
          ? DateTime.tryParse(_str(json['cancelledAt']))
          : null,
      cancellationReason: json['cancellationReason'] as String?,
      autoConfirmAt: json['autoConfirmAt'] != null
          ? DateTime.tryParse(_str(json['autoConfirmAt']))
          : null,
      receivedConfirmedAt: json['receivedConfirmedAt'] != null
          ? DateTime.tryParse(_str(json['receivedConfirmedAt']))
          : null,
      receivedConfirmedBy: json['receivedConfirmedBy'] as String?,
      autoConfirmBlockedAt: json['junaAutoConfirmBlockedAt'] != null
          ? DateTime.tryParse(_str(json['junaAutoConfirmBlockedAt']))
          : null,
      createdAt: DateTime.tryParse(_str(json['createdAt'])) ?? DateTime.now(),
    );
  }
}
