import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/pot_provider.dart';
import 'pot_detail_screen.dart';

class PotsScreen extends ConsumerWidget {
  const PotsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pots = ref.watch(potListProvider);
    return pots.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('$e')),
      data: (items) => ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const Text('POTS', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const Text('Manage entries, scores, and payouts.', style: TextStyle(color: StrikePotTheme.muted)),
          const SizedBox(height: 20),
          ...items.map((pot) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: const CircleAvatar(backgroundColor: Color(0x263ADE80), child: Icon(Icons.emoji_events_outlined, color: StrikePotTheme.green)),
              title: Text(pot.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${pot.bowlers.length} bowlers · ${pot.gamesPerEntry} games · ${pot.payoutPercentages.join('/')} payout'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PotDetailScreen(potId: pot.id))),
            ),
          )),
          if (items.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('Tap New pot to get started.'))),
        ],
      ),
    );
  }
}
