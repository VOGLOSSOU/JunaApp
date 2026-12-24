import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/errors/app_exception.dart';
import '../../data/repositories/juna_repository.dart';
import '../../domain/entities/juna_order_entity.dart';

class JunaOrdersState {
  final List<JunaOrderEntity> items;
  final bool isLoading;
  final AppException? error;

  const JunaOrdersState({
    this.items = const [],
    this.isLoading = false,
    this.error,
  });

  JunaOrdersState copyWith({
    List<JunaOrderEntity>? items,
    bool? isLoading,
    AppException? error,
    bool clearError = false,
  }) {
    return JunaOrdersState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class JunaOrdersController extends StateNotifier<JunaOrdersState> {
  final JunaRepository _repo;
  int _loadVersion = 0;

  JunaOrdersController(this._repo) : super(const JunaOrdersState());

  Future<void> load({bool forceRefresh = false}) async {
    if (!forceRefresh && state.items.isNotEmpty) return;
    final version = ++_loadVersion;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repo.getMyOrders();
      if (!mounted || version != _loadVersion) return;
      state = state.copyWith(items: items, isLoading: false);
    } catch (e) {
      if (!mounted || version != _loadVersion) return;
      state = state.copyWith(isLoading: false, error: extractException(e));
    }
  }
}

final junaOrdersControllerProvider =
    StateNotifierProvider<JunaOrdersController, JunaOrdersState>((ref) {
  return JunaOrdersController(ref.read(junaRepositoryProvider));
});

final junaOrderByIdProvider = FutureProvider.autoDispose
    .family<JunaOrderEntity, String>((ref, id) async {
  return ref.watch(junaRepositoryProvider).getOrderById(id);
});
