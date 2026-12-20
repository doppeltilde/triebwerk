/// A place in the world tree. Navigation uses [links], not the parent pointer.
class PlaceDef {
  const PlaceDef({
    required this.id,
    required this.name,
    required this.kind,
    required this.description,
    required this.links,
    this.parentId,
    this.hours,
    this.bypassItem,
    this.needItem,
    this.needNpc,
    this.deny = 'That way is locked.',
    this.canSleep = false,
    this.objectIds = const [],
  });

  final String id;
  final String name;
  final String kind;
  final String description;
  final String? parentId;
  final List<LinkDef> links;
  final Hours? hours;

  /// Item that ignores [hours]. It does not skip [needItem].
  final String? bypassItem;

  /// Required item, unless [needNpc] is standing here.
  final String? needItem;

  /// Required NPC, unless the player holds [needItem].
  final String? needNpc;
  final String deny;
  final bool canSleep;
  final List<String> objectIds;
}

class LinkDef {
  const LinkDef({required this.to, required this.minutes, required this.label});

  final String to;
  final int minutes;
  final String label;
}

class Hours {
  const Hours({required this.open, required this.close, this.weekends = true});

  final int open;
  final int close;
  final bool weekends;

  bool isOpen(int weekday, int minute) {
    final weekend = weekday >= 6;
    if (weekend && !weekends) return false;
    if (close > open) return minute >= open && minute < close;
    return minute >= open || minute < close;
  }
}

class ItemDef {
  const ItemDef({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.stackable = false,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final bool stackable;
}

class ObjectDef {
  const ObjectDef({
    required this.id,
    required this.placeId,
    required this.name,
    required this.idle,
    required this.used,
    this.minutes = 2,
    this.once = false,
    this.givesItem,
    this.quest,
    this.needStage,
    this.setStage,
    this.sleep = false,
  });

  final String id;
  final String placeId;
  final String name;
  final String idle;
  final String used;
  final int minutes;
  final bool once;
  final String? givesItem;
  final String? quest;
  final int? needStage;
  final int? setStage;
  final bool sleep;
}

class Shift {
  const Shift({
    required this.from,
    required this.to,
    required this.placeId,
    this.days = const {},
  });

  final int from;
  final int to;
  final String placeId;

  /// Empty means every day. Otherwise weekday numbers, Monday = 1.
  final Set<int> days;

  bool covers(int weekday, int minute) {
    if (days.isNotEmpty && !days.contains(weekday)) return false;
    if (to > from) return minute >= from && minute < to;
    return minute >= from || minute < to;
  }
}

class NpcDef {
  const NpcDef({
    required this.id,
    required this.name,
    required this.role,
    required this.personality,
    required this.look,
    required this.away,
    required this.shifts,
  });

  final String id;
  final String name;
  final String role;
  final String personality;

  /// Paper-doll appearance supplied by the app. Session only stores it.
  final Object look;

  /// Where they go off the clock. `away` means they are in no room.
  final String away;
  final List<Shift> shifts;
}

class Effect {
  const Effect.item(this.key, this.amount) : op = 'item';

  const Effect.stage(this.key, this.amount) : op = 'stage';

  const Effect.relation(this.key, this.amount) : op = 'relation';

  const Effect.flag(this.key) : op = 'flag', amount = 1;

  const Effect.time(this.amount) : op = 'time', key = '';

  final String op;
  final String key;
  final int amount;
}

class Reply {
  const Reply({
    required this.text,
    this.next,
    this.effects = const [],
    this.needItem,
    this.absentItem,
    this.needMoney,
    this.after,
    this.before,
    this.needStage,
    this.quest = 'dog',
  });

  final String text;
  final String? next;
  final List<Effect> effects;
  final String? needItem;
  final String? absentItem;
  final int? needMoney;
  final int? after;
  final int? before;
  final int? needStage;
  final String quest;
}

class Say {
  const Say({
    required this.id,
    required this.text,
    this.replies = const [],
    this.onEnter = const [],
  });

  final String id;
  final String text;
  final List<Reply> replies;
  final List<Effect> onEnter;
}

class QuestDef {
  const QuestDef({required this.id, required this.title, required this.stages});

  final String id;
  final String title;
  final Map<int, String> stages;
}

class EventDef {
  const EventDef({
    required this.id,
    required this.text,
    this.atMinute,
    this.placeId,
    this.daily = false,
    this.once = false,
  });

  final String id;
  final String text;
  final int? atMinute;
  final String? placeId;
  final bool daily;
  final bool once;
}

class WorldCatalog {
  const WorldCatalog({
    required this.places,
    required this.npcs,
    required this.objects,
    required this.lines,
    required this.items,
    required this.quests,
    required this.events,
    required this.seed,
  });

  final Map<String, PlaceDef> places;
  final Map<String, NpcDef> npcs;
  final Map<String, ObjectDef> objects;
  final Map<String, Say> lines;
  final Map<String, ItemDef> items;
  final Map<String, QuestDef> quests;
  final List<EventDef> events;
  final int seed;

  PlaceDef place(String id) => places[id]!;

  String regionOf(String id) {
    var current = id;
    final seen = <String>{};
    while (seen.add(current)) {
      final parent = places[current]?.parentId;
      if (parent == null || parent == 'world') return current;
      current = parent;
    }
    return id;
  }

  bool inside(String fromId, String rootId) {
    var current = fromId;
    final seen = <String>{};
    while (seen.add(current)) {
      if (current == rootId) return true;
      final parent = places[current]?.parentId;
      if (parent == null) return false;
      current = parent;
    }
    return false;
  }

  List<String> problems() {
    final found = <String>[];
    for (final place in places.values) {
      final parent = place.parentId;
      if (parent != null && !places.containsKey(parent)) {
        found.add('${place.id} parent $parent is missing');
      }
      if (parent != null && parent != 'world') {
        final linked = place.links.any((link) => link.to == parent);
        if (!linked) found.add('${place.id} has no link to $parent');
      }
      for (final link in place.links) {
        if (!places.containsKey(link.to)) {
          found.add('${place.id} links to missing ${link.to}');
        }
      }
      for (final objectId in place.objectIds) {
        final object = objects[objectId];
        if (object == null || object.placeId != place.id) {
          found.add('${place.id} object $objectId is missing');
        }
      }
    }
    for (final npc in npcs.values) {
      for (final shift in npc.shifts) {
        if (!places.containsKey(shift.placeId)) {
          found.add('${npc.id} shift ${shift.placeId} is missing');
        }
      }
    }
    for (final line in lines.values) {
      for (final reply in line.replies) {
        final next = reply.next;
        if (next != null && !lines.containsKey(next)) {
          found.add('${line.id} reply leads to missing $next');
        }
      }
    }
    return found;
  }
}
