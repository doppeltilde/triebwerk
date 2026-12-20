import 'dart:convert';

import 'defs.dart';

const weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

class GameClock {
  GameClock({this.minute = 8 * 60, this.day = 0});

  int minute;
  int day;

  int get weekday => day % 7 + 1;

  String get weekdayName => weekdays[day % 7];

  int get month => (day ~/ 28) % 12;

  int get monthDay => day % 28 + 1;

  String get monthName => months[month];

  String get season {
    final index = month % 12;
    if (index < 2 || index == 11) return 'Winter';
    if (index < 5) return 'Spring';
    if (index < 8) return 'Summer';
    return 'Autumn';
  }

  String get phase {
    if (minute < 6 * 60 || minute >= 18 * 60) return 'Night';
    if (minute < 8 * 60) return 'Morning';
    if (minute < 17 * 60) return 'Day';
    return 'Dusk';
  }

  /// Finer name for the light on the maps.
  String get light {
    final hour = minute / 60;
    if (hour < 6 || hour >= 18) return 'Night';
    if (hour < 7) return 'Dawn';
    if (hour < 10) return 'Morning';
    if (hour < 16) return 'Noon';
    if (hour < 17) return 'Afternoon';
    return 'Golden hour';
  }

  String get timeLabel {
    final h = (minute ~/ 60).toString().padLeft(2, '0');
    final m = (minute % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get label {
    return '$weekdayName $monthDay $monthName · $timeLabel';
  }

  int get absolute => day * 1440 + minute;

  void advance(int amount) {
    if (amount <= 0) return;
    final total = absolute + amount;
    day = total ~/ 1440;
    minute = total % 1440;
  }

  void sleepToMorning() {
    if (minute < 7 * 60) {
      minute = 7 * 60;
      return;
    }
    day += 1;
    minute = 7 * 60;
  }
}

/// The play session. Content stays in [catalog]; this only stores progress.
class GameSession {
  GameSession({
    required this.catalog,
    required this.placeId,
    GameClock? clock,
    Map<String, int>? items,
  }) : clock = clock ?? GameClock(),
       items = items ?? {'house_key': 1, 'money': 20} {
    seen.add(placeId);
    log.add(catalog.place(placeId).description);
  }

  final WorldCatalog catalog;
  final GameClock clock;
  final Map<String, int> items;
  final Map<String, List<double>> playerMapPositions = {};
  final Set<String> flags = {};
  final Map<String, int> stages = {};
  final Map<String, int> relations = {};
  final Set<String> done = {};
  final Set<String> fired = {};
  final Set<String> seen = {};
  final List<String> history = [];
  final List<String> log = [];

  String placeId;
  String? talkNpcId;
  String? talkSpeaker;
  Say? talk;
  int passed = 0;

  PlaceDef get place => catalog.place(placeId);

  int count(String id) => items[id] ?? 0;

  bool has(String id) => count(id) > 0;

  int stage(String quest) => stages[quest] ?? 0;

  List<double>? mapPosition(String mapId) => playerMapPositions[mapId];

  void rememberMapPosition(String mapId, double x, double y) {
    playerMapPositions[mapId] = [
      x.clamp(0.0, 1.0).toDouble(),
      y.clamp(0.0, 1.0).toDouble(),
    ];
  }

  String weather() {
    final kind = place.kind;
    const table = ['Clear', 'Cloud', 'Rain', 'Wind', 'Fog'];
    final salt = kind == 'beach'
        ? 0
        : kind == 'swamp'
        ? 2
        : kind == 'desert'
        ? 4
        : 1;
    return table[(clock.day + salt) % table.length];
  }

  String where(NpcDef npc) {
    for (final shift in npc.shifts) {
      if (shift.covers(clock.weekday, clock.minute)) return shift.placeId;
    }
    return npc.away;
  }

  List<NpcDef> npcsHere([String? id]) {
    final here = id ?? placeId;
    return [
      for (final npc in catalog.npcs.values)
        if (where(npc) == here) npc,
    ];
  }

  /// People standing in [root] or in any room inside it.
  List<NpcDef> npcsInside([String? root]) {
    final here = root ?? placeId;
    return [
      for (final npc in catalog.npcs.values)
        if (_standsIn(where(npc), here)) npc,
    ];
  }

  List<ObjectDef> objectsInside([String? root]) {
    final here = root ?? placeId;
    return [
      for (final object in catalog.objects.values)
        if (_standsIn(object.placeId, here)) object,
    ];
  }

  bool _standsIn(String at, String root) {
    if (at == 'away' || !catalog.places.containsKey(at)) return false;
    return at == root || catalog.inside(at, root);
  }

  List<ObjectDef> objectsHere() {
    return [for (final id in place.objectIds) catalog.objects[id]!];
  }

  List<Reply> replies() {
    final say = talk;
    if (say == null) return const [];
    return [
      for (final reply in say.replies)
        if (_shows(reply)) reply,
    ];
  }

  bool inCar = false;

  bool get atHome => _marked((place) => place.name == 'Home');

  bool get atStation => _marked(
    (place) => place.kind == 'station' || place.id.endsWith('.station'),
  );

  bool _marked(bool Function(PlaceDef place) test) {
    var id = placeId;
    final seen = <String>{};
    while (catalog.places.containsKey(id) && seen.add(id)) {
      final place = catalog.place(id);
      if (test(place)) return true;
      final parent = place.parentId;
      if (parent == null) return false;
      id = parent;
    }
    return false;
  }

  /// Cross the world map without needing a drawn road.
  String? journeyTo(
    String regionId, {
    required int minutes,
    required String how,
  }) {
    if (talk != null) return _fail('Finish the conversation first.');
    if (!catalog.places.containsKey(regionId)) {
      return _fail('That place is not on the map.');
    }
    var dest = regionId;
    if (how == 'train') {
      dest = _stationIn(regionId) ?? regionId;
    }
    final before = clock.absolute;
    placeId = dest;
    seen.add(dest);
    clock.advance(minutes);
    final means = switch (how) {
      'car' => 'by car',
      'train' => 'by train',
      _ => 'on foot',
    };
    _note('You travel $means. ${catalog.place(dest).name}.');
    _crossed(before, clock.absolute);
    _entered(dest);
    return null;
  }

  String? _stationIn(String regionId) {
    for (final place in catalog.places.values) {
      if (place.id.startsWith('$regionId.') && place.id.endsWith('.station')) {
        return place.id;
      }
    }
    return null;
  }

  String? travel(String id, {bool remember = true}) {
    if (talk != null) {
      return _fail('Finish the conversation first.');
    }
    final from = place;
    LinkDef? link;
    for (final candidate in from.links) {
      if (candidate.to == id) link = candidate;
    }
    if (link == null) {
      return _fail('There is no way there from here.');
    }
    final dest = catalog.place(id);
    final denied = _blocked(from, dest);
    if (denied != null) return _fail(denied);
    final before = clock.absolute;
    if (remember) history.add(from.id);
    placeId = dest.id;
    seen.add(dest.id);
    clock.advance(link.minutes);
    _note('${dest.name}. ${dest.description}');
    _crossed(before, clock.absolute);
    _entered(dest.id);
    return null;
  }

  /// Step into a building or room from the map of its parent area.
  String? enter(String id) {
    if (talk != null) return _fail('Finish the conversation first.');
    if (!catalog.places.containsKey(id)) {
      return _fail('That place is not on the map.');
    }
    final dest = catalog.place(id);
    final denied = _blocked(place, dest);
    if (denied != null) return _fail(denied);
    final before = clock.absolute;
    placeId = dest.id;
    seen.add(dest.id);
    clock.advance(5);
    _note('${dest.name}. ${dest.description}');
    _crossed(before, clock.absolute);
    _entered(dest.id);
    return null;
  }

  String? back() {
    if (history.isEmpty) return _fail('You have not gone anywhere yet.');
    final target = history.removeLast();
    final error = travel(target, remember: false);
    if (error != null) {
      history.add(target);
      return error;
    }
    return null;
  }

  String interact(String objectId) {
    if (talk != null) return _fail('Finish the conversation first.');
    final object = catalog.objects[objectId];
    if (object == null || !_standsIn(object.placeId, placeId)) {
      return _fail('That is not here.');
    }
    if (object.name == 'Car') {
      if (!atHome) return _fail('The car is at home.');
      inCar = !inCar;
      final text = inCar
          ? 'You get in the car.'
          : 'You get out and leave the car at home.';
      _note(text);
      return text;
    }
    if (object.sleep) {
      final before = clock.absolute;
      clock.sleepToMorning();
      _note('You sleep until morning.');
      _crossed(before, clock.absolute);
      return 'You sleep until morning.';
    }
    if (object.once && done.contains(object.id)) return _fail(object.used);
    final quest = object.quest;
    if (object.needStage != null &&
        quest != null &&
        stage(quest) != object.needStage) {
      return _fail(object.idle);
    }
    final before = clock.absolute;
    if (object.givesItem != null && !has(object.givesItem!)) {
      _gain(object.givesItem!, 1);
    }
    if (quest != null && object.setStage != null) {
      stages[quest] = object.setStage!;
    }
    if (object.once) done.add(object.id);
    clock.advance(object.minutes);
    _note(object.used);
    _crossed(before, clock.absolute);
    return object.used;
  }

  String talkTo(String npcId) {
    final npc = catalog.npcs[npcId];
    if (npc == null || !_standsIn(where(npc), placeId)) {
      return _fail('They are not here.');
    }
    relations.putIfAbsent(npcId, () => 0);
    talkNpcId = npcId;
    talkSpeaker = npc.name;
    _open(_opening(npc));
    return talk?.text ?? '';
  }

  String sayAside(String speaker, String line) {
    talkNpcId = null;
    talkSpeaker = speaker;
    talk = Say(
      id: 'aside',
      text: line,
      replies: const [Reply(text: 'Okay.')],
    );
    _note('$speaker: $line');
    return line;
  }

  String choose(int index) {
    final options = replies();
    if (index < 0 || index >= options.length) {
      return _fail('That is not one of the choices.');
    }
    final reply = options[index];
    _applyAll(reply.effects);
    final next = reply.next;
    if (next == null) {
      talk = null;
      talkNpcId = null;
      talkSpeaker = null;
      _note('The conversation ends.');
      return 'The conversation ends.';
    }
    _open(next);
    return talk?.text ?? '';
  }

  void letTimePass(int minutes) {
    if (minutes <= 0 || talk != null) return;
    final before = clock.absolute;
    clock.advance(minutes);
    passed += minutes;
    _crossed(before, clock.absolute);
  }

  /// Skip ahead by [minutes]. Used when the player chooses a wait.
  String? waitFor(int minutes) {
    if (talk != null) return _fail('Finish the conversation first.');
    if (minutes <= 0) return _fail('Choose how long to wait.');
    letTimePass(minutes);
    _note('You wait until ${clock.timeLabel}.');
    return null;
  }

  String encode() {
    return jsonEncode({
      'v': 1,
      'place': placeId,
      'mapPositions': playerMapPositions,
      'minute': clock.minute,
      'day': clock.day,
      'items': items,
      'flags': flags.toList(),
      'stages': stages,
      'relations': relations,
      'done': done.toList(),
      'fired': fired.toList(),
      'seen': seen.toList(),
      'history': history,
      'car': inCar,
      'log': log.length <= 20 ? log : log.sublist(log.length - 20),
    });
  }

  void record(String text) => _note(text);

  String? restore(String raw) {
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return _fail('That save could not be read.');
    }
    if (decoded is! Map) return _fail('That save could not be read.');
    if (decoded['v'] != 1) return _fail('That save is from another version.');
    final savedPlace = _legacyHomeRoom(decoded['place']);
    if (savedPlace == null || !catalog.places.containsKey(savedPlace)) {
      return _fail('That save points at a place this world does not have.');
    }
    placeId = savedPlace;
    playerMapPositions
      ..clear()
      ..addAll(_doublePairMap(decoded['mapPositions']));
    clock.minute = (decoded['minute'] as num?)?.toInt() ?? clock.minute;
    clock.day = (decoded['day'] as num?)?.toInt() ?? clock.day;
    items
      ..clear()
      ..addAll(_intMap(decoded['items']));
    flags
      ..clear()
      ..addAll(_strings(decoded['flags']));
    stages
      ..clear()
      ..addAll(_intMap(decoded['stages']));
    relations
      ..clear()
      ..addAll(_intMap(decoded['relations']));
    done
      ..clear()
      ..addAll(_strings(decoded['done']));
    fired
      ..clear()
      ..addAll(_strings(decoded['fired']));
    seen
      ..clear()
      ..addAll(_strings(decoded['seen']));
    history
      ..clear()
      ..addAll(_strings(decoded['history']).where(catalog.places.containsKey));
    log
      ..clear()
      ..addAll(_strings(decoded['log']));
    talk = null;
    talkNpcId = null;
    talkSpeaker = null;
    inCar = decoded['car'] == true;
    seen.add(placeId);
    _note('Loaded. ${place.name}.');
    return null;
  }

  String? _legacyHomeRoom(Object? raw) {
    if (raw is! String) return null;
    final homeMarker = raw.lastIndexOf('.home.');
    if (homeMarker < 0) return raw;
    final room = raw.substring(homeMarker + 6);
    final floor = switch (room) {
      'living' || 'kitchen' || 'bath' => 'ground_floor',
      'bedroom' => 'upstairs',
      _ => null,
    };
    if (floor == null) return raw;
    final home = raw.substring(0, homeMarker + 5);
    final migrated = '$home.$floor.$room';
    return catalog.places.containsKey(migrated) ? migrated : raw;
  }

  String _opening(NpcDef npc) {
    final quest = stage('dog');
    return switch (npc.role) {
      'shop' when quest == 0 => 'shop.lost',
      'shop' when quest == -1 => 'shop.cold',
      'shop' when quest == 3 => 'shop.found',
      'shop' when quest == 4 => 'shop.done',
      'shop' => 'shop.busy',
      'teacher' => 'teacher.hello',
      'keeper' => 'keeper.hello',
      'clerk' => 'clerk.hello',
      _ => 'student.hello',
    };
  }

  void _open(String id) {
    final say = catalog.lines[id];
    if (say == null) {
      talk = null;
      talkNpcId = null;
      talkSpeaker = null;
      _note('They have nothing else to say.');
      return;
    }
    talk = say;
    _applyAll(say.onEnter);
    _note(say.text);
  }

  bool _shows(Reply reply) {
    if (reply.needItem != null && !has(reply.needItem!)) return false;
    if (reply.absentItem != null && has(reply.absentItem!)) return false;
    if (reply.needMoney != null && count('money') < reply.needMoney!) {
      return false;
    }
    if (reply.after != null && clock.minute < reply.after!) return false;
    if (reply.before != null && clock.minute >= reply.before!) return false;
    if (reply.needStage != null && stage(reply.quest) != reply.needStage) {
      return false;
    }
    return true;
  }

  /// Why [id] cannot be entered from here, or null when the door is open.
  String? whyClosed(String id) {
    final dest = catalog.places[id];
    if (dest == null) return 'That place is not on the map.';
    return _blocked(place, dest);
  }

  /// Why [id] is locked right now, even if you are already inside.
  String? lockReason(String id) {
    final dest = catalog.places[id];
    if (dest == null) return 'That place is not on the map.';
    return _blocked(place, dest, stayOpen: false);
  }

  String? _blocked(PlaceDef from, PlaceDef dest, {bool stayOpen = true}) {
    if (dest.needItem != null || dest.needNpc != null) {
      if (!stayOpen || !catalog.inside(from.id, dest.id)) {
        final itemOk = dest.needItem != null && has(dest.needItem!);
        final npcOk =
            dest.needNpc != null &&
            npcsHere(dest.id).any((npc) => npc.id == dest.needNpc);
        if (!itemOk && !npcOk) return dest.deny;
      }
    }
    PlaceDef? gated = dest;
    final seen = <String>{};
    while (gated != null && seen.add(gated.id)) {
      final hours = gated.hours;
      if (hours != null) {
        final alreadyIn = stayOpen && catalog.inside(from.id, gated.id);
        final open = hours.isOpen(clock.weekday, clock.minute);
        final bypass = gated.bypassItem != null && has(gated.bypassItem!);
        if (!alreadyIn && !open && !bypass) {
          return '${gated.name} is closed.';
        }
        break;
      }
      final parent = gated.parentId;
      gated = parent == null ? null : catalog.places[parent];
    }
    return null;
  }

  void _applyAll(List<Effect> effects) {
    for (final effect in effects) {
      switch (effect.op) {
        case 'item':
          _gain(effect.key, effect.amount);
        case 'stage':
          stages[effect.key] = effect.amount;
        case 'relation':
          final npc = effect.key.isEmpty ? talkNpcId : effect.key;
          if (npc != null) {
            relations[npc] = (relations[npc] ?? 0) + effect.amount;
          }
        case 'flag':
          flags.add(effect.key);
        case 'time':
          final before = clock.absolute;
          clock.advance(effect.amount);
          _crossed(before, clock.absolute);
      }
    }
  }

  void _gain(String id, int amount) {
    final next = count(id) + amount;
    if (next <= 0) {
      items.remove(id);
    } else {
      items[id] = next;
    }
  }

  void _crossed(int before, int after) {
    if (after <= before) return;
    for (final event in catalog.events) {
      final mark = event.atMinute;
      if (mark == null) continue;
      var dayStart = (before ~/ 1440) * 1440;
      while (dayStart <= after) {
        final hit = dayStart + mark;
        if (hit > before && hit <= after) {
          _fire(event, day: hit ~/ 1440);
        }
        dayStart += 1440;
      }
    }
  }

  void _entered(String id) {
    for (final event in catalog.events) {
      if (event.placeId == id) _fire(event, day: clock.day);
    }
  }

  void _fire(EventDef event, {required int day}) {
    final key = event.daily ? '${event.id}@$day' : event.id;
    if ((event.once || event.daily) && fired.contains(key)) return;
    if (event.once || event.daily) fired.add(key);
    _note(event.text);
  }

  String _fail(String text) {
    _note(text);
    return text;
  }

  void _note(String text) {
    log.add(text);
    if (log.length > 40) log.removeAt(0);
  }
}

Map<String, int> _intMap(Object? raw) {
  if (raw is! Map) return {};
  return {
    for (final entry in raw.entries)
      if (entry.key is String && entry.value is num)
        entry.key as String: (entry.value as num).toInt(),
  };
}

Map<String, List<double>> _doublePairMap(Object? raw) {
  if (raw is! Map) return {};
  final positions = <String, List<double>>{};
  for (final entry in raw.entries) {
    final value = entry.value;
    if (entry.key is! String || value is! List || value.length < 2) continue;
    final x = value[0];
    final y = value[1];
    if (x is! num || y is! num || !x.isFinite || !y.isFinite) continue;
    positions[entry.key as String] = [
      x.toDouble().clamp(0.0, 1.0).toDouble(),
      y.toDouble().clamp(0.0, 1.0).toDouble(),
    ];
  }
  return positions;
}

List<String> _strings(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final value in raw)
      if (value is String) value,
  ];
}
