import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/enums.dart';
import '../../../../core/widgets/juna_button.dart';
import '../../data/repositories/juna_repository.dart';
import '../../domain/entities/juna_purchase_entity.dart';
import '../controllers/juna_offer_detail_controller.dart';
import '../controllers/juna_orders_controller.dart';
import '../controllers/juna_purchases_controller.dart';

class JunaOrderFormScreen extends ConsumerStatefulWidget {
  final String purchaseId;
  final String mealId;
  const JunaOrderFormScreen(
      {super.key, required this.purchaseId, required this.mealId});

  @override
  ConsumerState<JunaOrderFormScreen> createState() =>
      _JunaOrderFormScreenState();
}

class _JunaOrderFormScreenState extends ConsumerState<JunaOrderFormScreen> {
  late final String _clientRequestId = const Uuid().v4();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _pickupCtrl = TextEditingController();
  DeliveryMethod _method = DeliveryMethod.delivery;
  int _quantity = 1;
  bool _submitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _pickupCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(JunaPurchaseItemSnapshotEntity item) async {
    if (_submitted) return;
    if (_method == DeliveryMethod.delivery && _addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Indiquez votre adresse de livraison')));
      return;
    }
    _submitted = true;
    setState(() => _submitting = true);
    try {
      final order = await ref.read(junaRepositoryProvider).createOrder(
            clientRequestId: _clientRequestId,
            junaPurchaseId: widget.purchaseId,
            mealId: widget.mealId,
            quantity: _quantity,
            deliveryMethod: _method,
            deliveryAddress:
                _method == DeliveryMethod.delivery ? _addressCtrl.text.trim() : null,
            deliveryCity:
                _method == DeliveryMethod.delivery && _cityCtrl.text.trim().isNotEmpty
                    ? _cityCtrl.text.trim()
                    : null,
            pickupLocation:
                _method == DeliveryMethod.pickup && _pickupCtrl.text.trim().isNotEmpty
                    ? _pickupCtrl.text.trim()
                    : null,
          );
      if (!mounted) return;
      ref.invalidate(junaPurchaseDetailProvider(widget.purchaseId));
      ref.read(junaPurchasesControllerProvider.notifier).load(forceRefresh: true);
      ref.read(junaOrdersControllerProvider.notifier).load(forceRefresh: true);
      context.pushReplacement('/profile/juna/orders/${order.id}');
    } catch (e) {
      _submitted = false;
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchaseAsync = ref.watch(junaPurchaseDetailProvider(widget.purchaseId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => context.pop(),
        ),
        title: const Text('Commander ce plat'),
      ),
      body: purchaseAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('Impossible de charger ce pass')),
        data: (purchase) {
          final item = purchase.itemsSnapshot
              .where((i) => i.mealId == widget.mealId)
              .cast<JunaPurchaseItemSnapshotEntity?>()
              .firstWhere((_) => true, orElse: () => null);

          if (item == null) {
            return const Center(
                child: Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Text('Ce plat ne fait pas partie des droits de ce pass.',
                  textAlign: TextAlign.center),
            ));
          }
          if (!purchase.canOrder) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  purchase.isExpired
                      ? 'Ce pass a expiré.'
                      : 'Vous avez utilisé tous les plats de ce pass.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!item.available) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Text('Ce plat n\'est plus disponible pour le moment.',
                    textAlign: TextAlign.center),
              ),
            );
          }

          final offerAsync =
              ref.watch(junaCheckoutOfferProvider(purchase.offerId));
          final (acceptsDelivery, acceptsPickup) =
              offerAsync.maybeWhen<(bool, bool)>(
            data: (offer) {
              final match = offer.items.where((i) => i.mealId == item.mealId);
              if (match.isEmpty) return (true, true);
              final p = match.first.meal.provider;
              return (p.acceptsDelivery, p.acceptsPickup);
            },
            orElse: () => (true, true),
          );
          if (!acceptsDelivery && _method == DeliveryMethod.delivery) {
            _method = DeliveryMethod.pickup;
          } else if (!acceptsPickup && _method == DeliveryMethod.pickup) {
            _method = DeliveryMethod.delivery;
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: AppTypography.titleMedium),
                            Text(item.providerName,
                                style: AppTypography.bodySmall),
                          ],
                        ),
                      ),
                      Text('${purchase.mealsRemaining} plats restants',
                          style: AppTypography.labelSmall),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                if (purchase.mealsRemaining > 1) ...[
                  const Text('Quantité', style: AppTypography.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$_quantity', style: AppTypography.titleLarge),
                      IconButton(
                        onPressed: _quantity < purchase.mealsRemaining
                            ? () => setState(() => _quantity++)
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],

                const Text('Mode de réception', style: AppTypography.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    if (acceptsDelivery)
                      Expanded(
                        child: _MethodOption(
                          label: 'Livraison',
                          icon: Icons.delivery_dining_outlined,
                          selected: _method == DeliveryMethod.delivery,
                          onTap: () =>
                              setState(() => _method = DeliveryMethod.delivery),
                        ),
                      ),
                    if (acceptsDelivery && acceptsPickup)
                      const SizedBox(width: AppSpacing.sm),
                    if (acceptsPickup)
                      Expanded(
                        child: _MethodOption(
                          label: 'Retrait',
                          icon: Icons.storefront_outlined,
                          selected: _method == DeliveryMethod.pickup,
                          onTap: () =>
                              setState(() => _method = DeliveryMethod.pickup),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                if (_method == DeliveryMethod.delivery) ...[
                  TextField(
                    controller: _addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Adresse de livraison *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Ville (optionnel)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ] else
                  TextField(
                    controller: _pickupCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Point de retrait (optionnel)',
                      border: OutlineInputBorder(),
                    ),
                  ),

                const SizedBox(height: AppSpacing.xxl),
                JunaButton(
                  label: 'Confirmer la commande',
                  isLoading: _submitting,
                  onPressed: _submitting ? null : () => _submit(item),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MethodOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _MethodOption(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.white,
          border: Border.all(
              color: selected ? AppColors.primary : AppColors.border, width: 2),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Column(
          children: [
            Icon(icon, color: selected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}
