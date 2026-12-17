import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/bowling.dart';

class SupabasePotStore {
  SupabasePotStore(this._client);
  final SupabaseClient _client;
  String? _eventId;
  String? _ownerId;

  Future<String> _getOrCreateEventId() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in to use StrikePot cloud sync.');
    if (_eventId != null && _ownerId == user.id) return _eventId!;
    await _client.from('profiles').upsert({
      'id': user.id,
      'display_name': user.email?.split('@').first ?? 'StrikePot bowler',
    });
    final org = await _client.from('organizations').select('id')
        .eq('owner_id', user.id).maybeSingle();
    final organizationId = org == null
        ? (await _client.from('organizations').insert({
            'name': 'My StrikePot', 'owner_id': user.id,
          }).select('id').single())['id'] as String
        : org['id'] as String;
    final event = await _client.from('events').select('id')
        .eq('organization_id', organizationId)
        .eq('name', 'My Bowling Pots').maybeSingle();
    _eventId = event == null
        ? (await _client.from('events').insert({
            'organization_id': organizationId, 'name': 'My Bowling Pots',
            'status': 'open', 'created_by': user.id,
          }).select('id').single())['id'] as String
        : event['id'] as String;
    _ownerId = user.id;
    return _eventId!;
  }

  Future<List<Pot>> loadPots() async {
    final eventId = await _getOrCreateEventId();
    final potRows = await _client.from('pots').select()
        .eq('event_id', eventId).order('created_at', ascending: false);
    if (potRows.isEmpty) return [];
    final potIds = potRows.map((row) => row['id'] as String).toList();
    final entries = await _client.from('pot_entries')
        .select('id,pot_id,participant_id,payment_status')
        .inFilter('pot_id', potIds);
    final participantIds = entries.map((r) => r['participant_id'] as String)
        .toSet().toList();
    final participants = participantIds.isEmpty ? <dynamic>[] :
        await _client.from('event_participants').select('id,display_name')
            .inFilter('id', participantIds);
    final names = <String, String>{
      for (final row in participants) row['id'] as String: row['display_name'] as String,
    };
    final entryIds = entries.map((r) => r['id'] as String).toList();
    final scores = entryIds.isEmpty ? <dynamic>[] :
        await _client.from('game_scores').select('entry_id,game_number,score')
            .inFilter('entry_id', entryIds);
    final scoresByEntry = <String, Map<int, int>>{};
    for (final row in scores) {
      scoresByEntry.putIfAbsent(row['entry_id'] as String, () => {})
          [row['game_number'] as int] = row['score'] as int;
    }
    final entriesByPot = <String, List<dynamic>>{};
    for (final row in entries) {
      entriesByPot.putIfAbsent(row['pot_id'] as String, () => []).add(row);
    }
    return potRows.map<Pot>((row) {
      final id = row['id'] as String;
      final bowlers = <Bowler>[];
      final pot = Pot(
        id: id, name: row['name'] as String,
        entryFeeCents: row['entry_fee_cents'] as int,
        gamesPerEntry: row['games_per_entry'] as int,
        payoutPercentages: (row['payout_percentages'] as List<dynamic>)
            .map((v) => (v as num).toInt()).toList(),
        bowlers: bowlers, completed: row['status'] == 'completed',
      );
      for (final entry in entriesByPot[id] ?? const []) {
        final participantId = entry['participant_id'] as String;
        final bowler = Bowler(id: participantId,
          name: names[participantId] ?? 'Unknown bowler',
          paid: entry['payment_status'] == 'paid');
        bowlers.add(bowler);
        final gameScores = scoresByEntry[entry['id'] as String] ?? {};
        if (gameScores.isNotEmpty) {
          final ordered = List<int>.filled(pot.gamesPerEntry, 0);
          for (final score in gameScores.entries) {
            if (score.key >= 1 && score.key <= ordered.length) ordered[score.key - 1] = score.value;
          }
          pot.scores[bowler.id] = ordered;
        }
      }
      return pot;
    }).toList();
  }

  Future<List<Pot>> importLocalPots(List<Pot> localPots) async {
    final imported = <Pot>[];
    for (final local in localPots.where((p) => p.id != 'demo-pot-1')) {
      final ids = <String, String>{};
      final bowlers = local.bowlers.map((b) {
        final id = const Uuid().v4();
        ids[b.id] = id;
        return Bowler(id: id, name: b.name, paid: b.paid);
      }).toList();
      final cloudPot = Pot(id: const Uuid().v4(), name: local.name,
        entryFeeCents: local.entryFeeCents, gamesPerEntry: local.gamesPerEntry,
        payoutPercentages: List<int>.from(local.payoutPercentages),
        bowlers: bowlers, completed: local.completed);
      for (final item in local.scores.entries) {
        final id = ids[item.key];
        if (id != null) cloudPot.scores[id] = List<int>.from(item.value);
      }
      await savePot(cloudPot);
      imported.add(cloudPot);
    }
    return imported;
  }

  Future<void> savePot(Pot pot) async {
    final eventId = await _getOrCreateEventId();
    await _client.from('pots').upsert({
      'id': pot.id, 'event_id': eventId, 'name': pot.name,
      'entry_fee_cents': pot.entryFeeCents, 'games_per_entry': pot.gamesPerEntry,
      'scoring_type': 'scratch', 'payout_percentages': pot.payoutPercentages,
      'status': pot.completed ? 'completed' : 'open',
    });
    for (final bowler in pot.bowlers) {
      await _client.from('event_participants').upsert({
        'id': bowler.id, 'event_id': eventId, 'display_name': bowler.name,
        'status': 'registered',
      });
      final entry = await _client.from('pot_entries').upsert({
        'pot_id': pot.id, 'participant_id': bowler.id,
        'payment_status': bowler.paid ? 'paid' : 'pending',
      }, onConflict: 'pot_id,participant_id').select('id').single();
      final entryId = entry['id'] as String;
      final scores = pot.scores[bowler.id] ?? const <int>[];
      final rows = <Map<String, dynamic>>[];
      final staleGameNumbers = <int>[];
      for (var i = 0; i < pot.gamesPerEntry; i++) {
        if (i < scores.length && scores[i] >= 0 && scores[i] <= 300) {
          rows.add({
            'entry_id': entryId, 'game_number': i + 1, 'score': scores[i],
            'updated_by': _client.auth.currentUser?.id,
          });
        } else {
          staleGameNumbers.add(i + 1);
        }
      }

      // Write valid scores first. If this request fails, existing scores remain
      // untouched. Only after a successful upsert do we remove cleared/invalid
      // game slots, so a failed save cannot erase a bowler's previous scores.
      if (rows.isNotEmpty) {
        await _client.from('game_scores').upsert(
          rows,
          onConflict: 'entry_id,game_number',
        );
      }
      if (staleGameNumbers.isNotEmpty) {
        await _client.from('game_scores').delete()
            .eq('entry_id', entryId)
            .inFilter('game_number', staleGameNumbers);
      }
    }
  }
}
