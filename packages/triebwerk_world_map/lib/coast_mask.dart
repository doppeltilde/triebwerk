import 'package:material_ui/material_ui.dart';
import 'package:triebwerk_aquatic/triebwerk_aquatic.dart';

int terrainCoast(int seed) => generateWaterBodies(seed).oceanSide;

bool inWater(Offset normalized, int seed) =>
    generateWaterBodies(seed).inOcean(normalized.dx, normalized.dy);

Path coastPath(Size size, int seed) =>
    oceanPath(generateWaterBodies(seed), size);
