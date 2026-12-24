import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/errors/app_exception.dart';
import '../../data/repositories/juna_repository.dart';
import '../../domain/entities/juna_purchase_entity.dart';

class JunaPurchasesState {
  final List<JunaPurchaseEntity> items;
  final bool isLoading;
  final AppException? error;

  const JunaPurchasesState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  JunaPurchasesState copyWith({
    List<JunaPurchaseEntity>? items,
    bool? isLoading,
    AppException? error,
    bool clearError = false,
  }) {
    return JunaPurchasesState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class JunaPurchasesController extends StateNotifier<JunaPurchasesState> {
  final JunaRepository _repo;
  int _loadVersion = 0;

  JunaPurchasesController(this._repo) : super(const JunaPurchasesState());

  Future<void> load({bool forceRefresh = false}) async {
    if (!forceRefresh && state.items.isNotEmpty) return;
    final version = ++_loadVersion;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repo.getMyPurchases();
      if (!mounted || version != _loadVersion) return;
      state = state.copyWith(items: items, isLoading: false);
    } catch (e) {
      if (!mounted || version != _loadVersion) return;
      state = state.copyWith(isLoading: false, error: extractException(e));
    }
  }
}

final junaPurchasesControllerProvider =
    StateNotifierProvider<JunaPurchasesController, JunaPurchasesState>((ref) {
  return JunaPurchasesController(ref.read(junaRepositoryProvider));
});

final junaActivePurchasesProvider = Provider<List<JunaPurchaseEntity>>((ref) {
  return ref
      .watch(junaPurchasesControllerProvider)
      .items
      .where((p) => p.canOrder)
      .toList();
});

// Pas de cache : le solde change à chaque commande. Toujours un fetch frais.
final junaPurchaseDetailProvider = FutureProvider.autoDispose
    .family<JunaPurchaseEntity, String>((ref, id) async {
  return ref.watch(junaRepositoryProvider).getPurchaseById(id);
});
