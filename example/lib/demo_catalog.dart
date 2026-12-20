import 'package:triebwerk/triebwerk.dart';

/// Tiny catalog so the session playground can travel, wait, and trade.
WorldCatalog buildDemoCatalog() {
  return WorldCatalog(
    seed: 1,
    places: {
      'world': const PlaceDef(
        id: 'world',
        name: 'Demo Valley',
        kind: 'world',
        description: 'A small world built only for the Triebwerk example.',
        links: [],
      ),
      'square': const PlaceDef(
        id: 'square',
        name: 'Town Square',
        kind: 'town',
        description: 'A quiet square with a shop, a house, and a locked hall.',
        parentId: 'world',
        links: [
          LinkDef(to: 'shop', minutes: 4, label: 'Shop'),
          LinkDef(to: 'home', minutes: 6, label: 'Home'),
          LinkDef(to: 'hall', minutes: 5, label: 'Hall'),
        ],
      ),
      'shop': const PlaceDef(
        id: 'shop',
        name: 'Corner Shop',
        kind: 'shop',
        description: 'Bread, keys, and a keeper who leaves at dusk.',
        parentId: 'square',
        hours: Hours(open: 8 * 60, close: 18 * 60),
        links: [LinkDef(to: 'square', minutes: 4, label: 'Square')],
        objectIds: ['bread'],
      ),
      'home': const PlaceDef(
        id: 'home',
        name: 'Home',
        kind: 'home',
        description: 'Your own rooms. The bed is made.',
        parentId: 'square',
        canSleep: true,
        links: [LinkDef(to: 'square', minutes: 6, label: 'Square')],
        objectIds: ['bed'],
      ),
      'hall': const PlaceDef(
        id: 'hall',
        name: 'Town Hall',
        kind: 'hall',
        description: 'The clerk keeps the door locked after hours.',
        parentId: 'square',
        hours: Hours(open: 9 * 60, close: 17 * 60, weekends: false),
        needItem: 'hall_key',
        deny: 'The hall is locked. The shop sells a spare key.',
        links: [LinkDef(to: 'square', minutes: 5, label: 'Square')],
      ),
    },
    npcs: {
      'mara': const NpcDef(
        id: 'mara',
        name: 'Mara',
        role: 'clerk',
        personality: 'Brisk and kind.',
        look: 'shop',
        away: 'away',
        shifts: [Shift(from: 8 * 60, to: 18 * 60, placeId: 'shop')],
      ),
    },
    objects: {
      'bread': const ObjectDef(
        id: 'bread',
        placeId: 'shop',
        name: 'Bread',
        idle: 'A loaf waits on the counter.',
        used: 'You buy a loaf.',
        givesItem: 'bread',
        minutes: 3,
      ),
      'bed': const ObjectDef(
        id: 'bed',
        placeId: 'home',
        name: 'Bed',
        idle: 'The bed is ready.',
        used: 'You sleep until morning.',
        sleep: true,
      ),
    },
    lines: {
      'clerk.hello': const Say(
        id: 'clerk.hello',
        text: 'Mara: Need a hall key? I keep a spare behind the counter.',
        replies: [
          Reply(
            text: 'Buy the spare key.',
            effects: [Effect.item('hall_key', 1), Effect.item('money', -5)],
            needMoney: 5,
          ),
          Reply(text: 'Just looking.'),
        ],
      ),
    },
    items: {
      'house_key': const ItemDef(
        id: 'house_key',
        name: 'House key',
        description: 'Opens your own door.',
        category: 'key',
      ),
      'hall_key': const ItemDef(
        id: 'hall_key',
        name: 'Hall key',
        description: 'A spare key for Town Hall.',
        category: 'key',
      ),
      'bread': const ItemDef(
        id: 'bread',
        name: 'Bread',
        description: 'Still warm.',
        category: 'food',
        stackable: true,
      ),
      'money': const ItemDef(
        id: 'money',
        name: 'Money',
        description: 'Coins for the shop.',
        category: 'money',
        stackable: true,
      ),
    },
    quests: {},
    events: [
      const EventDef(
        id: 'noon',
        text: 'The square clock strikes noon.',
        atMinute: 12 * 60,
        daily: true,
      ),
    ],
  );
}
