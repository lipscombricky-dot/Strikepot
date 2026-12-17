import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/bowling.dart';
import '../services/local_store.dart';

final localStoreProvider = Provider<LocalStore>((ref) => LocalStore());

final potListProvider = AsyncNotifierProvider<PotListController, List<Pot>>(
  PotListController.new,
);

class PotListController extends AsyncNotifier<List<Pot>> {
  @override
  Future<List<Pot>> build() => ref.read(localStoreProvider).loadPots();

  Future<void> _save(List<Pot> pots) async {
    state = AsyncData(pots);
    await ref.read(localStoreProvider).savePots(pots);
  }

  Future<void> addPot(Pot pot) async {
    final current = state.valueOrNull ?? [];
    await _save([pot, ...current]);
  }

  Future<void> updatePot(Pot pot) async {
    final current = [...(state.valueOrNull ?? [])];
    final index = current.indexWhere((p) => p.id == pot.id);
    if (index >= 0) current[index] = pot;
    await _save(current);
  }
}
