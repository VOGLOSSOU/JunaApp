import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/juna_button.dart';
import '../../../../core/widgets/juna_skeleton.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/juna_offer_entity.dart';
import '../controllers/juna_offer_detail_controller.dart';

const _mealTypeLabels = {'LUNCH': 'Déjeuner', 'DINNER': 'Dîner'};

class JunaOfferDetailScreen extends ConsumerWidget {
  final String offerId;
  const JunaOfferDetailScreen({super.key, required this.offerId});

  void _buy(BuildContext context, bool isAuthenticated) {
    if (!isAuthenticated) {
      context.push('${AppRoutes.login}?redirect=/juna/$offerId');
      return;
    }
    context.push('/juna/checkout/$offerId');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(junaOfferDetailProvider(offerId));
    final isAuthenticated = ref.watch(authControllerProvider).isAuthenticated;

    return detailAsync.when(
      loading: () => _buildLoading(context),
      error: (e, _) => _buildError(context, ref),
      data: (offer) => _buildContent(context, offer, isAuthenticated),
    );
  }

  Widget _buildLoading(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/juna'),
        ),
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JunaSkeleton(width: double.infinity, height: 160, borderRadius: 16),
            SizedBox(height: 24),
            JunaSkeleton.line(width: 220, height: 24),
            SizedBox(height: 12),
            JunaSkeleton.line(width: 160, height: 16),
            SizedBox(height: 24),
            JunaSkeleton(width: double.infinity, height: 100, borderRadius: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/juna'),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 64, color: AppColors.textLight),
              const SizedBox(height: AppSpacing.lg),
              Text('Impossible de charger ce pass',
                  style: AppTypography.titleMedium
                      .copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: () => refreshJunaOfferDetail(ref, offerId),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, JunaOfferEntity offer, bool isAuthenticated) {
    final itemsByProvider = <String, List<JunaOfferItemEntity>>{};
    for (final item in offer.items) {
      itemsByProvider.putIfAbsent(item.meal.provider.id, () => []).add(item);
    }

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/juna'),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg, vertical: AppSpacing.xl),
              color: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (offer.promoLabel != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(offer.promoLabel!,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _mealTypeLabels[offer.mealType] ?? offer.mealType,
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(offer.name,
                      style: AppTypography.headlineLarge
                          .copyWith(color: Colors.white)),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      _HeroStat(
                          value: '${offer.totalMeals}', label: 'plats inclus'),
                      _HeroStat(
                          value:
                              _mealTypeLabels[offer.mealType] ?? offer.mealType,
                          label: 'type de repas'),
                      _HeroStat(
                          value: '${offer.validityDays} j',
                          label: 'validité'),
                    ],
                  ),
                ],
              ),
            ),

            const _PassPerks(),
            const _HowItWorks(),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Repas inclus', style: AppTypography.titleLarge),
                  const SizedBox(height: AppSpacing.md),
                  for (final entry in itemsByProvider.entries) ...[
                    _ProviderMealsSection(items: entry.value),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 90),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.white,
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -4)),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(formatPrice(offer.price),
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accent)),
                    const Text('le pass',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              SizedBox(
                width: 180,
                child: JunaButton(
                  label: offer.isActive ? 'Acheter ce pass' : 'Indisponible',
                  onPressed: offer.isActive
                      ? () => _buy(context, isAuthenticated)
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String value;
  final String label;
  const _HeroStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
          Text(label,
              style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.75))),
        ],
      ),
    );
  }
}

class _ProviderMealsSection extends StatelessWidget {
  final List<JunaOfferItemEntity> items;
  const _ProviderMealsSection({required this.items});

  @override
  Widget build(BuildContext context) {
    final provider = items.first.meal.provider;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, color: AppColors.primarySurface),
              child: ClipOval(
                child: provider.logo != null
                    ? CachedNetworkImage(
                        imageUrl: provider.logo!, fit: BoxFit.cover)
                    : const Icon(Icons.storefront_outlined,
                        size: 16, color: AppColors.primary),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(provider.businessName,
                  style: AppTypography.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 150,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (_, i) => _MealTile(meal: items[i].meal),
          ),
        ),
      ],
    );
  }
}

class _MealTile extends StatelessWidget {
  final JunaOfferMealEntity meal;
  const _MealTile({required this.meal});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(
              height: 90,
              width: double.infinity,
              child: meal.imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: meal.imageUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => const _MealPlaceholder(),
                    )
                  : const _MealPlaceholder(),
            ),
          ),
          const SizedBox(height: 6),
          Text(meal.name,
              style: AppTypography.labelLarge,
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          if (!meal.isActive)
            const Text('Indisponible',
                style: TextStyle(fontSize: 11, color: AppColors.error)),
        ],
      ),
    );
  }
}

class _MealPlaceholder extends StatelessWidget {
  const _MealPlaceholder();
  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.surfaceGrey,
        child: const Icon(Icons.restaurant_menu, color: AppColors.textLight),
      );
}

// ── Ce que le pass vous apporte ─────────────────────────────────────────────

class _PassPerks extends StatelessWidget {
  const _PassPerks();

  static const _perks = [
    (Icons.payments_outlined, 'Payé une seule fois', 'En Mobile Money. Chaque commande est ensuite déduite du pass.'),
    (Icons.event_available_outlined, 'Aucun jour imposé', 'Vous mangez les jours que vous voulez, tant que le pass est valide.'),
    (Icons.replay_rounded, 'Aucun plat perdu', 'Si un restaurant refuse votre commande, le plat revient sur votre pass.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            for (var i = 0; i < _perks.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: AppColors.primarySurface, borderRadius: BorderRadius.circular(12)),
                    child: Icon(_perks[i].$1, size: 20, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_perks[i].$2, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        const SizedBox(height: 2),
                        Text(_perks[i].$3, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
              if (i < _perks.length - 1) const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Comment ça marche, repliable ────────────────────────────────────────────

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  static const _steps = [
    'Vous achetez ce pass en une fois, en Mobile Money.',
    'Vous voyez tous les plats inclus, avec leurs restaurants.',
    'Quand vous avez faim, vous commandez un plat, en livraison ou en retrait selon le restaurant.',
    'Vous montrez votre commande à la remise, puis vous confirmez la réception.',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
            iconColor: AppColors.primary,
            collapsedIconColor: AppColors.primary,
            title: const Text('Comment ça marche ?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primary)),
            children: [
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(_steps[i], style: const TextStyle(fontSize: 13, height: 1.45, color: AppColors.textPrimary)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
