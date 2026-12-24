import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/widgets/juna_skeleton.dart';
import '../controllers/juna_offers_controller.dart';
import '../widgets/juna_offer_card.dart';

class JunaOffersScreen extends ConsumerStatefulWidget {
  const JunaOffersScreen({super.key});

  @override
  ConsumerState<JunaOffersScreen> createState() => _JunaOffersScreenState();
}

class _JunaOffersScreenState extends ConsumerState<JunaOffersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(junaOffersControllerProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(junaOffersControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        title: const Text('Le Juna'),
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(junaOffersControllerProvider.notifier).load(forceRefresh: true),
        child: _buildBody(state),
      ),
    );
  }

  Widget _buildBody(JunaOffersState state) {
    if (state.isLoading && state.items.isEmpty) {
      return GridView.builder(
        padding: const EdgeInsets.all(AppSpacing.lg),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          mainAxisExtent: 260,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => const JunaSubscriptionCardSkeleton(),
      );
    }

    if (state.error != null && state.items.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 96),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_rounded,
                    size: 64, color: AppColors.textLight),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Impossible de charger les pass Le Juna',
                  style: AppTypography.titleMedium
                      .copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Vérifiez votre connexion et réessayez.',
                  style: AppTypography.bodySmall
                      .copyWith(color: AppColors.textLight),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                Center(
                  child: FilledButton.icon(
                    onPressed: () => ref
                        .read(junaOffersControllerProvider.notifier)
                        .load(forceRefresh: true),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Réessayer'),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (state.items.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl, vertical: 96),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySurface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.confirmation_number_outlined,
                      size: 32, color: AppColors.primary),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'Aucun pass disponible pour le moment',
                  style: AppTypography.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Nous préparons les premiers pass Le Juna avec nos restaurants partenaires. Revenez bientôt.',
                  style: AppTypography.bodySmall
                      .copyWith(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        mainAxisExtent: 260,
      ),
      itemCount: state.items.length,
      itemBuilder: (_, i) => JunaOfferCard(offer: state.items[i]),
    );
  }
}
