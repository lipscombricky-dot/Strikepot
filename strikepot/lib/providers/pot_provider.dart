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
final supabasePotStoreProvider = Provider<SupabasePotStore>((ref) =>
    SupabasePotStore(Supabase.instance.client));
final potListProvider = AsyncNotifierProvider<PotListController, List<Pot>>(
  PotListController.new,
);

class PotListController extends AsyncNotifier<List<Pot>> {
  @override
  Future<List<Pot>> build() async {
    final authState = ref.watch(authStateProvider);
    final hasSession = AppConfig.supabaseConfigured &&
        (authState.valueOrNull?.session ??
            Supabase.instance.client.auth.currentSession) != null;
    if (!hasSession) return ref.read(localStoreProvider).loadPots();
    final cloud = ref.read(supabasePotStoreProvider);
    final remotePots = await cloud.loadPots();
    if (remotePots.isNotEmpty) return remotePots;
    // Import real local pots on first sign-in; never upload the seeded demo pot.
    final localPots = await ref.read(localStoreProvider).loadPots();
    return cloud.importLocalPots(localPots);
  }

  Future<void> addPot(Pot pot) async {
    final List<Pot> current = state.valueOrNull ?? <Pot>[];
    state = AsyncData([pot, ...current]);
    if (AppConfig.supabaseConfigured &&
        Supabase.instance.client.auth.currentSession != null) {
      await ref.read(supabasePotStoreProvider).savePot(pot);
    } else {
      await ref.read(localStoreProvider).savePots([pot, ...current]);
    }
  }

  Future<void> updatePot(Pot pot) async {
    final current = [...(state.valueOrNull ?? [])];
    final index = current.indexWhere((item) => item.id == pot.id);
    if (index >= 0) current[index] = pot;
    state = AsyncData(current);
    if (AppConfig.supabaseConfigured &&
        Supabase.instance.client.auth.currentSession != null) {
      await ref.read(supabasePotStoreProvider).savePot(pot);
    } else {
      await ref.read(localStoreProvider).savePots(current);
    }
  }
}