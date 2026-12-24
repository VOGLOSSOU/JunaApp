import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/juna_button.dart';
import '../../../../core/widgets/juna_skeleton.dart';
import '../../../checkout/domain/mobile_money.dart';
import '../controllers/juna_offer_detail_controller.dart';
import '../controllers/juna_purchases_controller.dart';
import '../../data/repositories/juna_repository.dart';
import 'juna_checkout_processing_screen.dart';

/// Transporté uniquement lors d'un "Réessayer" après échec, pour reprendre
/// avec le même jeton de requête plutôt que d'en générer un nouveau.
class JunaCheckoutRetryExtra {
  final String clientRequestId;
  final String phoneNumber;
  final String paymentMethod;
  const JunaCheckoutRetryExtra({
    required this.clientRequestId,
    required this.phoneNumber,
    required this.paymentMethod,
  });
}

/// Données transportées entre les écrans du tunnel d'achat d'un pass.
class JunaCheckoutInfo {
  final String offerId;
  final String offerName;
  final double amount;
  final String clientRequestId;
  const JunaCheckoutInfo({
    required this.offerId,
    required this.offerName,
    required this.amount,
    required this.clientRequestId,
  });
}

class JunaCheckoutScreen extends ConsumerStatefulWidget {
  final String offerId;
  // Présent uniquement lors d'un "Réessayer" après échec : même jeton de
  // requête, pour que le backend réutilise le même checkout plutôt que
  // d'en créer un second.
  final String? retryClientRequestId;
  final String? retryPhoneNumber;
  final String? retryPaymentMethod;

  const JunaCheckoutScreen({
    super.key,
    required this.offerId,
    this.retryClientRequestId,
    this.retryPhoneNumber,
    this.retryPaymentMethod,
  });

  @override
  ConsumerState<JunaCheckoutScreen> createState() =>
      _JunaCheckoutScreenState();
}

class _JunaCheckoutScreenState extends ConsumerState<JunaCheckoutScreen> {
  late final String _clientRequestId =
      widget.retryClientRequestId ?? const Uuid().v4();
  MobileMoneyOperator? _operator;
  final _phoneCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _operator = MobileMoneyOperator.fromMethod(widget.retryPaymentMethod);
    final phone = widget.retryPhoneNumber != null
        ? toBeninPaymentPhone(widget.retryPhoneNumber!)
        : null;
    if (phone != null) _phoneCtrl.text = phone.substring(beninDialCode.length);
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _pay(String offerName, double amount) async {
    if (_loading) return;
    final operator = _operator;
    if (operator == null) return;
    final phone = toBeninPaymentPhone(_phoneCtrl.text);
    setState(() {
      _error = _phoneCtrl.text.trim().isEmpty
          ? 'Entrez votre numéro Mobile Money'
          : phone == null
              ? 'Numéro invalide : 10 chiffres commençant par 01'
              : null;
    });
    if (phone == null) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref.read(junaRepositoryProvider).purchaseOffer(
            offerId: widget.offerId,
            clientRequestId: _clientRequestId,
            phoneNumber: phone,
            provider: operator.provider,
          );
      if (!mounted) return;
      final info = JunaCheckoutInfo(
        offerId: widget.offerId,
        offerName: offerName,
        amount: amount,
        clientRequestId: _clientRequestId,
      );
      switch (PaymentOutcome.parse(result.status)) {
        case PaymentOutcome.success:
          if (result.purchaseId != null) {
            ref.invalidate(junaPurchasesControllerProvider);
            context.pushReplacement(
                '/juna/checkout/confirmation/${result.purchaseId}');
          } else {
            // Ne devrait pas arriver (succès sans pass identifié) : on
            // bascule sur l'écran de suivi, qui saura retrouver l'état.
            context.pushReplacement('/juna/checkout/processing',
                extra: JunaCheckoutProcessingExtra(
                  info: info,
                  checkoutId: result.checkoutId,
                  phoneNumber: phone,
                  paymentMethod: operator.method,
                ));
          }
        case PaymentOutcome.failed:
          context.pushReplacement('/juna/checkout/failed',
              extra: JunaCheckoutFailedExtra(
                info: info,
                phoneNumber: phone,
                paymentMethod: operator.method,
                errorMessage: result.message.isNotEmpty
                    ? result.message
                    : 'Paiement refusé par l\'opérateur.',
              ));
        case PaymentOutcome.processing:
          context.pushReplacement('/juna/checkout/processing',
              extra: JunaCheckoutProcessingExtra(
                info: info,
                checkoutId: result.checkoutId,
                phoneNumber: phone,
                paymentMethod: operator.method,
              ));
      }
    } catch (err) {
      // Issue ambiguë (réseau/serveur) : on ne régénère jamais le jeton, on
      // reste sur le formulaire pour laisser l'utilisateur relancer lui-même
      // avec le même clientRequestId - jamais de nouvel essai automatique.
      if (!mounted) return;
      setState(() => _error = paymentInitiationErrorMessage(err));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offerAsync = ref.watch(junaCheckoutOfferProvider(widget.offerId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Acheter ce pass'),
      ),
      body: offerAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            children: [
              JunaSkeleton(width: double.infinity, height: 80, borderRadius: 12),
              SizedBox(height: 24),
              JunaSkeleton(width: double.infinity, height: 200, borderRadius: 12),
            ],
          ),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 56, color: AppColors.textLight),
                const SizedBox(height: AppSpacing.lg),
                Text('Impossible de charger ce pass',
                    style: AppTypography.titleMedium
                        .copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(junaCheckoutOfferProvider(widget.offerId)),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        ),
        data: (offer) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Payer par Mobile Money',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              const Text(
                'Choisissez d\'abord votre réseau, puis entrez votre numéro Mobile Money.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),

              _Card(
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.confirmation_number_outlined,
                          color: Colors.white),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(offer.name,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary)),
                    ),
                    Text(
                      formatPrice(offer.price),
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              _Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('1. Choisissez votre réseau',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 4),
                    const Text(
                      'Le réseau de la puce qui porte votre compte Mobile Money.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final op in MobileMoneyOperator.values) ...[
                          if (op != MobileMoneyOperator.values.first)
                            const SizedBox(width: 8),
                          Expanded(
                            child: _OperatorOption(
                              label: op.label,
                              selected: _operator == op,
                              onTap: _loading
                                  ? null
                                  : () => setState(() {
                                        _operator = op;
                                        _error = null;
                                      }),
                            ),
                          ),
                        ],
                      ],
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      alignment: Alignment.topCenter,
                      child: _operator == null
                          ? const SizedBox(width: double.infinity)
                          : _buildPhoneField(_operator!),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              JunaButton(
                label: _operator == null
                    ? 'Choisissez votre réseau'
                    : 'Payer ${formatPrice(offer.price)}',
                isLoading: _loading,
                onPressed: _operator == null
                    ? null
                    : () => _pay(offer.name, offer.price),
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: GestureDetector(
                  onTap: () => context.pop(),
                  child: const Text('Retour',
                      style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          decoration: TextDecoration.underline)),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneField(MobileMoneyOperator operator) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text('2. Votre numéro ${operator.label}',
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: _error != null ? AppColors.error : AppColors.border,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceGrey,
                  border: Border(right: BorderSide(color: AppColors.border)),
                ),
                child: const Text(
                  '+$beninDialCode',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  enabled: !_loading,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '0166000000',
                    hintStyle:
                        TextStyle(color: AppColors.textSecondary, fontSize: 14),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _error ??
              '10 chiffres commençant par 01. Ce doit être un numéro ${operator.label}.',
          style: TextStyle(
            fontSize: 12,
            color: _error != null ? AppColors.error : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

class _OperatorOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const _OperatorOption(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? AppColors.primary : AppColors.border;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.08)
                : AppColors.white,
            border: Border.all(color: borderColor, width: 2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
