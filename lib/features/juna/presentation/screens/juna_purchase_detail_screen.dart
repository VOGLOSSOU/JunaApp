import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/juna_purchase_entity.dart';
import '../controllers/juna_purchases_controller.dart';

class JunaPurchaseDetailScreen extends ConsumerWidget {
  final String purchaseId;
  const JunaPurchaseDetailScreen({super.key, required this.purchaseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchaseAsync = ref.watch(junaPurchaseDetailProvider(purchaseId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/profile/juna'),
        ),
        title: const Text('Mon pass'),
      ),
      body: purchaseAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 56, color: AppColors.textLight),
                const SizedBox(height: AppSpacing.lg),
                const Text('Impossible de charger ce pass',
                    style: AppTypography.titleMedium),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(junaPurchaseDetailProvider(purchaseId)),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
        data: (purchase) => _buildContent(context, purchase),
      ),
    );
  }

  Widget _buildContent(BuildContext context, JunaPurchaseEntity purchase) {
    final progress = purchase.mealsTotal > 0
        ? purchase.mealsRemaining / purchase.mealsTotal
        : 0.0;
    final itemsByProvider = <String, List<JunaPurchaseItemSnapshotEntity>>{};
    for (final item in purchase.itemsSnapshot) {
      itemsByProvider.putIfAbsent(item.providerId, () => []).add(item);
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(purchase.offerNameSnapshot ?? 'Le Juna',
                  style: AppTypography.titleLarge),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0, 1),
                        minHeight: 10,
                        backgroundColor: AppColors.surfaceGrey,
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text('${purchase.mealsRemaining}/${purchase.mealsTotal}',
                      style: AppTypography.titleMedium),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Expire le ${formatDate(purchase.expiresAt)}',
                  style: AppTypography.bodySmall),
            ],
          ),
        ),
        if (!purchase.canOrder) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceGrey,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  purchase.isExpired
                      ? 'Ce pass a expiré.'
                      : 'Vous avez utilisé tous les plats de ce pass.',
                  style: AppTypography.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                GestureDetector(
                  onTap: () => context.push('/juna'),
                  child: Text('Acheter un nouveau pass →',
                      style: AppTypography.labelLarge
                          .copyWith(color: AppColors.primary)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        const Text('Vos plats inclus', style: AppTypography.titleLarge),
        const SizedBox(height: AppSpacing.md),
        for (final entry in itemsByProvider.entries) ...[
          _ProviderSection(
            items: entry.value,
            purchaseId: purchase.id,
            canOrder: purchase.canOrder,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ],
    );
  }
}

class _ProviderSection extends StatelessWidget {
  final List<JunaPurchaseItemSnapshotEntity> items;
  final String purchaseId;
  final bool canOrder;
  const _ProviderSection(
      {required this.items, required this.purchaseId, required this.canOrder});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(items.first.providerName, style: AppTypography.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...items.map((item) => _MealRow(
            item: item, purchaseId: purchaseId, canOrder: canOrder)),
      ],
    );
  }
}

class _MealRow extends StatelessWidget {
  final JunaPurchaseItemSnapshotEntity item;
  final String purchaseId;
  final bool canOrder;
  const _MealRow(
      {required this.item, required this.purchaseId, required this.canOrder});

  @override
  Widget build(BuildContext context) {
    final orderable = canOrder && item.available;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 56,
              height: 56,
              child: item.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: item.imageUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                          color: AppColors.surfaceGrey,
                          child: const Icon(Icons.restaurant_menu,
                              color: AppColors.textLight)),
                    )
                  : Container(
                      color: AppColors.surfaceGrey,
                      child: const Icon(Icons.restaurant_menu,
                          color: AppColors.textLight)),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: AppTypography.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                if (!item.available)
                  const Text('Indisponible pour le moment',
                      style: TextStyle(fontSize: 11, color: AppColors.error)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (orderable)
            TextButton(
              onPressed: () => context.push(
                  '/profile/juna/$purchaseId/order/${item.mealId}'),
              child: const Text('Commander'),
            )
          else
            const Text('Indisponible',
                style: TextStyle(fontSize: 12, color: AppColors.textLight)),
        ],
      ),
    );
  }
}
