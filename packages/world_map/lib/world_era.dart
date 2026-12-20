/// Visual age of the illustrated world. Generation data stays the same.
enum WorldEra {
  modern,
  fantasy,
  galactic,
  sandEmpire,
  steampunk;

  bool get isFantasy => this == WorldEra.fantasy;
  bool get isGalactic => this == WorldEra.galactic;
  bool get isSandEmpire => this == WorldEra.sandEmpire;
  bool get isSteampunk => this == WorldEra.steampunk;
  bool get isModern => this == WorldEra.modern;

  String get label => switch (this) {
    WorldEra.modern => 'Modern',
    WorldEra.fantasy => 'Fantasy',
    WorldEra.galactic => 'Galactic',
    WorldEra.sandEmpire => 'Sand Empire',
    WorldEra.steampunk => 'Steampunk',
  };

  static WorldEra parse(String? raw) {
    for (final era in WorldEra.values) {
      if (era.name == raw) return era;
    }
    return WorldEra.modern;
  }
}
