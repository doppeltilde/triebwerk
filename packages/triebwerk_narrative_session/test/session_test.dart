import 'package:triebwerk_narrative_session/triebwerk_narrative_session.dart';
import 'package:test/test.dart';

WorldCatalog _catalog() {
  return WorldCatalog(
    seed: 1,
    places: {
      'world': const PlaceDef(
        id: 'world',
        name: 'World',
        kind: 'world',
        description: 'Root.',
        links: [],
      ),
      'square': const PlaceDef(
        id: 'square',
        name: 'Square',
        kind: 'town',
        description: 'A square.',
        parentId: 'world',
        links: [
          LinkDef(to: 'shop', minutes: 5, label: 'Shop'),
          LinkDef(to: 'home', minutes: 4, label: 'Home'),
        ],
      ),
      'shop': const PlaceDef(
        id: 'shop',
        name: 'Shop',
        kind: 'shop',
        description: 'A shop.',
        parentId: 'square',
        hours: Hours(open: 8 * 60, close: 18 * 60),
        links: [LinkDef(to: 'square', minutes: 5, label: 'Square')],
      ),
      'home': const PlaceDef(
        id: 'home',
        name: 'Home',
        kind: 'home',
        description: 'Home.',
        parentId: 'square',
        links: [LinkDef(to: 'square', minutes: 4, label: 'Square')],
      ),
    },
    npcs: {},
    objects: {},
    lines: {},
    items: {
      'money': const ItemDef(
        id: 'money',
        name: 'Money',
        description: 'Coins.',
        category: 'money',
        stackable: true,
      ),
    },
    quests: {},
    events: [
      const EventDef(id: 'noon', text: 'Noon.', atMinute: 12 * 60, daily: true),
    ],
  );
}

void main() {
  test('hours wrap past midnight and respect weekends', () {
    const day = Hours(open: 8 * 60, close: 18 * 60, weekends: false);
    expect(day.isOpen(1, 8 * 60), isTrue);
    expect(day.isOpen(1, 18 * 60), isFalse);
    expect(day.isOpen(6, 10 * 60), isFalse);

    const night = Hours(open: 22 * 60, close: 2 * 60);
    expect(night.isOpen(1, 23 * 60), isTrue);
    expect(night.isOpen(1, 1 * 60), isTrue);
    expect(night.isOpen(1, 3 * 60), isFalse);
  });

  test('shifts wrap past midnight', () {
    const shift = Shift(from: 22 * 60, to: 2 * 60, placeId: 'square');
    expect(shift.covers(1, 23 * 60), isTrue);
    expect(shift.covers(1, 1 * 60), isTrue);
    expect(shift.covers(1, 3 * 60), isFalse);
  });

  test('regionOf and inside walk the parent tree', () {
    final catalog = _catalog();
    expect(catalog.regionOf('shop'), 'square');
    expect(catalog.inside('shop', 'square'), isTrue);
    expect(catalog.inside('shop', 'home'), isFalse);
    expect(catalog.problems(), isEmpty);
  });

  test('travel, wait, and save restore the session', () {
    final session = GameSession(catalog: _catalog(), placeId: 'square');
    expect(session.travel('shop'), isNull);
    expect(session.placeId, 'shop');
    expect(session.clock.minute, 8 * 60 + 5);

    expect(session.waitFor(30), isNull);
    expect(session.clock.minute, 8 * 60 + 35);

    final saved = session.encode();
    session.travel('square');
    expect(session.restore(saved), isNull);
    expect(session.placeId, 'shop');
    expect(session.clock.minute, 8 * 60 + 35);
  });

  test('a closed shop refuses travel', () {
    final session = GameSession(
      catalog: _catalog(),
      placeId: 'square',
      clock: GameClock(minute: 19 * 60),
    );
    expect(session.travel('shop'), 'Shop is closed.');
    expect(session.placeId, 'square');
  });
}
