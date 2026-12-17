import '../models/bowling.dart';

class PayoutLine {
  const PayoutLine(this.place, this.bowlerName, this.amountCents);
  final int place;
  final String bowlerName;
  final int amountCents;
}

class PayoutEngine {
  /// Allocates prize money in integer cents. Tied positions split the
  /// combined value of the positions they occupy.
  static List<PayoutLine> calculate(Pot pot) {
    final eligible = pot.bowlers
        .where((b) => b.paid && (pot.scores[b.id]?.isNotEmpty ?? false))
        .toList()
      ..sort((a, b) => pot.totalFor(b).compareTo(pot.totalFor(a)));

    final pool = pot.collectedCents;
    final percentages = pot.payoutPercentages;
    if (percentages.isEmpty || percentages.fold<int>(0, (a, b) => a + b) != 100) {
      return [];
    }

    final placeAmounts = <int>[];
    var allocated = 0;
    for (var i = 0; i < percentages.length; i++) {
      final amount = i == percentages.length - 1
          ? pool - allocated
          : (pool * percentages[i] ~/ 100);
      placeAmounts.add(amount);
      allocated += amount;
    }

    final result = <PayoutLine>[];
    var index = 0;
    var place = 1;
    while (index < eligible.length && place <= placeAmounts.length) {
      final score = pot.totalFor(eligible[index]);
      var end = index + 1;
      while (end < eligible.length && pot.totalFor(eligible[end]) == score) {
        end++;
      }
      final tieCount = end - index;
      var combined = 0;
      for (var p = place; p < place + tieCount && p <= placeAmounts.length; p++) {
        combined += placeAmounts[p - 1];
      }
      final each = tieCount == 0 ? 0 : combined ~/ tieCount;
      var remainder = tieCount == 0 ? 0 : combined % tieCount;
      for (var j = index; j < end; j++) {
        final amount = each + (remainder > 0 ? 1 : 0);
        if (remainder > 0) remainder--;
        result.add(PayoutLine(place, eligible[j].name, amount));
      }
      index = end;
      place += tieCount;
    }
    return result;
  }
}
