import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/pot_provider.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pots = ref.watch(potListProvider);
    return pots.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('$e')),
      data: (items) {
        final pot = items.isEmpty ? null : items.first;
        if (pot == null) return const Center(child: Text('Create a pot to see standings.'));
        final ranked = [...pot.bowlers]..sort((a,b) => pot.totalFor(b).compareTo(pot.totalFor(a)));
        return ListView(padding: const EdgeInsets.all(22), children: [
          const Text('LEADERBOARD', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          Text(pot.name, style: const TextStyle(color: StrikePotTheme.muted)),
          const SizedBox(height: 18),
          ...ranked.asMap().entries.map((entry) {
            final i = entry.key;
            final bowler = entry.value;
            return Card(child: ListTile(
              leading: CircleAvatar(
                backgroundColor: i == 0 ? StrikePotTheme.green : StrikePotTheme.surface2,
                foregroundColor: i == 0 ? Colors.black : Colors.white,
                child: Text('${i+1}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
              title: Text(bowler.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text((pot.scores[bowler.id] ?? []).join(' · ')),
              trailing: Text('${pot.totalFor(bowler)}', style: const TextStyle(color: StrikePotTheme.green, fontSize: 19, fontWeight: FontWeight.w900)),
            ));
          }),
        ]);
      },
    );
  }
}
