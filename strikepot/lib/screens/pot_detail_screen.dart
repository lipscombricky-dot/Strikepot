import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/theme.dart';
import '../models/bowling.dart';
import '../providers/pot_provider.dart';
import '../services/payout_engine.dart';

class PotDetailScreen extends ConsumerWidget {
  const PotDetailScreen({super.key, required this.potId});
  final String potId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncPots = ref.watch(potListProvider);
    return asyncPots.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, st) => Scaffold(body: Center(child: Text('$e'))),
      data: (pots) {
        final pot = pots.firstWhere((p) => p.id == potId);
        final ranked = [...pot.bowlers]..sort((a,b) => pot.totalFor(b).compareTo(pot.totalFor(a)));
        final payouts = PayoutEngine.calculate(pot);
        return Scaffold(
          appBar: AppBar(title: Text(pot.name), actions: [
            IconButton(icon: const Icon(Icons.person_add_alt_1), tooltip: 'Add bowler', onPressed: () => _addBowler(context, ref, pot)),
          ]),
          body: ListView(padding: const EdgeInsets.all(18), children: [
            Row(children: [
              Expanded(child: _metric('ENTRY', '\$${(pot.entryFeeCents/100).toStringAsFixed(2)}')),
              Expanded(child: _metric('COLLECTED', '\$${(pot.collectedCents/100).toStringAsFixed(2)}')),
              Expanded(child: _metric('GAMES', '${pot.gamesPerEntry}')),
            ]),
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('BOWLERS & SCORES', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
              TextButton.icon(onPressed: () => _addBowler(context, ref, pot), icon: const Icon(Icons.add), label: const Text('Add')),
            ]),
            ...ranked.map((bowler) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  Row(children: [
                    CircleAvatar(radius: 16, backgroundColor: StrikePotTheme.surface2, child: Text(bowler.name.isEmpty ? '?' : bowler.name[0].toUpperCase())),
                    const SizedBox(width: 10),
                    Expanded(child: Text(bowler.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                    Text('${pot.totalFor(bowler)}', style: const TextStyle(color: StrikePotTheme.green, fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: bowler.paid ? 'Mark unpaid' : 'Mark paid',
                      onPressed: () async {
                        bowler.paid = !bowler.paid;
                        await ref.read(potListProvider.notifier).updatePot(pot);
                      },
                      icon: Icon(bowler.paid ? Icons.check_circle : Icons.pending_outlined, color: bowler.paid ? StrikePotTheme.green : Colors.amber),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: List.generate(pot.gamesPerEntry, (i) {
                    final scores = pot.scores[bowler.id] ?? [];
                    final controller = TextEditingController(text: i < scores.length ? '${scores[i]}' : '');
                    return Expanded(child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: TextField(
                        controller: controller,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(labelText: 'G${i+1}', hintText: '0'),
                        onSubmitted: (value) async {
                          final score = int.tryParse(value);
                          if (score == null || score < 0 || score > 300) return;
                          final list = [...(pot.scores[bowler.id] ?? List<int>.filled(pot.gamesPerEntry, 0))];
                          while (list.length < pot.gamesPerEntry) { list.add(0); }
                          list[i] = score;
                          pot.scores[bowler.id] = list;
                          await ref.read(potListProvider.notifier).updatePot(pot);
                        },
                      ),
                    ));
                  })),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('SERIES TOTAL', style: TextStyle(
                        color: StrikePotTheme.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      )),
                      Text(
                        '${pot.totalFor(bowler)}',
                        style: const TextStyle(
                          color: StrikePotTheme.green,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Press Enter after each game score to save it.',
                      style: TextStyle(color: StrikePotTheme.muted, fontSize: 11),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(alignment: Alignment.centerRight, child: Text(bowler.paid ? 'ENTRY PAID' : 'PAYMENT PENDING', style: TextStyle(fontSize: 10, letterSpacing: 1, color: bowler.paid ? StrikePotTheme.green : Colors.amber))),
                ]),
              ),
            )),
            const SizedBox(height: 20),
            const Text('PAYOUT PREVIEW', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
            const SizedBox(height: 8),
            if (payouts.isEmpty)
              const Text('Mark entries paid and enter scores to calculate payouts.', style: TextStyle(color: StrikePotTheme.muted))
            else
              ...payouts.map((line) => Card(child: ListTile(
                leading: CircleAvatar(backgroundColor: StrikePotTheme.surface2, child: Text('${line.place}')),
                title: Text(line.bowlerName),
                trailing: Text('\$${(line.amountCents/100).toStringAsFixed(2)}', style: const TextStyle(color: StrikePotTheme.green, fontWeight: FontWeight.bold)),
              ))),
          ]),
        );
      },
    );
  }

  Widget _metric(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: StrikePotTheme.muted, fontSize: 10, letterSpacing: 1)),
    const SizedBox(height: 4),
    Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
  ]);

  Future<void> _addBowler(BuildContext context, WidgetRef ref, Pot pot) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add bowler'),
        content: TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'Bowler name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Add')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      pot.bowlers.add(Bowler(id: const Uuid().v4(), name: name));
      await ref.read(potListProvider.notifier).updatePot(pot);
    }
  }
}
