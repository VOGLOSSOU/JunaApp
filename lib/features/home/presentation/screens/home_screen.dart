import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/juna_skeleton.dart';
import '../../../subscriptions/domain/entities/provider_entity.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../auth/presentation/screens/geo_modal.dart';
import '../../../juna/presentation/controllers/juna_offers_controller.dart';
import '../../../juna/presentation/controllers/juna_purchases_controller.dart';
import '../../../notifications/presentation/controllers/notifications_controller.dart';
import '../../../subscriptions/domain/entities/subscription_entity.dart';
import '../../../subscriptions/presentation/widgets/subscription_card.dart';
import '../controllers/home_feed_controller.dart';
import '../controllers/location_controller.dart';
import '../widgets/home_juna_sections.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(junaOffersControllerProvider.notifier).load();
      if (ref.read(authControllerProvider).user != null) {
        ref.read(junaPurchasesControllerProvider.notifier).load();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!mounted) return;
      ref.read(notificationsControllerProvider.notifier).load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final location = ref.watch(locationControllerProvider);
    final unreadCount = ref.watch(unreadCountProvider);
    final feedState = ref.watch(homeFeedProvider);

    final city = location.short.isEmpty ? 'votre ville' : location.short;

    // Après connexion : charge les pass de l'utilisateur pour la carte « Mon Juna »
    ref.listen(authControllerProvider, (prev, next) {
      if (prev?.user == null && next.user != null) {
        ref.read(junaPurchasesControllerProvider.notifier).load();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── APP BAR ───────────────────────────────────────────────────────
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: AppColors.white,
            elevation: 0,
            scrolledUnderElevation: 1,
            titleSpacing: 0,
            title: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${greeting()}${authState.user != null ? ", ${authState.user!.name}" : ""} 👋',
                          style: AppTypography.titleLarge,
                        ),
                        GestureDetector(
                          onTap: () => _showGeoModal(context),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_outlined,
                                  size: 14, color: AppColors.primary),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  location.display,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall
                                      .copyWith(color: AppColors.primary),
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded,
                                  size: 16, color: AppColors.primary),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  authState.user == null
                      ? GestureDetector(
                          onTap: () => context.push(AppRoutes.login),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 9),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.30),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Text(
                              'Se connecter',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        )
                      : Stack(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.notifications_outlined),
                              color: AppColors.textPrimary,
                              onPressed: () =>
                                  context.push(AppRoutes.notifications),
                            ),
                            if (unreadCount > 0)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$unreadCount',
                                      style: AppTypography.labelSmall.copyWith(
                                        color: AppColors.white,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                ],
              ),
            ),
          ),

          // ── BODY ──────────────────────────────────────────────────────────
          _FeedBody(
                  feedState: feedState,
                  location: location,
                  city: city,
                  onRetry: () => ref.read(homeFeedProvider.notifier).load(),
                  onShowGeoModal: () => _showGeoModal(context),
                ),
        ],
      ),
    );
  }

  void _showGeoModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const GeoModal(),
    );
  }
}

// ── Corps en mode feed (sans filtre) ─────────────────────────────────────────

class _FeedBody extends StatelessWidget {
  final HomeFeedState feedState;
  final CityState location;
  final String city;
  final VoidCallback onRetry;
  final VoidCallback onShowGeoModal;

  const _FeedBody({
    required this.feedState,
    required this.location,
    required this.city,
    required this.onRetry,
    required this.onShowGeoModal,
  });

  @override
  Widget build(BuildContext context) {
    final isLoading = feedState.isLoading && feedState.isEmpty;
    final noSubs = feedState.popular.isEmpty &&
        feedState.recent.isEmpty &&
        feedState.providers.isEmpty;

    // Partie abonnements : toujours sous les sections Juna, jamais à leur place
    final List<Widget> subscriptions;
    if (isLoading) {
      subscriptions = [
        const SizedBox(height: AppSpacing.lg),
        _buildRowSkeleton(),
      ];
    } else if (feedState.error != null && feedState.isEmpty) {
      subscriptions = [
        HomeInlineNotice(
          icon: Icons.wifi_off_rounded,
          title: 'Impossible de charger les abonnements',
          text: 'Vérifiez votre connexion et réessayez.',
          actionLabel: 'Réessayer',
          onAction: onRetry,
        ),
      ];
    } else if (location.city.isEmpty) {
      subscriptions = [
        HomeInlineNotice(
          icon: Icons.location_on_outlined,
          title: 'Où êtes-vous ?',
          text: 'Choisissez votre ville pour profiter d’une meilleure expérience.',
          actionLabel: 'Choisir ma ville',
          onAction: onShowGeoModal,
        ),
      ];
    } else if (noSubs) {
      subscriptions = [
        const HomeInlineNotice(
          icon: Icons.storefront_outlined,
          title: 'Pas encore d’abonnement ici',
          text: 'Les prestataires arrivent bientôt dans votre zone. En attendant, le Juna est là.',
        ),
      ];
    } else {
      subscriptions = [
        if (feedState.popular.isNotEmpty || feedState.recent.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          _DiscoverSection(
            popular: feedState.popular,
            recent: feedState.recent,
          ),
        ],
        if (feedState.providers.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xxl),
          _ProvidersSection(
            providers: feedState.providers,
            city: city,
          ),
        ],
      ];
    }

    return SliverPadding(
      padding:
          const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xxxl),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          // ── Le Juna d'abord ──
          const HomeJunaSpotlight(),
          const HomeJunaOffersRail(),
          const HomeJunaDishesRail(),
          // ── Puis les abonnements, au second plan ──
          const HomeSubscriptionsHeader(),
          ...subscriptions,
        ]),
      ),
    );
  }

  Widget _buildRowSkeleton() {
    return SizedBox(
      height: 250,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.only(left: AppSpacing.lg),
        itemCount: 3,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (_, __) =>
            const SizedBox(width: 150, child: JunaSubscriptionCardSkeleton()),
      ),
    );
  }
}

// ── Section prestataires ──────────────────────────────────────────────────────

class _ProvidersSection extends StatelessWidget {
  final List<ProviderEntity> providers;
  final String city;

  const _ProvidersSection({required this.providers, required this.city});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            'Qui cuisine pour vous à $city ?',
            style: AppTypography.headlineMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          // Avatar 64 + nom sur 3 lignes max + note
          height: 136,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.only(left: AppSpacing.lg),
            itemCount: providers.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.lg),
            itemBuilder: (_, i) => _ProviderCard(provider: providers[i]),
          ),
        ),
      ],
    );
  }
}

class _ProviderCard extends StatelessWidget {
  final ProviderEntity provider;
  const _ProviderCard({required this.provider});

  @override
  Widget build(BuildContext context) {
    final imageUrl =
        provider.avatarUrl.isNotEmpty ? provider.avatarUrl : provider.logo;
    final initials = provider.name.isNotEmpty
        ? provider.name
            .substring(0, provider.name.length.clamp(0, 2))
            .toUpperCase()
        : '?';

    return GestureDetector(
      onTap: () => context.push('/providers/${provider.id}'),
      child: SizedBox(
        width: 80,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Avatar + badge vérifié
            Stack(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primarySurface,
                    border: Border.all(color: AppColors.border, width: 1),
                  ),
                  child: ClipOval(
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Center(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                  ),
                ),
                if (provider.isVerified)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.white, width: 2),
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: Colors.white, size: 11),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            // Nom
            Text(
              provider.name,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            // Note (si disponible)
            if (provider.rating > 0) ...[
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.star_rounded,
                      size: 11, color: Color(0xFFFBBF24)),
                  const SizedBox(width: 2),
                  Text(
                    provider.rating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Sous-titre de section (avec trait coloré) ─────────────────────────────────

class _SubSectionHeader extends StatelessWidget {
  final String label;
  const _SubSectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Text(label, style: AppTypography.labelLarge),
    );
  }
}

// ── Section "Découvrir des abonnements" (populaires + récents) ───────────────

class _DiscoverSection extends StatelessWidget {
  final List<SubscriptionEntity> popular;
  final List<SubscriptionEntity> recent;

  const _DiscoverSection({
    required this.popular,
    required this.recent,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Titre principal + lien unique ────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                child: Text(
                  'Abonnements à découvrir',
                  style: AppTypography.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () => context.push(AppRoutes.explorer),
                child: Text(
                  'Voir tout →',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Sous-section : populaires ────────────────────────────────────
        if (popular.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const _SubSectionHeader(label: 'Les plus populaires'),
          const SizedBox(height: AppSpacing.md),
          _HorizontalCardRow(items: popular),
        ],

        // ── Sous-section : récents ───────────────────────────────────────
        if (recent.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          const _SubSectionHeader(label: 'Les plus récents'),
          const SizedBox(height: AppSpacing.md),
          _HorizontalCardRow(items: recent),
        ],
      ],
    );
  }
}

// ── Row horizontal de cartes abonnements ─────────────────────────────────────

class _HorizontalCardRow extends StatefulWidget {
  final List<SubscriptionEntity> items;

  const _HorizontalCardRow({required this.items});

  @override
  State<_HorizontalCardRow> createState() => _HorizontalCardRowState();
}

class _HorizontalCardRowState extends State<_HorizontalCardRow> {
  final _controller = ScrollController();
  bool _showArrow = true;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (!_controller.hasClients) return;
      final atEnd =
          _controller.offset >= _controller.position.maxScrollExtent - 8;
      if (atEnd != !_showArrow) setState(() => _showArrow = !atEnd);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scrollForward(double cardWidth) {
    if (!_controller.hasClients) return;
    _controller.animateTo(
      (_controller.offset + cardWidth + AppSpacing.md).clamp(
        0.0,
        _controller.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final cardWidth = (screenWidth * 0.62).clamp(210.0, 260.0);

    return SizedBox(
      height: subscriptionCardHeight(context,
          hasReviews: widget.items.any((sub) => sub.reviewCount > 0)),
      child: Stack(
        children: [
          ListView.separated(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            padding: const EdgeInsets.only(left: AppSpacing.lg),
            itemCount: widget.items.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (_, i) => SizedBox(
              width: cardWidth,
              child: SubscriptionCardCompact(subscription: widget.items[i]),
            ),
          ),
          // Flèche de scroll
          if (_showArrow && widget.items.length > 2)
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () => _scrollForward(cardWidth),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
