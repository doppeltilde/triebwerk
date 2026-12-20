import 'package:material_ui/material_ui.dart';
import 'package:triebwerk_narrative_session/triebwerk_narrative_session.dart';

import 'player.dart';
import 'stage_palette.dart';

/// Runtime state for one person on a floor plan.
class NpcActorData {
  NpcActorData({
    required this.npc,
    required this.position,
    this.interactable = true,
    this.generic = false,
    this.wait = 0,
    List<Offset>? route,
  }) : route = route ?? <Offset>[];

  final NpcDef npc;
  Offset position;
  double facing = 0;
  bool moving = false;
  final bool interactable;
  final bool generic;
  bool leaving = false;
  bool gone = false;
  final List<Offset> route;
  int routeIndex = 0;
  double wait;
}

/// Short lines spoken by ambient, non-story people.
String genericNpcLine(String id) {
  const lines = [
    'Nice day, isn’t it?',
    'Just looking around.',
    'Busy, but fine.',
    'Hello.',
    'Don’t mind me.',
    'Have you been here long?',
  ];
  return lines[id.hashCode.abs() % lines.length];
}

/// Drawn person. Ambient visitors stay tappable and answer with [genericNpcLine].
class NpcActor extends StatelessWidget {
  const NpcActor({
    super.key,
    required this.id,
    required this.name,
    required this.skinTone,
    required this.outfitTone,
    required this.nearby,
    required this.interactable,
    required this.showPulse,
    required this.facing,
    required this.moving,
    required this.elapsed,
    required this.textScale,
    required this.onTap,
    this.ambient = false,
  });

  final String id;
  final String name;
  final Color skinTone;
  final Color outfitTone;
  final bool nearby;
  final bool interactable;
  final bool showPulse;
  final double facing;
  final bool moving;
  final double elapsed;
  final double textScale;
  final VoidCallback onTap;
  final bool ambient;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: interactable,
      label: interactable ? 'Talk to $name' : name,
      child: GestureDetector(
        onTap: interactable ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: Column(
          key: ValueKey(
            ambient ? 'interior-npc-ambient-$id' : 'interior-npc-$id',
          ),
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: const Size(34, 34),
              painter: CharacterGlyphPainter(
                skinTone: skinTone,
                outfitTone: outfitTone,
                facing: facing,
                moving: moving,
                elapsed: elapsed,
                nearby: nearby,
                showPulse: showPulse,
              ),
            ),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'lexend',
                fontSize: 9 * textScale,
                color: StagePalette.darkInk,
                shadows: const [
                  Shadow(color: StagePalette.cream, blurRadius: 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
