class Bowler {
  Bowler({required this.id, required this.name, this.paid = false});
  final String id;
  String name;
  bool paid;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'paid': paid};
  factory Bowler.fromJson(Map<String, dynamic> json) => Bowler(
    id: json['id'] as String,
    name: json['name'] as String,
    paid: json['paid'] as bool? ?? false,
  );
}

class Pot {
  Pot({
    required this.id,
    required this.name,
    required this.entryFeeCents,
    required this.gamesPerEntry,
    required this.payoutPercentages,
    List<Bowler>? bowlers,
    this.completed = false,
  }) : bowlers = bowlers ?? [];

  final String id;
  String name;
  int entryFeeCents;
  int gamesPerEntry;
  List<int> payoutPercentages;
  List<Bowler> bowlers;
  bool completed;
  final Map<String, List<int>> scores = {};

  int get collectedCents =>
      bowlers.where((b) => b.paid).length * entryFeeCents;

  int totalFor(Bowler bowler) =>
      (scores[bowler.id] ?? const <int>[]).fold(0, (a, b) => a + b);

  bool get hasScores => scores.values.any((s) => s.isNotEmpty);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'entryFeeCents': entryFeeCents,
    'gamesPerEntry': gamesPerEntry,
    'payoutPercentages': payoutPercentages,
    'bowlers': bowlers.map((b) => b.toJson()).toList(),
    'completed': completed,
    'scores': scores,
  };

  factory Pot.fromJson(Map<String, dynamic> json) {
    final pot = Pot(
      id: json['id'] as String,
      name: json['name'] as String,
      entryFeeCents: json['entryFeeCents'] as int,
      gamesPerEntry: json['gamesPerEntry'] as int? ?? 3,
      payoutPercentages: (json['payoutPercentages'] as List<dynamic>)
          .map((e) => e as int).toList(),
      bowlers: (json['bowlers'] as List<dynamic>? ?? [])
          .map((e) => Bowler.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      completed: json['completed'] as bool? ?? false,
    );
    final rawScores = json['scores'] as Map<String, dynamic>? ?? {};
    for (final entry in rawScores.entries) {
      pot.scores[entry.key] =
          (entry.value as List<dynamic>).map((e) => e as int).toList();
    }
    return pot;
  }
}
