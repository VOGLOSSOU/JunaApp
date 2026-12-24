import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/juna_button.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../widgets/juna_pass_card.dart';
import 'juna_hub_screen.dart';

/// Onglet « Mon Juna » de la barre du bas : le cœur de l'app.
/// Connecté : mes pass et mes commandes Juna. Sinon : découverte + connexion.
class MyJunaTabScreen extends ConsumerWidget {
  const MyJunaTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = ref.watch(authControllerProvider).user != null;
    if (isLoggedIn) return const JunaHubScreen();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.white, title: const Text('Mon Juna')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const JunaDiscoverCard(),
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(color: AppColors.primarySurface, shape: BoxShape.circle),
                  child: const Icon(Icons.confirmation_number_outlined, color: AppColors.primary),
                ),
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Vos pass, au même endroit',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Connectez-vous pour voir vos plats restants, commander en une tape et suivre vos commandes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.lg),
                JunaButton(
                  label: 'Se connecter',
                  onPressed: () => context.push('${AppRoutes.login}?redirect=${AppRoutes.myJuna}'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
