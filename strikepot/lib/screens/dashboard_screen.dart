import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../providers/pot_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pots = ref.watch(potListProvider);
    return pots.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Unable to load pots: $e')),
      data: (items) {
        final active = items.where((p) => !p.completed).length;
        final collected = items.fold<int>(0, (sum, p) => sum + p.collectedCents);
        final bowlers = items.fold<int>(0, (sum, p) => sum + p.bowlers.length);
        return ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: StrikePotTheme.green.withOpacity(.14), borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.sports_bowling, color: StrikePotTheme.green, size: 28),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('STRIKEPOT', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                Text('Your game. Your pots. Your payouts.', style: TextStyle(color: StrikePotTheme.muted, fontSize: 12)),
              ])),
              IconButton(onPressed: () => ref.invalidate(potListProvider), icon: const Icon(Icons.refresh)),
            ]),
            const SizedBox(height: 28),
            const Text('YOUR BOWLING NIGHT', style: TextStyle(color: StrikePotTheme.muted, letterSpacing: 1.4, fontSize: 11, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 3 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                _StatCard(label: 'Active pots', value: '$active', icon: Icons.bolt, color: StrikePotTheme.green),
                _StatCard(label: 'Tracked bowlers', value: '$bowlers', icon: Icons.groups, color: Colors.lightBlueAccent),
                _StatCard(label: 'Collected', value: '\$${(collected / 100).toStringAsFixed(2)}', icon: Icons.account_balance_wallet_outlined, color: Colors.amber),
              ],
            ),
            const SizedBox(height: 28),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('ACTIVE POTS', style: TextStyle(color: StrikePotTheme.muted, letterSpacing: 1.4, fontSize: 11, fontWeight: FontWeight.bold)),
              Text('${items.length} total', style: const TextStyle(color: StrikePotTheme.muted, fontSize: 12)),
            ]),
            const SizedBox(height: 10),
            if (items.isEmpty)
              const _EmptyCard()
            else
              ...items.take(4).map((pot) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0x263ADE80), child: Icon(Icons.sports_bowling, color: StrikePotTheme.green)),
                  title: Text(pot.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${pot.bowlers.length} bowlers · ${pot.gamesPerEntry} games · \$${(pot.entryFeeCents/100).toStringAsFixed(2)} entry'),
                  trailing: Text('\$${(pot.collectedCents/100).toStringAsFixed(0)}', style: const TextStyle(color: StrikePotTheme.green, fontWeight: FontWeight.bold)),
                ),
              )),
            const SizedBox(height: 20),
            const Text('QUICK TIP', style: TextStyle(color: StrikePotTheme.muted, letterSpacing: 1.4, fontSize: 11, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Card(child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.lightbulb_outline, color: StrikePotTheme.green),
                SizedBox(width: 12),
                Expanded(child: Text('Create a pot, add your bowlers, mark entries as paid, then enter scores. StrikePot handles the series totals, standings, and payout math.')),
              ]),
            )),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  final String label, value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Icon(icon, color: color),
      Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
      Text(label, style: const TextStyle(color: StrikePotTheme.muted, fontSize: 12)),
    ]),
  ));
}
class _EmptyCard extends StatelessWidget {
  const _EmptyCard();
  @override
  Widget build(BuildContext context) => const Card(child: Padding(
    padding: EdgeInsets.all(22),
    child: Text('No pots yet. Open Pots and create your first bowling pot.'),
  ));
}
