import 'package:material_ui/material_ui.dart';

/// Playtest stand-in for the location tables in gelesen.drift.model.dart.
///
/// [MapLocation] follows GelesenLocations: key, display name, description,
/// background, and normalized dx / dy on the map.
/// [MapLink] follows GelesenLocationConnections: travel text and a condition.
/// [MapEvent] follows GelesenLocationEvents.
/// [MapScene] follows a GelesenChapters row hanging off locationId.
enum MapStyle { inkAtlas, neonDistrict, tideIslands, orbitalDeck, terrain }

class MapPalette {
  const MapPalette({
    required this.backdrop,
    required this.paper,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.route,
    required this.displayFont,
    required this.bodyFont,
    required this.titleSize,
  });

  final Color backdrop;
  final Color paper;
  final Color ink;
  final Color muted;
  final Color accent;
  final Color onAccent;
  final Color route;
  final String displayFont;
  final String bodyFont;
  final double titleSize;
}

class MapScene {
  const MapScene({
    required this.chapterId,
    required this.title,
    required this.subtitle,
    required this.excerpt,
    this.locationTag = 'World_Map',
    this.isRepeatable = false,
    this.isEnding = false,
  });

  final String chapterId;
  final String title;
  final String subtitle;
  final String excerpt;
  final String locationTag;
  final bool isRepeatable;
  final bool isEnding;
}

class MapEvent {
  const MapEvent({
    required this.eventKey,
    required this.content,
    this.oneTime = true,
    this.condition,
  });

  final String eventKey;
  final String content;
  final bool oneTime;
  final String? condition;
}

class MapLocation {
  const MapLocation({
    required this.id,
    required this.key,
    required this.displayName,
    required this.description,
    required this.dx,
    required this.dy,
    required this.scenes,
    this.background,
    this.events = const [],
    this.locked = false,
    this.condition,
  });

  final int id;
  final String key;
  final String displayName;
  final String description;
  final double dx;
  final double dy;
  final String? background;
  final List<MapScene> scenes;
  final List<MapEvent> events;
  final bool locked;
  final String? condition;
}

class MapLink {
  const MapLink({
    required this.fromId,
    required this.toId,
    required this.travelText,
    this.condition,
  });

  final int fromId;
  final int toId;
  final String travelText;
  final String? condition;
}

class MapWorld {
  const MapWorld({
    required this.id,
    required this.style,
    required this.shortName,
    required this.title,
    required this.blurb,
    required this.palette,
    required this.locations,
    required this.links,
    required this.startLocationId,
    this.terrainSeed,
    this.themeId,
  });

  final String id;
  final MapStyle style;
  final String shortName;
  final String title;
  final String blurb;
  final MapPalette palette;
  final List<MapLocation> locations;
  final List<MapLink> links;
  final int startLocationId;
  final int? terrainSeed;
  final String? themeId;

  MapLocation locationById(int id) {
    for (final location in locations) {
      if (location.id == id) return location;
    }
    throw StateError('No location $id on $title');
  }

  List<({MapLink link, MapLocation other})> linksFrom(int id) {
    final result = <({MapLink link, MapLocation other})>[];
    for (final link in links) {
      if (link.fromId == id) {
        result.add((link: link, other: locationById(link.toId)));
      } else if (link.toId == id) {
        result.add((link: link, other: locationById(link.fromId)));
      }
    }
    return result;
  }
}

const MapPalette _inkPalette = MapPalette(
  backdrop: Color(0xFFD7B98A),
  paper: Color(0xFFF6E7C8),
  ink: Color(0xFF3A2A1A),
  muted: Color(0xFF7A6248),
  accent: Color(0xFF8C2F2F),
  onAccent: Color(0xFFF6E7C8),
  route: Color(0xFF6B4A2A),
  displayFont: 'HammersmithOne',
  bodyFont: 'lexend',
  titleSize: 26,
);

const MapPalette _neonPalette = MapPalette(
  backdrop: Color(0xFF070B14),
  paper: Color(0xFF121A27),
  ink: Color(0xFFE7F6FF),
  muted: Color(0xFF8AA0B5),
  accent: Color(0xFF3EE0FF),
  onAccent: Color(0xFF041018),
  route: Color(0xFF3EE0FF),
  displayFont: 'spacemono',
  bodyFont: 'lexend',
  titleSize: 18,
);

const MapPalette _tidePalette = MapPalette(
  backdrop: Color(0xFF0E4C62),
  paper: Color(0xFFF4EFE4),
  ink: Color(0xFF16343C),
  muted: Color(0xFF5E7A78),
  accent: Color(0xFFE07A3D),
  onAccent: Color(0xFF1B120C),
  route: Color(0xFFF7F1E4),
  displayFont: 'Fredoka',
  bodyFont: 'VarelaRound',
  titleSize: 26,
);

const MapPalette _orbitPalette = MapPalette(
  backdrop: Color(0xFF05060A),
  paper: Color(0xFF14161E),
  ink: Color(0xFFE6E1D6),
  muted: Color(0xFF9A9284),
  accent: Color(0xFFE2B657),
  onAccent: Color(0xFF14120C),
  route: Color(0xFF8EA58A),
  displayFont: 'VT323',
  bodyFont: 'Sono',
  titleSize: 34,
);

const List<MapWorld> mapWorlds = [
  MapWorld(
    id: 'saltmere',
    style: MapStyle.inkAtlas,
    shortName: 'Atlas',
    title: 'The Saltmere',
    blurb:
        'A drawn coast. Each pin is a place, and the roads between them are how you travel.',
    palette: _inkPalette,
    startLocationId: 1,
    locations: [
      MapLocation(
        id: 1,
        key: 'harbor',
        displayName: 'Saltmere Harbor',
        description:
            'Wet rope, tar, and a pier that has opinions about who gets to leave.',
        background: 'harbor_dusk',
        dx: 0.34,
        dy: 0.74,
        events: [
          MapEvent(
            eventKey: 'gulls',
            content: 'The gulls know your name. They are not impressed.',
          ),
        ],
        scenes: [
          MapScene(
            chapterId: 'harbor_arrival',
            title: 'Salt on the Tongue',
            subtitle: 'The boat comes in',
            excerpt:
                'The gangplank knocks twice. Someone on the pier already knows your name, and is working very hard at looking bored.',
          ),
          MapScene(
            chapterId: 'harbor_night',
            title: 'Lanterns Along the Pier',
            subtitle: 'After the tide turns',
            excerpt:
                'Every lantern is a different cheap gold. Under the third one, a woman is mending a net that does not need mending.',
            isRepeatable: true,
          ),
        ],
      ),
      MapLocation(
        id: 2,
        key: 'market',
        displayName: 'Lantern Market',
        description: 'Fish, ribbon, and rumors sold by the same hands.',
        background: 'market_day',
        dx: 0.52,
        dy: 0.56,
        events: [
          MapEvent(
            eventKey: 'reel',
            content:
                'Someone is playing a reel you almost remember. The tune stops when you look.',
            oneTime: false,
          ),
        ],
        scenes: [
          MapScene(
            chapterId: 'market_bargain',
            title: 'A Price for Names',
            subtitle: 'The stall with the blue cloth',
            excerpt:
                'He will trade you a true name for a lie you have not told yet. He is patient. He has all afternoon.',
          ),
          MapScene(
            chapterId: 'market_rumor',
            title: 'What the Fishmonger Heard',
            subtitle: 'Between the crates',
            excerpt:
                'The keep has started locking a door that used to be a wall. She swears she heard singing on the other side.',
          ),
        ],
      ),
      MapLocation(
        id: 3,
        key: 'keep',
        displayName: 'The Old Keep',
        description: 'A fort that forgot which war it was built for.',
        background: 'keep_gate',
        dx: 0.64,
        dy: 0.30,
        scenes: [
          MapScene(
            chapterId: 'keep_gate',
            title: 'The Gate That Remembers',
            subtitle: 'Ask it the old question',
            excerpt:
                'The gate asks who you buried. It does not mind if the answer is nobody. It minds if you hesitate.',
          ),
          MapScene(
            chapterId: 'keep_crown',
            title: 'Crown of Salt',
            subtitle: 'An ending, if you want it',
            excerpt:
                'You can leave the crown on the stair. The sea will take the story from here, and it will not give it back.',
            isEnding: true,
            locationTag: 'Ending',
          ),
        ],
      ),
      MapLocation(
        id: 4,
        key: 'pinewood',
        displayName: 'Pinewood',
        description:
            'Straight trees and a path that keeps moving an inch to the left.',
        background: 'pine_day',
        dx: 0.80,
        dy: 0.50,
        scenes: [
          MapScene(
            chapterId: 'pine_quiet',
            title: 'Under the Pines',
            subtitle: 'The light comes down in coins',
            excerpt:
                'Nothing here wants a conversation. That is why the hermit stayed, and why the path uphill feels like a favor.',
          ),
        ],
      ),
      MapLocation(
        id: 5,
        key: 'cave',
        displayName: "Hermit's Cave",
        description:
            'A dark mouth in the ridge. Smoke, sometimes. Never a fire you can see.',
        background: 'cave_mouth',
        dx: 0.78,
        dy: 0.18,
        locked: true,
        condition: 'met_hermit == true',
        scenes: [
          MapScene(
            chapterId: 'cave_hermit',
            title: 'The Hermit Speaks',
            subtitle: 'Only after Pinewood',
            excerpt:
                'He has already poured two cups. "You walked past the market first," he says. "That tells me which lie you prefer."',
            locationTag: 'Interior',
          ),
        ],
      ),
      MapLocation(
        id: 6,
        key: 'moonwell',
        displayName: 'The Moonwell',
        description:
            'A round pool that holds the moon even at noon, which feels rude.',
        background: 'well_moon',
        dx: 0.40,
        dy: 0.28,
        scenes: [
          MapScene(
            chapterId: 'well_wish',
            title: 'A Coin for the Well',
            subtitle: 'It spends wishes badly',
            excerpt:
                'The coin does not sink. It sits on the reflection and waits for you to say the wish out loud, where it can be overheard.',
            isRepeatable: true,
          ),
          MapScene(
            chapterId: 'well_night',
            title: 'When the Moon Sits in the Water',
            subtitle: 'Stay until it fits',
            excerpt:
                'If you wait long enough the reflection climbs out and stands where you were standing. It is a better listener than you are.',
          ),
        ],
      ),
    ],
    links: [
      MapLink(fromId: 1, toId: 2, travelText: 'Climb up to the lanterns'),
      MapLink(fromId: 1, toId: 6, travelText: 'Follow the tide path inland'),
      MapLink(fromId: 2, toId: 3, travelText: 'Take the keep stair'),
      MapLink(
        fromId: 2,
        toId: 4,
        travelText: 'The north road, under the pines',
      ),
      MapLink(
        fromId: 4,
        toId: 5,
        travelText: 'The deer trail up to the cave',
        condition: 'met_hermit == true',
      ),
      MapLink(fromId: 3, toId: 6, travelText: 'Along the west wall'),
    ],
  ),
  MapWorld(
    id: 'rain',
    style: MapStyle.neonDistrict,
    shortName: 'Neon',
    title: 'Rain District',
    blurb:
        'A city after midnight. Districts are the locations. The glowing lines are how you cross.',
    palette: _neonPalette,
    startLocationId: 1,
    locations: [
      MapLocation(
        id: 1,
        key: 'platform',
        displayName: 'Platform 4',
        description:
            'The last train already left. The platform is still pretending it might come back.',
        background: 'platform_rain',
        dx: 0.50,
        dy: 0.80,
        events: [
          MapEvent(
            eventKey: 'announcement',
            content:
                'The speaker says a station name that is not on any map you own.',
          ),
        ],
        scenes: [
          MapScene(
            chapterId: 'platform_wait',
            title: 'Missed on Purpose',
            subtitle: 'You let it go',
            excerpt:
                'You had a ticket. You watched the doors shut anyway. The rain makes a small polite sound on the yellow line.',
          ),
          MapScene(
            chapterId: 'platform_return',
            title: 'The Empty Carriage',
            subtitle: 'Lights where the tunnel bends',
            excerpt:
                'The train slows, and the doors open. The car is empty except for a coat on a seat.',
            isRepeatable: true,
          ),
        ],
      ),
      MapLocation(
        id: 2,
        key: 'arcade',
        displayName: 'Neon Arcade',
        description:
            'A block of machines that pay out in secrets if you lose badly enough.',
        background: 'arcade_glow',
        dx: 0.24,
        dy: 0.56,
        scenes: [
          MapScene(
            chapterId: 'arcade_high_score',
            title: 'High Score, Wrong Name',
            subtitle: 'The cabinet in the back',
            excerpt:
                'The top score is yours. The initials are not. The machine would like you to try again.',
          ),
        ],
      ),
      MapLocation(
        id: 3,
        key: 'rooftop',
        displayName: 'Rooftop Garden',
        description:
            'Tomatoes, string lights, and a view of every bad decision in the district.',
        background: 'roof_night',
        dx: 0.76,
        dy: 0.46,
        scenes: [
          MapScene(
            chapterId: 'roof_tomatoes',
            title: 'Something Still Grows Here',
            subtitle: 'Above the rain',
            excerpt:
                'She hands you a tomato still warm from a lamp. "Eat it before you go downstairs," she says. "Downstairs lies about fruit."',
          ),
          MapScene(
            chapterId: 'roof_edge',
            title: 'The Edge of the Block',
            subtitle: 'An ending with the city underneath',
            excerpt:
                'You can stay up here. The story will keep going in the streets without you, which is a kind of mercy.',
            isEnding: true,
            locationTag: 'Ending',
          ),
        ],
      ),
      MapLocation(
        id: 4,
        key: 'subway',
        displayName: 'Subway Cathedral',
        description:
            'A station tiled like a church, used now by people who need to be between places.',
        background: 'subway_tile',
        dx: 0.40,
        dy: 0.32,
        scenes: [
          MapScene(
            chapterId: 'subway_hymn',
            title: 'Hymn for a Closed Line',
            subtitle: 'The busker knows the second verse',
            excerpt:
                'He will teach it to you if you stand where the third rail used to be. The echo finishes the lines you skip.',
          ),
        ],
      ),
      MapLocation(
        id: 5,
        key: 'archive',
        displayName: 'The Archive',
        description:
            'A basement of unlabeled tapes. The door reads you before it reads your key.',
        background: 'archive_dark',
        dx: 0.74,
        dy: 0.16,
        locked: true,
        condition: 'clearance >= 2',
        scenes: [
          MapScene(
            chapterId: 'archive_tape',
            title: 'Play the Unlabeled One',
            subtitle: 'Needs clearance',
            excerpt:
                'Your voice is already on the tape, explaining why you came. It asks you not to interrupt yourself.',
            locationTag: 'Interior',
          ),
        ],
      ),
      MapLocation(
        id: 6,
        key: 'docks',
        displayName: 'River Docks',
        description:
            'The river is black and full of reflected signs. Boats knock like someone at a door.',
        background: 'docks_neon',
        dx: 0.18,
        dy: 0.78,
        scenes: [
          MapScene(
            chapterId: 'docks_ferry',
            title: 'A Boat With No Number',
            subtitle: 'It leaves when you decide',
            excerpt:
                'The pilot does not ask where. She asks what you are willing to stop hearing when you get there.',
            isRepeatable: true,
          ),
        ],
      ),
    ],
    links: [
      MapLink(fromId: 1, toId: 2, travelText: 'Cut through the arcade awnings'),
      MapLink(
        fromId: 1,
        toId: 6,
        travelText: 'Down the service stairs to the river',
      ),
      MapLink(fromId: 2, toId: 4, travelText: 'Follow the closed line north'),
      MapLink(fromId: 6, toId: 3, travelText: 'Fire escape, then the garden'),
      MapLink(fromId: 4, toId: 3, travelText: 'Up through the tiled stair'),
      MapLink(
        fromId: 3,
        toId: 5,
        travelText: 'The maintenance door behind the planters',
        condition: 'clearance >= 2',
      ),
    ],
  ),
  MapWorld(
    id: 'isles',
    style: MapStyle.tideIslands,
    shortName: 'Isles',
    title: 'The Low Isles',
    blurb:
        'Each place is an island. The dashed lines are ferries, which is all a connection needs to be.',
    palette: _tidePalette,
    startLocationId: 1,
    locations: [
      MapLocation(
        id: 1,
        key: 'pier',
        displayName: 'Tide Pier',
        description:
            'A pier that spends half the day underwater and does not consider that a problem.',
        background: 'pier_foam',
        dx: 0.50,
        dy: 0.74,
        events: [
          MapEvent(
            eventKey: 'bell',
            content:
                'A bell buoy knocks three times, then waits to see what you do with the fourth.',
          ),
        ],
        scenes: [
          MapScene(
            chapterId: 'pier_landing',
            title: 'Barefoot on the Planks',
            subtitle: 'The ferry has already gone',
            excerpt:
                'Your shoes are on a different island. A child offers you a dry pair that are exactly your size, which is worse.',
          ),
        ],
      ),
      MapLocation(
        id: 2,
        key: 'lighthouse',
        displayName: 'Gull Lighthouse',
        description:
            'White stone, a tired lamp, and gulls who rent the railing.',
        background: 'light_house',
        dx: 0.76,
        dy: 0.28,
        scenes: [
          MapScene(
            chapterId: 'light_keeper',
            title: 'The Keeper’s Spare Key',
            subtitle: 'It opens the sealed door',
            excerpt:
                'The key fits a door you have not found. The keeper says, "Then you are expected," and puts the kettle on.',
          ),
          MapScene(
            chapterId: 'light_dark',
            title: 'Leave the Lamp Unlit',
            subtitle: 'An ending for the shipping lane',
            excerpt:
                'One dark night is enough. The rocks will do the rest of the storytelling, and none of it will be kind.',
            isEnding: true,
            locationTag: 'Ending',
          ),
        ],
      ),
      MapLocation(
        id: 3,
        key: 'kelp',
        displayName: 'Kelp Market',
        description:
            'Boats tied in a loose circle, selling whatever the tide brought in green.',
        background: 'kelp_boats',
        dx: 0.28,
        dy: 0.48,
        scenes: [
          MapScene(
            chapterId: 'kelp_trade',
            title: 'Green for Gold',
            subtitle: 'The middle boat',
            excerpt:
                'She weighs a handful of kelp like jewelry. "This one remembers a wreck," she says. "Do you want the memory or the metal?"',
          ),
        ],
      ),
      MapLocation(
        id: 4,
        key: 'chapel',
        displayName: 'Sunken Chapel',
        description:
            'The roof is still above water. The pews have opinions about fish.',
        background: 'chapel_tide',
        dx: 0.56,
        dy: 0.40,
        scenes: [
          MapScene(
            chapterId: 'chapel_psalm',
            title: 'A Psalm for Low Tide',
            subtitle: 'Stand on the pews',
            excerpt:
                'The hymn is carved where the waterline sits at noon. You can read it if you don’t mind your cuffs.',
            isRepeatable: true,
          ),
        ],
      ),
      MapLocation(
        id: 5,
        key: 'inn',
        displayName: 'Driftwood Inn',
        description:
            'One room, four walls that used to be hulls, and a kettle that is never quite off the boil.',
        background: 'inn_wood',
        dx: 0.22,
        dy: 0.24,
        scenes: [
          MapScene(
            chapterId: 'inn_bed',
            title: 'The Room That Faces Every Direction',
            subtitle: 'Windows on all four hulls',
            excerpt:
                'Each window shows a different weather. The innkeeper asks which one you want to wake up inside.',
          ),
        ],
      ),
      MapLocation(
        id: 6,
        key: 'reef',
        displayName: 'Storm Reef',
        description:
            'Black rock with a path that only exists while the water is pulling back.',
        background: 'reef_storm',
        dx: 0.82,
        dy: 0.62,
        locked: true,
        condition: 'tide_is_out == true',
        scenes: [
          MapScene(
            chapterId: 'reef_walk',
            title: 'Walk While It Lets You',
            subtitle: 'The tide has to be out',
            excerpt:
                'The path is ribs of stone and old chain. Something under the next pool is wearing a bell like a necklace.',
            locationTag: 'Interior',
          ),
        ],
      ),
    ],
    links: [
      MapLink(fromId: 1, toId: 3, travelText: 'Ferry west, to the kelp boats'),
      MapLink(fromId: 1, toId: 4, travelText: 'A short hop to the chapel roof'),
      MapLink(
        fromId: 3,
        toId: 5,
        travelText: 'North, before the inn’s kettle boils over',
      ),
      MapLink(
        fromId: 4,
        toId: 2,
        travelText: 'The long ferry to the lighthouse',
      ),
      MapLink(fromId: 4, toId: 5, travelText: 'Cut across the inner channel'),
      MapLink(
        fromId: 2,
        toId: 6,
        travelText: 'Only when the reef path shows',
        condition: 'tide_is_out == true',
      ),
    ],
  ),
  MapWorld(
    id: 'halcyon',
    style: MapStyle.orbitalDeck,
    shortName: 'Orbit',
    title: 'Halcyon Deck',
    blurb:
        'A station drawn like a deck plan. Modules are scenes. The vault at the center stays shut.',
    palette: _orbitPalette,
    startLocationId: 1,
    locations: [
      MapLocation(
        id: 1,
        key: 'dock',
        displayName: 'Docking Ring',
        description:
            'Clamps, a yellow warning you have already ignored, and the smell of cold metal.',
        background: 'dock_ring',
        dx: 0.50,
        dy: 0.78,
        events: [
          MapEvent(
            eventKey: 'clamp',
            content: 'The clamp cycle completes. Nobody asked it to.',
            oneTime: false,
          ),
        ],
        scenes: [
          MapScene(
            chapterId: 'dock_arrival',
            title: 'Hard Dock',
            subtitle: 'The ring takes your ship',
            excerpt:
                'The station says your name with a slight delay, as if it had to look you up in a room you are not allowed to see.',
          ),
        ],
      ),
      MapLocation(
        id: 2,
        key: 'hydro',
        displayName: 'Hydroponics',
        description:
            'Warm, wet, and louder with leaves than a room this size should be.',
        background: 'hydro_green',
        dx: 0.24,
        dy: 0.56,
        scenes: [
          MapScene(
            chapterId: 'hydro_shift',
            title: 'Second Shift in the Leaves',
            subtitle: 'The basil is lying',
            excerpt:
                'The grower says the basil has been repeating a distress call in a language made of scent. She is only half joking.',
          ),
        ],
      ),
      MapLocation(
        id: 3,
        key: 'glass',
        displayName: 'Observation Glass',
        description:
            'A bowl of window. The planet below looks like a careful painting of weather.',
        background: 'glass_bowl',
        dx: 0.76,
        dy: 0.44,
        scenes: [
          MapScene(
            chapterId: 'glass_watch',
            title: 'Count the Storms',
            subtitle: 'They move when you blink',
            excerpt:
                'You count seven storms. You blink and there are six, arranged like someone tidied them for a guest.',
            isRepeatable: true,
          ),
          MapScene(
            chapterId: 'glass_stay',
            title: 'Stay at the Glass',
            subtitle: 'An ending in orbit',
            excerpt:
                'You can give the station your shift and keep the window. The story will dock without you.',
            isEnding: true,
            locationTag: 'Ending',
          ),
        ],
      ),
      MapLocation(
        id: 4,
        key: 'spine',
        displayName: 'Engine Spine',
        description:
            'A long throat of maintenance lights. The hum sits in your teeth.',
        background: 'spine_hum',
        dx: 0.50,
        dy: 0.22,
        scenes: [
          MapScene(
            chapterId: 'spine_walk',
            title: 'Walk the Spine',
            subtitle: 'Don’t touch the white rails',
            excerpt:
                'Every hundred steps a panel has been polished by hands. The handprints are different sizes and the same habit.',
          ),
        ],
      ),
      MapLocation(
        id: 5,
        key: 'quiet',
        displayName: 'Quiet Quarter',
        description:
            'Bunks, a shuttered canteen, and a rule about speaking softly that everyone actually keeps.',
        background: 'quiet_bunks',
        dx: 0.28,
        dy: 0.30,
        scenes: [
          MapScene(
            chapterId: 'quiet_bunk',
            title: 'The Bunk With Your Name',
            subtitle: 'You did not book it',
            excerpt:
                'The tag is in your handwriting. The date is the day you decided to come here, written before you decided.',
          ),
        ],
      ),
      MapLocation(
        id: 6,
        key: 'core',
        displayName: 'Core Vault',
        description:
            'The center of the deck. The door is a circle of warm metal that refuses to be a door yet.',
        background: 'core_vault',
        dx: 0.50,
        dy: 0.50,
        locked: true,
        condition: 'core_key == true',
        scenes: [
          MapScene(
            chapterId: 'core_open',
            title: 'The Door Agrees',
            subtitle: 'Needs the core key',
            excerpt:
                'It opens on a room the size of a confession. In the middle is a chair, and the chair is facing you already.',
            locationTag: 'Interior',
          ),
        ],
      ),
    ],
    links: [
      MapLink(
        fromId: 1,
        toId: 2,
        travelText: 'Port corridor, past the moss lockers',
      ),
      MapLink(fromId: 1, toId: 3, travelText: 'Starboard, toward the glass'),
      MapLink(fromId: 2, toId: 5, travelText: 'Up-ring into the quarter'),
      MapLink(
        fromId: 5,
        toId: 4,
        travelText: 'Through the pressure door to the spine',
      ),
      MapLink(fromId: 3, toId: 4, travelText: 'The long windowed gantry'),
      MapLink(
        fromId: 4,
        toId: 6,
        travelText: 'The radial shaft to the vault',
        condition: 'core_key == true',
      ),
      MapLink(
        fromId: 3,
        toId: 6,
        travelText: 'Maintenance crawl to the core',
        condition: 'core_key == true',
      ),
    ],
  ),
];
