import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/enums.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/juna_button.dart';
import '../../data/repositories/juna_repository.dart';
import '../../domain/entities/juna_order_entity.dart';
import '../controllers/juna_orders_controller.dart';

class JunaOrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;
  const JunaOrderDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<JunaOrderDetailScreen> createState() =>
      _JunaOrderDetailScreenState();
}

class _JunaOrderDetailScreenState extends ConsumerState<JunaOrderDetailScreen> {
  bool _busy = false;

  Future<void> _confirmReceived() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(junaRepositoryProvider).confirmOrderReceived(widget.orderId);
      ref.invalidate(junaOrderByIdProvider(widget.orderId));
      ref.read(junaOrdersControllerProvider.notifier).load(forceRefresh: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Réception confirmée. Bon appétit !')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(junaRepositoryProvider).cancelOrder(widget.orderId);
      ref.invalidate(junaOrderByIdProvider(widget.orderId));
      ref.read(junaOrdersControllerProvider.notifier).load(forceRefresh: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Commande annulée. Votre plat a été recrédité.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(junaOrderByIdProvider(widget.orderId));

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
        title: const Text('Ma commande'),
      ),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            const Center(child: Text('Cette commande est introuvable.')),
        data: (order) => _buildContent(context, order),
      ),
    );
  }

  Widget _buildContent(BuildContext context, JunaOrderEntity order) {
    final delivery = order.deliveryMethod == DeliveryMethod.delivery;
    final autoConfirmHint = order.status == OrderStatus.accepted &&
        order.autoConfirmAt != null &&
        order.autoConfirmBlockedAt == null &&
        order.autoConfirmAt!.isAfter(DateTime.now());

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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.orderNumber, style: AppTypography.titleMedium),
                  const Text('Statut', style: AppTypography.bodySmall),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _statusColor(order.status).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
                child: Text(order.status.junaLabel,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _statusColor(order.status))),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildStatusBanner(order, autoConfirmHint),
        const SizedBox(height: AppSpacing.md),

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
              _Row(label: 'Plat', value: order.mealNameSnapshot ?? '-'),
              _Row(label: 'Restaurant', value: order.providerNameSnapshot ?? '-'),
              _Row(label: 'Quantité', value: '${order.quantity}'),
              _Row(
                  label: 'Mode de réception',
                  value: delivery ? 'Livraison' : 'Retrait sur place'),
              if (delivery && (order.deliveryAddress != null || order.deliveryCity != null))
                _Row(
                    label: 'Adresse',
                    value: [order.deliveryAddress, order.deliveryCity]
                        .where((e) => e != null && e.isNotEmpty)
                        .join(', ')),
              if (!delivery && order.pickupLocation != null)
                _Row(label: 'Point de retrait', value: order.pickupLocation!),
              const Divider(height: AppSpacing.xl),
              _Row(label: 'Valeur du plat', value: formatPrice(order.amount), bold: true),
              _Row(label: 'Date', value: formatDate(order.createdAt)),
            ],
          ),
        ),

        if (order.includedItemsSnapshot.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Composition',
                    style: AppTypography.labelSmall
                        .copyWith(letterSpacing: 1, color: AppColors.textLight)),
                const SizedBox(height: AppSpacing.sm),
                for (final item in order.includedItemsSnapshot)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.only(right: 8),
                          decoration: const BoxDecoration(
                              color: AppColors.primary, shape: BoxShape.circle),
                        ),
                        Text(
                          item.quantity != null && item.quantity! > 1
                              ? '${item.label} × ${item.quantity}'
                              : item.label,
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],

        if (order.canConfirmReceived || order.canCancel) ...[
          const SizedBox(height: AppSpacing.xl),
          if (order.canConfirmReceived)
            JunaButton(
              label: 'J\'ai reçu mon repas',
              isLoading: _busy,
              onPressed: _busy ? null : _confirmReceived,
            ),
          if (order.canConfirmReceived && order.canCancel)
            const SizedBox(height: AppSpacing.sm),
          if (order.canCancel)
            JunaButton(
              label: 'Annuler la commande',
              variant: JunaButtonVariant.outline,
              isLoading: _busy,
              onPressed: _busy ? null : _cancel,
            ),
        ],
      ],
    );
  }

  Widget _buildStatusBanner(JunaOrderEntity order, bool autoConfirmHint) {
    String text;
    Color bg;
    switch (order.status) {
      case OrderStatus.pending:
        text =
            'En attente de l\'acceptation du restaurant. Vous pouvez encore annuler cette commande sans frais : votre plat sera recrédité sur votre pass.';
        bg = AppColors.primarySurface;
      case OrderStatus.accepted:
        text = 'Le restaurant prépare votre plat. Confirmez sa réception dès que vous l\'avez reçu.${autoConfirmHint && order.autoConfirmAt != null
                ? '\nÀ défaut, elle sera confirmée automatiquement le ${formatDate(order.autoConfirmAt!)}.'
                : ''}';
        bg = AppColors.primarySurface;
      case OrderStatus.completed:
        text = 'Repas reçu${order.receivedConfirmedAt != null
                ? ' le ${formatDate(order.receivedConfirmedAt!)}'
                : ''}${order.receivedConfirmedBy == 'AUTOMATIC'
                ? ' (confirmation automatique).'
                : order.receivedConfirmedBy == 'SUPPORT'
                    ? ' (confirmée par le support).'
                    : '.'}';
        bg = const Color(0xFFE8F5E9);
      case OrderStatus.cancelled:
        text = 'Commande annulée${order.cancellationReason == 'PROVIDER_REFUSED'
                ? ' par le restaurant.'
                : order.cancellationReason == 'CLIENT_BEFORE_ACCEPTANCE'
                    ? ' par vous.'
                    : '.'} Votre plat a été recrédité sur votre pass.';
        bg = AppColors.surfaceGrey;
      case OrderStatus.confirmed:
      case OrderStatus.active:
        text = '';
        bg = AppColors.surfaceGrey;
    }
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(text, style: AppTypography.bodyMedium),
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

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _Row({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodySmall),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: bold
                  ? AppTypography.titleMedium.copyWith(color: AppColors.primary)
                  : AppTypography.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
