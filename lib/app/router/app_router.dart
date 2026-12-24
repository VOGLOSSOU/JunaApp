import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/favorites/presentation/favorites_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/email_verification_screen.dart';
import '../../features/auth/presentation/screens/otp_verification_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/explorer/presentation/screens/explorer_screen.dart';
import '../../features/subscriptions/presentation/screens/subscription_detail_screen.dart';
import '../../features/orders/presentation/screens/orders_screen.dart';
import '../../features/orders/presentation/screens/order_detail_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/account_settings_screen.dart';
import '../../features/auth/presentation/screens/change_password_screen.dart';
import '../../features/profile/presentation/screens/advanced_settings_screen.dart';
import '../../features/profile/presentation/screens/become_provider_screen.dart';
import '../../features/provider_space/presentation/screens/provider_profile_screen.dart';
import '../../features/meals/presentation/screens/meal_detail_screen.dart';
import '../../features/proposals/presentation/screens/compose_proposal_screen.dart';
import '../../features/proposals/presentation/screens/my_proposals_screen.dart';
import '../../features/proposals/presentation/screens/proposal_detail_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/checkout/presentation/screens/checkout_screen.dart';
import '../../features/checkout/presentation/screens/mobile_money_screen.dart';
import '../../features/checkout/presentation/screens/payment_processing_screen.dart';
import '../../features/juna/presentation/screens/juna_offers_screen.dart';
import '../../features/juna/presentation/screens/juna_offer_detail_screen.dart';
import '../../features/juna/presentation/screens/juna_checkout_screen.dart';
import '../../features/juna/presentation/screens/juna_checkout_processing_screen.dart';
import '../../features/juna/presentation/screens/juna_checkout_confirmation_screen.dart';
import '../../features/juna/presentation/screens/juna_hub_screen.dart';
import '../../features/juna/presentation/screens/my_juna_tab_screen.dart';
import '../../features/juna/presentation/screens/juna_purchase_detail_screen.dart';
import '../../features/juna/presentation/screens/juna_order_form_screen.dart';
import '../../features/juna/presentation/screens/juna_order_detail_screen.dart';
import '../shell/main_shell.dart';

// Route names
class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const verifyEmail = '/auth/verify-email';
  static const verifyCode = '/auth/verify-code';
  static const forgotPassword = '/auth/forgot-password';
  static const home = '/home';
  static const explorer = '/explorer';
  static const myJuna = '/mon-juna';
  static const subscriptionDetail = '/subscriptions/:id';
  static const orders = '/orders';
  static const orderDetail = '/orders/:id';
  static const favorites = '/profile/favorites';
  static const profile = '/profile';
  static const accountSettings = '/profile/settings';
  static const advancedSettings = '/profile/advanced';
  static const changePassword = '/profile/change-password';
  static const becomeProvider = '/profile/become-provider';
  static const providerProfile = '/providers/:id';
  static const mealDetail = '/meals/:id';
  static const composeProposal = '/providers/:id/propose';
  static const myProposals = '/proposals';
  static const proposalDetail = '/proposals/:id';
  static const notifications = '/notifications';
  static const checkout = '/checkout/form/:subscriptionId';
  static const checkoutMobileMoney = '/checkout/mobile-money';
  static const checkoutProcessing = '/checkout/processing';
  static const checkoutFailed = '/checkout/failed';

  // ── Le Juna ───────────────────────────────────────────────────────────────
  static const junaOffers = '/juna';
  static const junaOfferDetail = '/juna/:id';
  static const junaCheckout = '/juna/checkout/:offerId';
  static const junaCheckoutProcessing = '/juna/checkout/processing';
  static const junaCheckoutFailed = '/juna/checkout/failed';
  static const junaCheckoutConfirmation = '/juna/checkout/confirmation/:purchaseId';
  static const junaHub = '/profile/juna';
  static const junaPurchaseDetail = '/profile/juna/:purchaseId';
  static const junaOrderForm = '/profile/juna/:purchaseId/order/:mealId';
  static const junaOrderDetail = '/profile/juna/orders/:id';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final isSplash = state.matchedLocation == AppRoutes.splash;
      final isOnboarding = state.matchedLocation == AppRoutes.onboarding;

      // Laisse splash et onboarding passer sans redirect
      if (isSplash || isOnboarding) return null;

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, state) {
          final redirect = state.uri.queryParameters['redirect'];
          return LoginScreen(redirectTo: redirect);
        },
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is EmailVerificationExtra) {
            return EmailVerificationScreen(
              prefillEmail: extra.prefillEmail,
              redirectTo: extra.redirectTo,
            );
          }
          return const EmailVerificationScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.verifyCode,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is! OtpVerificationExtra) return const LoginScreen();
          return OtpVerificationScreen(extra: extra);
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is! RegisterExtra) return const LoginScreen();
          return RegisterScreen(extra: extra);
        },
      ),
      // Shell avec bottom navigation
      ShellRoute(
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, __) => const HomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.myJuna,
            builder: (_, __) => const MyJunaTabScreen(),
          ),
          GoRoute(
            path: AppRoutes.explorer,
            // ?sort=recent : ouvre Explorer trié par les plus récents
            builder: (_, state) => ExplorerScreen(
              initialSort: state.uri.queryParameters['sort'] == 'recent' ? SortOption.newest : null,
            ),
          ),
          GoRoute(
            path: AppRoutes.orders,
            builder: (_, __) => const OrdersScreen(),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (_, __) => const ProfileScreen(),
          ),
        ],
      ),
      // Détail abonnement — hors shell : évite un corps vide quand on y
      // arrive via push() depuis une page qui n'est pas dans le ShellRoute
      // (page repas, page prestataire, propositions, deep link...).
      GoRoute(
        path: AppRoutes.subscriptionDetail,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return SubscriptionDetailScreen(subscriptionId: id);
        },
      ),
      // Détail commande — même raison, hors shell
      GoRoute(
        path: AppRoutes.orderDetail,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return OrderDetailScreen(orderId: id);
        },
      ),
      // Mes propositions (hors shell — navbar intégrée dans la page)
      GoRoute(
        path: AppRoutes.myProposals,
        builder: (_, __) => const MyProposalsScreen(),
      ),
      GoRoute(
        path: AppRoutes.proposalDetail,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return ProposalDetailScreen(proposalId: id);
        },
      ),
      GoRoute(
          path: AppRoutes.favorites,
          builder: (_, __) => const FavoritesScreen()),
      // Sous-pages profil
      GoRoute(
        path: AppRoutes.accountSettings,
        builder: (_, __) => const AccountSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.advancedSettings,
        builder: (_, __) => const AdvancedSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (_, __) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.becomeProvider,
        builder: (_, __) => const BecomeProviderScreen(),
      ),
      GoRoute(
        path: AppRoutes.providerProfile,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return ProviderProfileScreen(providerId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.mealDetail,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return MealDetailScreen(mealId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.composeProposal,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return ComposeProposalScreen(providerId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),
      // ── Checkout ──────────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.checkout,
        builder: (_, state) {
          final id = state.pathParameters['subscriptionId']!;
          return CheckoutScreen(subscriptionId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.checkoutMobileMoney,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is! CheckoutMobileExtra) return const HomeScreen();
          return MobileMoneyScreen(extra: extra);
        },
      ),
      GoRoute(
        path: AppRoutes.checkoutProcessing,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is! PaymentProcessingExtra) return const HomeScreen();
          return PaymentProcessingScreen(extra: extra);
        },
      ),
      GoRoute(
        path: AppRoutes.checkoutFailed,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is! PaymentFailedExtra) return const HomeScreen();
          return PaymentFailedScreen(extra: extra);
        },
      ),
      // ── Le Juna ─────────────────────────────────────────────────────────
      GoRoute(
        path: AppRoutes.junaOffers,
        builder: (_, __) => const JunaOffersScreen(),
      ),
      GoRoute(
        path: AppRoutes.junaOfferDetail,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return JunaOfferDetailScreen(offerId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.junaCheckout,
        builder: (_, state) {
          final offerId = state.pathParameters['offerId']!;
          final extra = state.extra;
          if (extra is JunaCheckoutRetryExtra) {
            return JunaCheckoutScreen(
              offerId: offerId,
              retryClientRequestId: extra.clientRequestId,
              retryPhoneNumber: extra.phoneNumber,
              retryPaymentMethod: extra.paymentMethod,
            );
          }
          return JunaCheckoutScreen(offerId: offerId);
        },
      ),
      GoRoute(
        path: AppRoutes.junaCheckoutProcessing,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is! JunaCheckoutProcessingExtra) return const HomeScreen();
          return JunaCheckoutProcessingScreen(extra: extra);
        },
      ),
      GoRoute(
        path: AppRoutes.junaCheckoutFailed,
        builder: (_, state) {
          final extra = state.extra;
          if (extra is! JunaCheckoutFailedExtra) return const HomeScreen();
          return JunaCheckoutFailedScreen(extra: extra);
        },
      ),
      GoRoute(
        path: AppRoutes.junaCheckoutConfirmation,
        builder: (_, state) {
          final id = state.pathParameters['purchaseId']!;
          return JunaCheckoutConfirmationScreen(purchaseId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.junaHub,
        builder: (_, __) => const JunaHubScreen(),
      ),
      GoRoute(
        path: AppRoutes.junaPurchaseDetail,
        builder: (_, state) {
          final id = state.pathParameters['purchaseId']!;
          return JunaPurchaseDetailScreen(purchaseId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.junaOrderForm,
        builder: (_, state) {
          final purchaseId = state.pathParameters['purchaseId']!;
          final mealId = state.pathParameters['mealId']!;
          return JunaOrderFormScreen(purchaseId: purchaseId, mealId: mealId);
        },
      ),
      GoRoute(
        path: AppRoutes.junaOrderDetail,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          return JunaOrderDetailScreen(orderId: id);
        },
      ),
    ],
  );
});
