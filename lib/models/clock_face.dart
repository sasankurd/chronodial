/// Watch faces available in Desk Clock mode.
enum ClockFace {
  classic('Classic', 'CLASSIC'),
  digital('Digital', 'DIGITAL'),
  oldMoney('Old Money', 'OLD MONEY');

  const ClockFace(this.label, this.shortLabel);

  final String label;
  final String shortLabel;

  static ClockFace fromName(String? name) => ClockFace.values.firstWhere(
        (f) => f.name == name,
        orElse: () => ClockFace.classic,
      );
}

/// How much of the running stopwatch the Blind Stop game shows.
enum GameDifficulty {
  glimpse('GLIMPSE', 'Visible for 3s'),
  hidden('HIDDEN', 'Hidden from start'),
  blind('BLIND', 'No hints at all');

  const GameDifficulty(this.label, this.description);

  final String label;
  final String description;

  /// Seconds the running time stays visible before it hides.
  int get visibleSeconds => this == GameDifficulty.glimpse ? 3 : 0;

  static GameDifficulty fromName(String? name) => GameDifficulty.values.firstWhere(
        (d) => d.name == name,
        orElse: () => GameDifficulty.hidden,
      );
}
