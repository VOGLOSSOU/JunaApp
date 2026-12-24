import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../checkout/domain/mobile_money.dart';
import '../../data/repositories/juna_repository.dart';
import '../controllers/juna_purchases_controller.dart';
import 'juna_checkout_screen.dart';

class JunaCheckoutProcessingExtra {
  final JunaCheckoutInfo info;
  final String checkoutId;
  final String phoneNumber;
  final String paymentMethod;
  const JunaCheckoutProcessingExtra({
    required this.info,
    required this.checkoutId,
    required this.phoneNumber,
    required this.paymentMethod,
  });
}

class JunaCheckoutFailedExtra {
  final JunaCheckoutInfo info;
  final String phoneNumber;
  final String paymentMethod;
  final String errorMessage;
  const JunaCheckoutFailedExtra({
    required this.info,
    required this.phoneNumber,
    required this.paymentMethod,
    required this.errorMessage,
  });
}

const _pollInterval = Duration(seconds: 4);
const _maxWait = Duration(minutes: 3);
const _kDefaultFailureMessage =
    'Le paiement a échoué. Vérifiez votre solde et que le réseau choisi correspond bien à votre numéro, puis réessayez.';

class JunaCheckoutProcessingScreen extends ConsumerStatefulWidget {
  final JunaCheckoutProcessingExtra extra;
  const JunaCheckoutProcessingScreen({super.key, required this.extra});

  @override
  ConsumerState<JunaCheckoutProcessingScreen> createState() =>
      _JunaCheckoutProcessingScreenState();
}

class _JunaCheckoutProcessingScreenState
    extends ConsumerState<JunaCheckoutProcessingScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  Timer? _waitTimer;
  bool _checking = false;
  bool _delayed = false;
  bool _finished = false;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _waitTimer = Timer(_maxWait, () {
      if (!mounted || _finished) return;
      _timer?.cancel();
      setState(() => _delayed = true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _poll();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _waitTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    if (_paused) {
      _timer?.cancel();
    } else if (!_finished) {
      _poll();
    }
  }

  void _finish() {
    _finished = true;
    _timer?.cancel();
    _waitTimer?.cancel();
  }

  Future<void> _poll() async {
    if (!mounted || _finished || _checking || _paused) return;
    _timer?.cancel();
    setState(() => _checking = true);
    try {
      final result = await ref
          .read(junaRepositoryProvider)
          .getCheckoutStatus(widget.extra.checkoutId);
      if (!mounted || _finished) return;
      switch (PaymentOutcome.parse(result.status)) {
        case PaymentOutcome.success:
          _finish();
          ref.invalidate(junaPurchasesControllerProvider);
          if (result.purchaseId != null) {
            context.pushReplacement(
                '/juna/checkout/confirmation/${result.purchaseId}');
          } else {
            context.go('/profile/juna');
          }
        case PaymentOutcome.failed:
          _finish();
          final e = widget.extra;
          context.pushReplacement('/juna/checkout/failed',
              extra: JunaCheckoutFailedExtra(
                info: e.info,
                phoneNumber: e.phoneNumber,
                paymentMethod: e.paymentMethod,
                errorMessage: _kDefaultFailureMessage,
              ));
        case PaymentOutcome.processing:
          break;
      }
    } catch (_) {
      // Une erreur réseau ne transforme jamais un paiement incertain en échec.
    } finally {
      if (mounted) setState(() => _checking = false);
      if (!_finished && !_paused && !_delayed) {
        _timer = Timer(_pollInterval, _poll);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.extra;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: 0.08)),
                  child: _delayed && !_checking
                      ? const Icon(Icons.schedule_rounded,
                          size: 36, color: AppColors.primary)
                      : const Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(
                              strokeWidth: 3, color: AppColors.primary),
                        ),
                ),
                const SizedBox(height: 28),
                Text(
                  _delayed ? 'Confirmation en attente' : 'Vérification du paiement',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary),
                ),
                const SizedBox(height: 12),
                Text(
                  _delayed
                      ? "Le paiement n'est pas encore confirmé. Il peut toujours être en cours. Vous pouvez vérifier son état ou revenir plus tard."
                      : "Si une demande apparaît sur votre téléphone, validez-la avec votre code PIN Mobile Money. Nous vérifions la confirmation de votre paiement.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.textSecondary, height: 1.6),
                ),
                const SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      const Text('Montant du pass',
                          style:
                              TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      Text(formatPrice(e.info.amount),
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary)),
                      const SizedBox(height: 4),
                      Text('+${e.phoneNumber}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                if (_delayed) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _checking
                          ? null
                          : () {
                              setState(() => _delayed = false);
                              _poll();
                            },
                      child: Text(_checking
                          ? 'Vérification en cours...'
                          : 'Vérifier le paiement'),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextButton(
                  onPressed: () {
                    _finish();
                    context.go('/profile/juna');
                  },
                  child: const Text('Voir mon Juna'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class JunaCheckoutFailedScreen extends StatelessWidget {
  final JunaCheckoutFailedExtra extra;
  const JunaCheckoutFailedScreen({super.key, required this.extra});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 80),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.error.withValues(alpha: 0.08)),
                child: const Icon(Icons.close_rounded,
                    size: 36, color: AppColors.error),
              ),
              const SizedBox(height: 28),
              const Text('Paiement échoué',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              Text(
                extra.errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    context.pushReplacement(
                      '/juna/checkout/${extra.info.offerId}',
                      extra: JunaCheckoutRetryExtra(
                        clientRequestId: extra.info.clientRequestId,
                        phoneNumber: extra.phoneNumber,
                        paymentMethod: extra.paymentMethod,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Réessayer',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () => context.go('/profile/juna'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border, width: 2),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Voir mon Juna',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
