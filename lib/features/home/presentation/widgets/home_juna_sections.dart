import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/juna_skeleton.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../juna/domain/entities/juna_offer_entity.dart';
import '../../../juna/domain/entities/juna_purchase_entity.dart';
import '../../../juna/presentation/controllers/juna_offers_controller.dart';
import '../../../juna/presentation/controllers/juna_purchases_controller.dart';
import '../../../juna/presentation/widgets/juna_offer_card.dart';
import '../../../juna/presentation/widgets/juna_pass_card.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Sections de l'accueil consacrées au Juna, l'offre principale.
// Elles ne dépendent pas de la ville : le Juna reste visible partout.
// ─────────────────────────────────────────────────────────────────────────────

// ── 1. Carte du haut : Mon Juna, ou découverte du Juna ───────────────────────

class HomeJunaSpotlight extends ConsumerWidget {
  const HomeJunaSpotlight({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(authControllerProvider).user != null;
    final active = isLoggedIn ? ref.watch(junaActivePurchasesProvider) : const <JunaPurchaseEntity>[];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: active.isNotEmpty
            ? JunaActivePassCard(key: ValueKey(active.first.id), purchase: active.first, others: active.length - 1)
            : const JunaDiscoverCard(key: ValueKey('discover')),
      ),
    );
  }
}

// ── Titres de section ────────────────────────────────────────────────────────

class HomeSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;
  const HomeSectionTitle({super.key, required this.title, this.subtitle, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.3)),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35)),
                ],
              ],
            ),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 2),
                child: Text(action!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ),
        ],
      ),
    );
  }
}

// ── 2. Les pass du moment ────────────────────────────────────────────────────

class HomeJunaOffersRail extends ConsumerWidget {
  const HomeJunaOffersRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(junaOffersControllerProvider);
    if (!state.isLoading && state.items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionTitle(
            title: 'Les derniers pass',
            subtitle: 'Payés une fois, valables chez plusieurs restaurants.',
            action: 'Tout voir',
            onAction: () => context.push('/juna'),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 262,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: state.items.isEmpty ? 3 : state.items.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, i) => SizedBox(
                width: 210,
                child: state.items.isEmpty ? const JunaSubscriptionCardSkeleton() : JunaOfferCard(offer: state.items[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 3. Les plats au menu des pass ────────────────────────────────────────────

class HomeJunaDishesRail extends ConsumerWidget {
  const HomeJunaDishesRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offers = ref.watch(junaOffersControllerProvider).items;
    final seen = <String>{};
    final dishes = <(JunaOfferEntity, JunaOfferMealEntity)>[];
    for (final offer in offers) {
      for (final item in offer.items) {
        if (item.meal.isActive && seen.add(item.meal.id)) dishes.add((offer, item.meal));
      }
    }
    if (dishes.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HomeSectionTitle(
            title: 'Au menu des pass',
            subtitle: 'Des plats de plusieurs restaurants, inclus dans vos Juna.',
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 178,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              itemCount: math.min(dishes.length, 12),
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, i) => _DishTile(offer: dishes[i].$1, meal: dishes[i].$2),
            ),
          ),
        ],
      ),
    );
  }
}

class _DishTile extends StatelessWidget {
  final JunaOfferEntity offer;
  final JunaOfferMealEntity meal;
  const _DishTile({required this.offer, required this.meal});

  @override
  Widget build(BuildContext context) {
    final image = meal.imageUrl;
    return GestureDetector(
      onTap: () => context.push('/juna/${offer.id}'),
      child: SizedBox(
        width: 136,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 118,
              width: 136,
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 6))],
              ),
              clipBehavior: Clip.antiAlias,
              child: image != null && image.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: image,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => const _DishPlaceholder(),
                      placeholder: (_, __) => const _DishPlaceholder(),
                    )
                  : const _DishPlaceholder(),
            ),
            const SizedBox(height: 8),
            Text(meal.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 1),
            Text(meal.provider.businessName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _DishPlaceholder extends StatelessWidget {
  const _DishPlaceholder();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Icon(Icons.restaurant_rounded, color: AppColors.primary, size: 28));
  }
}

// ── 5. En-tête de la partie abonnements (second plan) ────────────────────────

class HomeSubscriptionsHeader extends StatelessWidget {
  const HomeSubscriptionsHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.xxl),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Divider(height: 1),
        ),
        const SizedBox(height: AppSpacing.xl),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('ABONNEMENTS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 1.6)),
                  ),
                  // Bouton vers la page Explorer : il a l'air cliquable
                  Material(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(99),
                    child: InkWell(
                      onTap: () => context.push('/explorer'),
                      borderRadius: BorderRadius.circular(99),
                      child: const Padding(
                        padding: EdgeInsets.fromLTRB(12, 6, 8, 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Explorer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary)),
                            SizedBox(width: 4),
                            Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.primary),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Toujours chez le même resto ?',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.3),
              ),
              const SizedBox(height: 4),
              const Text(
                'Abonnez-vous à ses repas, ou proposez votre propre formule.',
                style: TextStyle(fontSize: 13, height: 1.35, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Petit message dans la partie abonnements (ville non choisie, rien dans la
/// ville, erreur). Ne masque jamais les sections Juna au-dessus.
class HomeInlineNotice extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const HomeInlineNotice({super.key, required this.icon, required this.title, required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(color: AppColors.primarySurface, shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(text, style: const TextStyle(fontSize: 12.5, height: 1.35, color: AppColors.textSecondary)),
                  if (actionLabel != null) ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: onAction,
                      child: Text(actionLabel!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
