import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/juna_skeleton.dart';
import '../../domain/entities/juna_offer_entity.dart';
import '../controllers/juna_offers_controller.dart';
import '../widgets/juna_offer_card.dart';

// Filtres et tri faits dans l'app, sur les pass déjà chargés :
// l'API renvoie tous les pass d'un coup.

enum _Reception { delivery, pickup }

enum _Sort { recent, priceAsc, priceDesc, mostMeals }

extension on _Sort {
  String get label {
    switch (this) {
      case _Sort.recent:
        return 'Plus récents';
      case _Sort.priceAsc:
        return 'Prix croissant';
      case _Sort.priceDesc:
        return 'Prix décroissant';
      case _Sort.mostMeals:
        return 'Plus de plats';
    }
  }
}

class JunaOffersScreen extends ConsumerStatefulWidget {
  const JunaOffersScreen({super.key});

  @override
  ConsumerState<JunaOffersScreen> createState() => _JunaOffersScreenState();
}

class _JunaOffersScreenState extends ConsumerState<JunaOffersScreen> {
  String? _mealType; // null = tous, sinon LUNCH ou DINNER
  _Reception? _reception;
  _Sort _sort = _Sort.recent;

  static const _gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    crossAxisSpacing: AppSpacing.md,
    mainAxisSpacing: AppSpacing.md,
    mainAxisExtent: 260,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(junaOffersControllerProvider.notifier).load();
    });
  }

  bool get _hasFilters => _mealType != null || _reception != null;

  void _reset() => setState(() {
        _mealType = null;
        _reception = null;
      });

  List<JunaOfferEntity> _apply(List<JunaOfferEntity> offers) {
    final result = offers.where((o) {
      if (_mealType != null && o.mealType != _mealType) return false;
      // Un pass convient dès qu'au moins un de ses restaurants propose ce mode
      if (_reception == _Reception.delivery &&
          !o.providers.any((p) => p.acceptsDelivery)) {
        return false;
      }
      if (_reception == _Reception.pickup &&
          !o.providers.any((p) => p.acceptsPickup)) {
        return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case _Sort.recent:
        break; // ordre de l'API
      case _Sort.priceAsc:
        result.sort((a, b) => a.price.compareTo(b.price));
      case _Sort.priceDesc:
        result.sort((a, b) => b.price.compareTo(a.price));
      case _Sort.mostMeals:
        result.sort((a, b) => b.totalMeals.compareTo(a.totalMeals));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(junaOffersControllerProvider);
    final hasOffers = state.items.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        title: const Text('Le Juna'),
        shape: const Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref
            .read(junaOffersControllerProvider.notifier)
            .load(forceRefresh: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Filtres toujours visibles ; estompés tant qu'aucun pass n'est publié
            SliverToBoxAdapter(child: _filters(enabled: hasOffers)),
            ..._body(state),
          ],
        ),
      ),
    );
  }

  // ── Filtres et tri ─────────────────────────────────────────────────────────

  Widget _filters({required bool enabled}) {
    final count = _apply(ref.read(junaOffersControllerProvider).items).length;
    return IgnorePointer(
      ignoring: !enabled,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: enabled ? 1 : 0.45,
        child: Container(
          color: AppColors.white,
          padding:
              const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    _chip('Tous', _mealType == null,
                        () => setState(() => _mealType = null)),
                    _chip('Déjeuner', _mealType == 'LUNCH',
                        () => setState(() => _mealType = 'LUNCH')),
                    _chip('Dîner', _mealType == 'DINNER',
                        () => setState(() => _mealType = 'DINNER')),
                    Container(
                        width: 1,
                        height: 22,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        color: AppColors.border),
                    _chip(
                      'Livraison',
                      _reception == _Reception.delivery,
                      () => setState(() => _reception =
                          _reception == _Reception.delivery
                              ? null
                              : _Reception.delivery),
                      icon: Icons.delivery_dining_rounded,
                    ),
                    _chip(
                      'Retrait',
                      _reception == _Reception.pickup,
                      () => setState(() => _reception =
                          _reception == _Reception.pickup
                              ? null
                              : _Reception.pickup),
                      icon: Icons.storefront_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    Text(
                      !enabled
                          ? 'Aucun pass pour le moment'
                          : '$count pass${_hasFilters ? ' trouvé${count > 1 ? 's' : ''}' : ' disponible${count > 1 ? 's' : ''}'}',
                      style: AppTypography.bodySmall
                          .copyWith(color: AppColors.textSecondary),
                    ),
                    if (_hasFilters) ...[
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: _reset,
                        child: Text('Effacer',
                            style: AppTypography.bodySmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                    const Spacer(),
                    InkWell(
                      onTap: _showSortSheet,
                      borderRadius: BorderRadius.circular(99),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.swap_vert_rounded,
                                size: 17, color: AppColors.textPrimary),
                            const SizedBox(width: 4),
                            Text('Trier : ${_sort.label}',
                                style: AppTypography.bodySmall.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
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

  Widget _chip(String label, bool selected, VoidCallback onTap,
      {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.primary : AppColors.surfaceGrey,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon,
                      size: 16,
                      color: selected ? Colors.white : AppColors.textSecondary),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSortSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding:
              const EdgeInsets.fromLTRB(0, AppSpacing.lg, 0, AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child:
                    Text('Trier les pass', style: AppTypography.headlineMedium),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final s in _Sort.values)
                ListTile(
                  title: Text(s.label),
                  trailing: _sort == s
                      ? const Icon(Icons.check_rounded,
                          color: AppColors.primary)
                      : null,
                  onTap: () {
                    setState(() => _sort = s);
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Contenu ────────────────────────────────────────────────────────────────

  List<Widget> _body(JunaOffersState state) {
    if (state.isLoading && state.items.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          sliver: SliverGrid(
            gridDelegate: _gridDelegate,
            delegate: SliverChildBuilderDelegate(
                (_, __) => const JunaSubscriptionCardSkeleton(),
                childCount: 6),
          ),
        ),
      ];
    }

    if (state.error != null && state.items.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _message(
            icon: Icons.wifi_off_rounded,
            title: 'Impossible de charger les pass Le Juna',
            text: 'Vérifiez votre connexion et réessayez.',
            action: FilledButton.icon(
              onPressed: () => ref
                  .read(junaOffersControllerProvider.notifier)
                  .load(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
            ),
          ),
        ),
      ];
    }

    if (state.items.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _message(
            icon: Icons.confirmation_number_outlined,
            title: 'Aucun pass disponible pour le moment',
            text:
                'Nous préparons les premiers pass Le Juna avec nos restaurants partenaires. Revenez bientôt.',
          ),
        ),
      ];
    }

    final offers = _apply(state.items);
    if (offers.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _message(
            icon: Icons.search_off_rounded,
            title: 'Aucun pass ne correspond',
            text: 'Essayez avec d’autres filtres.',
            action: TextButton(
                onPressed: _reset, child: const Text('Effacer les filtres')),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xxxl),
        sliver: SliverGrid(
          gridDelegate: _gridDelegate,
          delegate: SliverChildBuilderDelegate(
              (_, i) => JunaOfferCard(offer: offers[i]),
              childCount: offers.length),
        ),
      ),
    ];
  }

  Widget _message(
      {required IconData icon,
      required String title,
      required String text,
      Widget? action}) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: 80),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
                color: AppColors.primarySurface, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(title,
              style: AppTypography.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(text,
              style: AppTypography.bodySmall
                  .copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action,
          ],
        ],
      ),
    );
  }
}
