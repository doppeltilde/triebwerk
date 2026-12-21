import 'package:material_ui/material_ui.dart';
import 'package:triebwerk_flora/triebwerk_flora.dart';

import 'biome.dart';
import 'map_theme.dart';

FloraColors floraColorsFromTheme(MapTheme theme, {Color? leaf}) {
  return FloraColors(
    bark: theme.railTie,
    leaf: leaf ?? theme.treeA,
    leafDark: theme.treeB,
    bloom: theme.treeC,
    snow: theme.snow,
    shadow: theme.shadow,
  );
}

FloraKind floraKindForBiome(Biome biome) {
  return switch (biome) {
    Biome.mountains || Biome.alpine || Biome.boreal => FloraKind.pine,
    Biome.desert || Biome.badlands => FloraKind.cactus,
    Biome.savanna || Biome.steppe => FloraKind.savanna,
    Biome.tundra || Biome.mediterranean => FloraKind.bush,
    Biome.volcanic => FloraKind.bush,
    Biome.jungle || Biome.tropicalCoast => FloraKind.palm,
    Biome.wetlands => FloraKind.reed,
    Biome.temperate => FloraKind.broadleaf,
  };
}

void paintMapFlora(
  Canvas canvas,
  Offset root, {
  required FloraKind kind,
  required int seed,
  required double height,
  required MapTheme theme,
  Color? leaf,
  bool shadow = true,
}) {
  paintFlora(
    canvas,
    root,
    kind: kind,
    seed: seed,
    height: height,
    colors: floraColorsFromTheme(theme, leaf: leaf),
    winter: theme.winter,
    shadow: shadow,
  );
}
