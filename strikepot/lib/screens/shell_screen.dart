import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../core/theme.dart';
import '../models/bowling.dart';
import '../providers/pot_provider.dart';
import 'dashboard_screen.dart';
import 'pots_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';

class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});
  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  int index = 0;
  final pages = const [
    DashboardScreen(),
    PotsScreen(),
    LeaderboardScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide)
              NavigationRail(
                selectedIndex: index,
                onDestinationSelected: (v) => setState(() => index = v),
                backgroundColor: StrikePotTheme.surface,
                labelType: NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(icon: Icon(Icons.home_outlined), label: Text('Home')),
                  NavigationRailDestination(icon: Icon(Icons.sports_score), label: Text('Pots')),
                  NavigationRailDestination(icon: Icon(Icons.leaderboard_outlined), label: Text('Leaderboard')),
                  NavigationRailDestination(icon: Icon(Icons.person_outline), label: Text('Profile')),
                ],
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: IndexedStack(index: index, children: pages),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide ? null : NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.sports_score), label: 'Pots'),
          NavigationDestination(icon: Icon(Icons.leaderboard_outlined), label: 'Ranks'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
      floatingActionButton: index == 1
          ? FloatingActionButton.extended(
              onPressed: () => _showCreatePot(context),
              icon: const Icon(Icons.add),
              label: const Text('New pot'),
            )
          : null,
    );
  }

  Future<void> _showCreatePot(BuildContext context) async {
    final name = TextEditingController(text: 'New scratch pot');
    final fee = TextEditingController(text: '20');
    final games = TextEditingController(text: '3');
    final percentages = TextEditingController(text: '60,30,10');
    final formKey = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create a pot'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Pot name')),
              TextFormField(controller: fee, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Entry fee (USD)')),
              TextFormField(controller: games, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Games per entry')),
              TextFormField(controller: percentages, decoration: const InputDecoration(labelText: 'Payout percentages (e.g. 60,30,10)')),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final split = percentages.text.split(',').map((e) => int.tryParse(e.trim()) ?? -1).toList();
              if (name.text.trim().isEmpty || (double.tryParse(fee.text) ?? 0) <= 0 ||
                  (int.tryParse(games.text) ?? 0) < 1 || split.isEmpty ||
                  split.any((v) => v < 0) || split.fold<int>(0, (a,b) => a+b) != 100) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check pot details. Payout percentages must total 100%.')));
                return;
              }
              final cents = ((double.parse(fee.text)) * 100).round();
              await ref.read(potListProvider.notifier).addPot(Pot(
                id: const Uuid().v4(),
                name: name.text.trim(),
                entryFeeCents: cents,
                gamesPerEntry: int.parse(games.text),
                payoutPercentages: split,
              ));
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Create pot'),
          ),
        ],
      ),
    );
  }
}
