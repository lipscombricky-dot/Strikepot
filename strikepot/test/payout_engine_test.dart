import 'package:flutter_test/flutter_test.dart';
import 'package:strikepot/models/bowling.dart';
import 'package:strikepot/services/payout_engine.dart';

void main() {
  test('allocates payout percentages in cents', () {
    final pot = Pot(
      id: 'p', name: 'Test', entryFeeCents: 2000, gamesPerEntry: 3,
      payoutPercentages: [60, 30, 10],
      bowlers: [
        Bowler(id: 'a', name: 'A', paid: true),
        Bowler(id: 'b', name: 'B', paid: true),
        Bowler(id: 'c', name: 'C', paid: true),
      ],
    );
    pot.scores['a'] = [250, 240, 230];
    pot.scores['b'] = [220, 220, 220];
    pot.scores['c'] = [200, 200, 200];
    final payouts = PayoutEngine.calculate(pot);
    expect(payouts.map((p) => p.amountCents).toList(), [3600, 1800, 600]);
    expect(payouts.fold<int>(0, (s, p) => s + p.amountCents), 6000);
  });

  test('splits tied places equally', () {
    final pot = Pot(
      id: 'p', name: 'Tie', entryFeeCents: 1000, gamesPerEntry: 1,
      payoutPercentages: [60, 30, 10],
      bowlers: [
        Bowler(id: 'a', name: 'A', paid: true),
        Bowler(id: 'b', name: 'B', paid: true),
        Bowler(id: 'c', name: 'C', paid: true),
      ],
    );
    pot.scores['a'] = [200];
    pot.scores['b'] = [200];
    pot.scores['c'] = [150];
    final payouts = PayoutEngine.calculate(pot);
    // The 3 entries contribute $30. First and second place combine
    // 60% + 30% ($27), split equally between the tied bowlers.
    expect(payouts[0].amountCents, 1350);
    expect(payouts[1].amountCents, 1350);
    expect(payouts[2].amountCents, 300);
    expect(payouts.fold<int>(0, (sum, payout) => sum + payout.amountCents), 3000);
  });
}
