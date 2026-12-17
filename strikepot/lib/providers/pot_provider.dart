import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import '../models/bowling.dart';
import '../services/local_store.dart';
import '../services/supabase_pot_store.dart';

final localStoreProvider = Provider<LocalStore>((ref) => LocalStore());

final authStateProvider = StreamProvider<AuthState>((ref) {
  if (!AppConfig.supabaseConfigured) return const Stream<AuthState>.empty();
  return Supabase.instance.client.auth.onAuthStateChange;
});

final supabasePotStoreProvider = Provider<SupabasePotStore>((ref) {
  return SupabasePotStore(Supabase.instance.client);
});

final potListProvider = AsyncNotifierProvider<PotListController, List<Pot>>(
  PotListController.new,
);

class PotListController extends AsyncNotifier<List<Pot>> {
  @override
  Future<List<Pot>> build() async {
    final authState = ref.watch(authStateProvider);
    final hasSession = AppConfig.supabaseConfigured &&
        (authState.valueOrNull?.session ??
                Supabase.instance.client.auth.currentSession) !=
            null;

    if (hasSession) {
      return ref.read(supabasePotStoreProvider).loadPots();
    }
    return ref.read(localStoreProvider).loadPots();
  }

  Future<void> _save(List<Pot> pots) async {
    state = AsyncData(pots);
    final hasSession = AppConfig.supabaseConfigured &&
        Supabase.instance.client.auth.currentSession != null;

    if (hasSession) {
      for (final pot in pots) {
        await ref.read(supabasePotStoreProvider).savePot(pot);
      }
    } else {
      await ref.read(localStoreProvider).savePots(pots);
    }
  }

  Future<void> addPot(Pot pot) async {
    final current = state.valueOrNull ?? [];
    final updated = [pot, ...current];
    await _save(updated);
  }

  Future<void> updatePot(Pot pot) async {
    final current = [...(state.valueOrNull ?? [])];
    final index = current.indexWhere((item) => item.id == pot.id);
    if (index >= 0) current[index] = pot;
    await _save(current);
  }
}
