import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/enums.dart';
import '../../../../core/widgets/juna_button.dart';
import '../../domain/entities/juna_order_entity.dart';
import '../../domain/entities/juna_purchase_entity.dart';
import '../controllers/juna_orders_controller.dart';
import '../controllers/juna_purchases_controller.dart';
import '../widgets/juna_pass_card.dart';

class JunaHubScreen extends ConsumerStatefulWidget {
  const JunaHubScreen({super.key});

  @override
  ConsumerState<JunaHubScreen> createState() => _JunaHubScreenState();
}

class _JunaHubScreenState extends ConsumerState<JunaHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(junaPurchasesControllerProvider.notifier).load();
      ref.read(junaOrdersControllerProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(junaPurchasesControllerProvider.notifier).load(forceRefresh: true),
      ref.read(junaOrdersControllerProvider.notifier).load(forceRefresh: true),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final purchasesState = ref.watch(junaPurchasesControllerProvider);
    final ordersState = ref.watch(junaOrdersControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        title: const Text('Mon Juna'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: 'Mes pass (${purchasesState.items.length})'),
            Tab(text: 'Mes commandes (${ordersState.items.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          RefreshIndicator(
            onRefresh: _refresh,
            child: _PassesTab(state: purchasesState),
          ),
          RefreshIndicator(
            onRefresh: _refresh,
            child: _OrdersTab(
                state: ordersState, purchases: purchasesState.items),
          ),
        ],
      ),
    );
  }
}

int _daysLeft(DateTime expiresAt) {
  final diff = expiresAt.difference(DateTime.now());
  return (diff.inHours / 24).ceil();
}

class _PassesTab extends StatelessWidget {
  final JunaPurchasesState state;
  const _PassesTab({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && state.items.isEmpty) {
      return ListView(children: const [_ErrorState(message: 'Impossible de charger vos pass Le Juna.')]);
    }
    if (state.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const JunaDiscoverCard(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Vous n\'avez pas encore de pass. Choisissez-en un, payez une fois, et commandez vos plats quand vous voulez.',
            style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }
    // Pass actifs en grand, puis les pass terminés en plus discret
    final active = state.items.where((p) => p.canOrder).toList();
    final ended = state.items.where((p) => !p.canOrder).toList();
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        for (final p in active) ...[
          JunaActivePassCard(purchase: p),
          const SizedBox(height: AppSpacing.md),
        ],
        if (active.isEmpty) ...[
          const JunaDiscoverCard(),
          const SizedBox(height: AppSpacing.xl),
        ],
        if (ended.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.sm),
            child: Text('Pass terminés', style: AppTypography.labelLarge.copyWith(color: AppColors.textSecondary)),
          ),
          for (final p in ended) ...[
            _PassCard(purchase: p),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }
}

class _PassCard extends StatelessWidget {
  final JunaPurchaseEntity purchase;
  const _PassCard({required this.purchase});

  @override
  Widget build(BuildContext context) {
    final progress =
        purchase.mealsTotal > 0 ? purchase.mealsRemaining / purchase.mealsTotal : 0.0;
    final left = _daysLeft(purchase.expiresAt);

    return InkWell(
      onTap: () => context.push('/profile/juna/${purchase.id}'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(purchase.offerNameSnapshot ?? 'Le Juna',
                      style: AppTypography.titleMedium),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (purchase.isExpired || purchase.isExhausted)
                        ? AppColors.surfaceGrey
                        : AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    purchase.isExpired
                        ? 'Expiré'
                        : purchase.isExhausted
                            ? 'Épuisé'
                            : left <= 0
                                ? 'Expire aujourd\'hui'
                                : '$left j restant${left > 1 ? 's' : ''}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: (purchase.isExpired || purchase.isExhausted)
                          ? AppColors.textSecondary
                          : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0, 1),
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceGrey,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text('${purchase.mealsRemaining}/${purchase.mealsTotal}',
                    style: AppTypography.labelLarge),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersTab extends StatelessWidget {
  final JunaOrdersState state;
  final List<JunaPurchaseEntity> purchases;
  const _OrdersTab({required this.state, required this.purchases});

  @override
  Widget build(BuildContext context) {
    if (state.isLoading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && state.items.isEmpty) {
      return ListView(children: const [_ErrorState(message: 'Impossible de charger vos commandes Juna.')]);
    }
    if (state.items.isEmpty) {
      final firstPurchaseId = purchases.isNotEmpty ? purchases.first.id : null;
      return ListView(
        children: [
          _EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Aucune commande Juna',
            subtitle:
                'Commandez un plat depuis l\'un de vos pass pour le voir apparaître ici.',
            ctaLabel: firstPurchaseId != null ? 'Commander un plat' : null,
            ctaRoute:
                firstPurchaseId != null ? '/profile/juna/$firstPurchaseId' : null,
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: state.items.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, i) => _OrderCard(order: state.items[i]),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final JunaOrderEntity order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/profile/juna/orders/${order.id}'),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.mealNameSnapshot ?? 'Plat',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMedium),
                      Text(order.providerNameSnapshot ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor(order.status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Text(
                    order.status.junaLabel,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _statusColor(order.status)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(order.orderNumber, style: AppTypography.labelSmall),
                Text('Voir →',
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return AppColors.statusPending;
      case OrderStatus.accepted:
        return AppColors.statusPreparing;
      case OrderStatus.completed:
        return AppColors.primary;
      case OrderStatus.cancelled:
        return AppColors.error;
      case OrderStatus.confirmed:
      case OrderStatus.active:
        return AppColors.textSecondary;
    }
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? ctaLabel;
  final String? ctaRoute;
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.ctaLabel,
    this.ctaRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: 80),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
                color: AppColors.surfaceGrey, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: AppColors.textLight),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(title, style: AppTypography.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          Text(subtitle,
              style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center),
          if (ctaLabel != null && ctaRoute != null) ...[
            const SizedBox(height: AppSpacing.xl),
            JunaButton(
              label: ctaLabel!,
              fullWidth: false,
              onPressed: () => context.push(ctaRoute!),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 80),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 56, color: AppColors.textLight),
          const SizedBox(height: AppSpacing.lg),
          Text(message,
              style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
