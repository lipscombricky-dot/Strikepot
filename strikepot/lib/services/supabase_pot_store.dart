import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/bowling.dart';

/// Persists StrikePot pots in the existing organization/event schema.
/// The signed-in user's organization is isolated by the database RLS policies.
class SupabasePotStore {
  SupabasePotStore(this._client);

  final SupabaseClient _client;
  String? _eventId;

  Future<String> _getOrCreateEventId() async {
    if (_eventId != null) return _eventId!;

    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Sign in to use StrikePot cloud sync.');
    }

    await _client.from('profiles').upsert({
      'id': user.id,
      'display_name': user.email?.split('@').first ?? 'StrikePot bowler',
    });

    final existingOrg = await _client
        .from('organizations')
        .select('id')
        .eq('owner_id', user.id)
        .maybeSingle();

    final organizationId = existingOrg == null
        ? (await _client.from('organizations').insert({
            'name': 'My StrikePot',
            'owner_id': user.id,
          }).select('id').single())['id'] as String
        : existingOrg['id'] as String;

    final existingEvent = await _client
        .from('events')
        .select('id')
        .eq('organization_id', organizationId)
        .eq('name', 'My Bowling Pots')
        .maybeSingle();

    _eventId = existingEvent == null
        ? (await _client.from('events').insert({
            'organization_id': organizationId,
            'name': 'My Bowling Pots',
            'status': 'open',
            'created_by': user.id,
          }).select('id').single())['id'] as String
        : existingEvent['id'] as String;

    return _eventId!;
  }

  Future<List<Pot>> loadPots() async {
    final eventId = await _getOrCreateEventId();
    final potRows = await _client
        .from('pots')
        .select()
        .eq('event_id', eventId)
        .order('created_at', ascending: false);

    if (potRows.isEmpty) return [];

    final potIds = potRows.map((row) => row['id'] as String).toList();
    final entryRows = await _client
        .from('pot_entries')
        .select('id,pot_id,participant_id,payment_status')
        .inFilter('pot_id', potIds);

    final participantIds = entryRows
        .map((row) => row['participant_id'] as String)
        .toSet()
        .toList();

    final participantRows = participantIds.isEmpty
        ? <dynamic>[]
        : await _client
            .from('event_participants')
            .select('id,display_name')
            .inFilter('id', participantIds);

    final participantNames = <String, String>{
      for (final row in participantRows)
        row['id'] as String: row['display_name'] as String,
    };

    final entryIds = entryRows.map((row) => row['id'] as String).toList();
    final scoreRows = entryIds.isEmpty
        ? <dynamic>[]
        : await _client
            .from('game_scores')
            .select('entry_id,game_number,score')
            .inFilter('entry_id', entryIds);

    final scoresByEntry = <String, Map<int, int>>{};
    for (final row in scoreRows) {
      final entryId = row['entry_id'] as String;
      scoresByEntry.putIfAbsent(entryId, () => {})[
          row['game_number'] as int] = row['score'] as int;
    }

    final entriesByPot = <String, List<dynamic>>{};
    for (final row in entryRows) {
      entriesByPot.putIfAbsent(row['pot_id'] as String, () => []).add(row);
    }

    return potRows.map<Pot>((row) {
      final potId = row['id'] as String;
      final bowlers = <Bowler>[];
      final pot = Pot(
        id: potId,
        name: row['name'] as String,
        entryFeeCents: row['entry_fee_cents'] as int,
        gamesPerEntry: row['games_per_entry'] as int,
        payoutPercentages: (row['payout_percentages'] as List<dynamic>)
            .map((value) => (value as num).toInt())
            .toList(),
        bowlers: bowlers,
        completed: row['status'] == 'completed',
      );

      for (final entry in entriesByPot[potId] ?? const []) {
        final participantId = entry['participant_id'] as String;
        final bowler = Bowler(
          id: participantId,
          name: participantNames[participantId] ?? 'Unknown bowler',
          paid: entry['payment_status'] == 'paid',
        );
        bowlers.add(bowler);

        final gameScores = scoresByEntry[entry['id'] as String] ?? {};
        if (gameScores.isNotEmpty) {
          final ordered = List<int>.filled(pot.gamesPerEntry, 0);
          for (final score in gameScores.entries) {
            if (score.key >= 1 && score.key <= ordered.length) {
              ordered[score.key - 1] = score.value;
            }
          }
          pot.scores[bowler.id] = ordered;
        }
      }
      return pot;
    }).toList();
  }

  Future<void> savePot(Pot pot) async {
    final eventId = await _getOrCreateEventId();

    await _client.from('pots').upsert({
      'id': pot.id,
      'event_id': eventId,
      'name': pot.name,
      'entry_fee_cents': pot.entryFeeCents,
      'games_per_entry': pot.gamesPerEntry,
      'scoring_type': 'scratch',
      'payout_percentages': pot.payoutPercentages,
      'status': pot.completed ? 'completed' : 'open',
    });

    for (final bowler in pot.bowlers) {
      // Bowler IDs are UUIDs generated by the app and reused as participant IDs.
      await _client.from('event_participants').upsert({
        'id': bowler.id,
        'event_id': eventId,
        'display_name': bowler.name,
        'status': 'registered',
      });

      final entry = await _client.from('pot_entries').upsert({
        'pot_id': pot.id,
        'participant_id': bowler.id,
        'payment_status': bowler.paid ? 'paid' : 'pending',
      }, onConflict: 'pot_id,participant_id').select('id').single();

      final entryId = entry['id'] as String;
      await _client.from('game_scores').delete().eq('entry_id', entryId);

      final scores = pot.scores[bowler.id] ?? const <int>[];
      if (scores.isNotEmpty) {
        final rows = <Map<String, dynamic>>[];
        for (var index = 0; index < scores.length && index < pot.gamesPerEntry; index++) {
          final score = scores[index];
          if (score >= 0 && score <= 300) {
            rows.add({
              'entry_id': entryId,
              'game_number': index + 1,
              'score': score,
              'updated_by': _client.auth.currentUser?.id,
            });
          }
        }
        if (rows.isNotEmpty) {
          await _client.from('game_scores').insert(rows);
        }
      }
    }
  }
}
