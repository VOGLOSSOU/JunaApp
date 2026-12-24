import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/juna_button.dart';
import '../controllers/juna_purchases_controller.dart';

class JunaCheckoutConfirmationScreen extends ConsumerWidget {
  final String purchaseId;
  const JunaCheckoutConfirmationScreen({super.key, required this.purchaseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchaseAsync = ref.watch(junaPurchaseDetailProvider(purchaseId));

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: purchaseAsync.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Pass introuvable',
                        style: AppTypography.titleMedium),
                    const SizedBox(height: AppSpacing.lg),
                    JunaButton(
                      label: 'Voir mon Juna',
                      onPressed: () => context.go('/profile/juna'),
                    ),
                  ],
                ),
              ),
            ),
            data: (purchase) => Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.1),
                    ),
                    child: const Icon(Icons.check_rounded,
                        size: 44, color: AppColors.primary),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const Text('Pass activé !',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    purchase.offerNameSnapshot ?? 'Le Juna',
                    textAlign: TextAlign.center,
                    style: AppTypography.titleMedium
                        .copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _Stat(
                            value:
                                '${purchase.mealsRemaining}/${purchase.mealsTotal}',
                            label: 'plats'),
                        _Stat(
                            value: formatDate(purchase.expiresAt),
                            label: 'expire le'),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  JunaButton(
                    label: 'Commander un plat',
                    onPressed: () =>
                        context.go('/profile/juna/${purchase.id}'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: () => context.go('/profile/juna'),
                    child: const Text('Voir mon Juna'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primary)),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}
