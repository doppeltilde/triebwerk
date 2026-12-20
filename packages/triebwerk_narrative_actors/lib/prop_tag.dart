import 'package:material_ui/material_ui.dart';

import 'stage_palette.dart';

/// Tappable label for an interior object.
class PropTag extends StatelessWidget {
  const PropTag({
    super.key,
    required this.label,
    required this.color,
    required this.textScale,
    required this.onTap,
  });

  final String label;
  final Color color;
  final double textScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: StagePalette.darkInk, width: 1),
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: Color(0x221A232C),
                blurRadius: 3,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'lexend',
                fontSize: 10 * textScale,
                color: StagePalette.darkInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
