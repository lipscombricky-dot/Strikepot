import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/bowling.dart';

class LocalStore {
  static const _key = 'strikepot_pots_v1';

  Future<List<Pot>> loadPots() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return _demoPots();
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => Pot.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      return _demoPots();
    }
  }

  Future<void> savePots(List<Pot> pots) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(pots.map((p) => p.toJson()).toList()));
  }

  List<Pot> _demoPots() {
    final pot = Pot(
      id: 'demo-pot-1',
      name: 'Friday Night Scratch Series',
      entryFeeCents: 2000,
      gamesPerEntry: 3,
      payoutPercentages: [60, 30, 10],
      bowlers: [
        Bowler(id: 'b1', name: 'Rick', paid: true),
        Bowler(id: 'b2', name: 'Mike', paid: true),
        Bowler(id: 'b3', name: 'James', paid: true),
        Bowler(id: 'b4', name: 'Andre', paid: false),
      ],
    );
    pot.scores['b1'] = [245, 221, 258];
    pot.scores['b2'] = [233, 225, 241];
    pot.scores['b3'] = [210, 234, 230];
    pot.scores['b4'] = [198, 214, 226];
    return [pot];
  }
}
