/// The meadow as a realtime 3D world with flutter_scene (fscene.dev),
/// built from the same [generateMeadow] seed that paints the 2D side
/// view: the terrain samples [meadowLandHeight] and paints its vertices
/// with [meadowGroundPaint], the trees grow from [meadowCrownMasses],
/// the rocks extrude their cut polygons, the grass and flowers scatter
/// as instanced draws, and distant cliffs and clouds close the horizon
/// the way the reference's finished meadow does.
library;

import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'meadow_3d_assets.dart';
import 'meadow_3d_textures.dart';
import 'package:triebwerk_meadow/triebwerk_meadow.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// Toward the sun: the reference `SUN` vector, normalized.
final meadowSunToward = vm.Vector3(-0.60, 0.70, -0.38).normalized();

/// The anime sky and sun: a bright day gradient sky with an HDR sun disk
/// (also baked into the image-based lighting) and a directional sun whose
/// color is the reference sun tint. Must run after
/// `Scene.initializeStaticResources`.
void setupMeadowSkyAndSun(Scene scene) {
  final air = MeadowAir.anime;
  // Bright day sky, sampled off the reference's finished stills: an
  // azure zenith, a blue horizon, and green bounce below. Engine color
  // fields are linear, so these are the sRGB targets raised to 2.2.
  final sky = GradientSkySource(
    zenithColor: vm.Vector3(0.02, 0.08, 0.38),
    horizonColor: vm.Vector3(0.22, 0.40, 0.78),
    groundColor: vm.Vector3(0.20, 0.36, 0.12),
    sunDirection: meadowSunToward,
    sunColor: vm.Vector3(3.2, 2.9, 2.3),
  );
  scene.skybox = Skybox(sky);
  scene.skyEnvironment = SkyEnvironment(sky);
  scene.environmentIntensity = 0.12;
  scene.exposure = 1.1;

  // How the reference lights the meadow (daylight.ts, clear morning):
  // a warm sun and a strong hemisphere fill — pale blue from the sky,
  // green bounce from the ground.
  scene.directionalLight = DirectionalLight(
    // Travel direction: opposite of the direction toward the sun.
    direction: -meadowSunToward,
    color: vm.Vector3(1.0, 0.94, 0.80),
    intensity: 2.2,
    // Ground shadows are baked into the terrain and grass vertex
    // colors (_sunVisibility) — deterministic in every render path.
    castsShadow: false,
    shadowMapResolution: 2048,
    shadowStrength: 0.9,
    shadowSoftness: 0.12,
    // Bias scaled to the texel footprint of a 2048 map, otherwise
    // vertical faces self-shadow (acne).
    shadowNormalBias: 0.02,
    shadowDepthBias: 0.01,
  );
  scene.add(
    Node()
      ..addComponent(
        HemisphereLightComponent(
          HemisphereLight(
            skyColor: vm.Vector3(0.62, 0.84, 1.0),
            groundColor: vm.Vector3(0.46, 0.58, 0.28),
            intensity: 0.9,
          ),
        ),
      ),
  );

  // Aerial perspective: the reference's linear fog in the haze color,
  // so distant hills and cliffs dissolve into the horizon.
  scene.fog
    ..enabled = true
    ..mode = FogMode.linear
    ..color = vm.Vector3(air.haze.r, air.haze.g, air.haze.b)
    ..start = 60
    ..end = 420;
}

/// Ambient occlusion and screen-space reflections: contact shadows
/// where grass, rocks, and trunks meet the ground, and sky reflections
/// on the smoother stone. Must run after
/// `Scene.initializeStaticResources`.
void setupMeadowEffects(Scene scene) {
  // Post: dither kills sky-gradient banding, grading restores the
  // reference's rich saturation and contrast, a touch of bloom softens
  // the highlights.
  scene.postProcess.dither = true;
  // A whisper of grain masks any residual gradient banding.
  scene.postProcess.filmGrain
    ..enabled = true
    ..intensity = 0.05;
  scene.postProcess.colorGrading
    ..enabled = true
    ..saturation = 1.10
    ..vibrance = 0.10
    ..contrast = 1.10
    ..temperature = 0.06;
  scene.postProcess.bloom
    ..enabled = true
    ..threshold = 1.6
    ..intensity = 0.06
    ..scatter = 0.8;
  scene.ambientOcclusion.enabled = false;
  scene.ambientOcclusion.radius = 0.35;
  scene.ambientOcclusion.intensity = 0.35;
  scene.screenSpaceReflections.enabled = true;
}

/// A camera node with a perspective projection, activated as the
/// scene's primary camera. Attach an [OrbitCameraController] to it for
/// interactive orbiting.
Node buildMeadowCameraNode() {
  final node = Node();
  node.addComponent(
    CameraComponent(
      projection: PerspectiveProjection(
        fovRadiansY: 50 * math.pi / 180,
        far: 600,
      ),
      activateOnMount: true,
    ),
  );
  return node;
}

/// Rebuilds the world content under [root] for [seed]. Call after
/// [setupMeadowSkyAndSun]; safe to call again on a seed change
/// (clears [root] first). Must run after
/// `Scene.initializeStaticResources`.
///
/// Every surface uses [PhysicallyBasedMaterial] with roughness tuned
/// per material: matte turf, grass, and stone, leaves and bark at 0.9.
/// Per-vertex colors carry the painted albedo; the sun, hemisphere
/// fill, and sky environment do the shading.
Future<void> buildMeadowWorld(Node root, int seed) async {
  root.removeAll();
  final meadow = generateMeadow(seed);
  final rng = MeadowRng(seed + 777);
  final centerX = meadow.width / 2;
  // Crown and boulder spheres the baked sun shadows march against.
  final occluders = <_SunOccluder>[];

  // The terrain: the same height field and ground paint as the 2D view,
  // reaching far enough back that the horizon cliffs stand on ground.
  root.add(
    Node(
      mesh: Mesh(
        _buildTerrain(meadow, centerX, occluders),
        PhysicallyBasedMaterial()
          ..roughnessFactor = 1.0
          ..baseColorTexture = MeadowTextures.groundDetail(),
      ),
    ),
  );

  // Trees, each merged into one vertex-colored mesh.
  for (final tree in meadow.trees) {
    final worldX = tree.x - centerX;
    final z = rng.range(-35.0, 10.0);
    final groundY = meadowLandHeight(worldX, z);
    root.add(_buildTree(tree, worldX, groundY, z));
    final tc = math.cos(tree.turn);
    final ts = math.sin(tree.turn);
    for (final m in meadowCrownMasses(tree.kind)) {
      occluders.add(
        _SunOccluder(
          vm.Vector3(
            (m.x * tc + m.z * ts) * tree.size + worldX,
            m.y * tree.size + groundY,
            (m.z * tc - m.x * ts) * tree.size + z,
          ),
          m.rx * tree.size * 1.8,
        ),
      );
    }
  }

  // Rocks: the reference's sculpted GLB boulders (assets/models/, MIT —
  // see assets/ATTRIBUTION.md) with the meadow's painted stone material;
  // the procedural prisms remain as a fallback when the asset is absent.
  final rockMaterial = PhysicallyBasedMaterial()
    ..roughnessFactor = 0.85
    ..baseColorTexture = MeadowTextures.rockFace()
    ..baseColorFactor = vm.Vector4(0.58, 0.57, 0.53, 1)
    // The GLB's COLOR_0 is channel data for the original shaders.
    ..vertexColorWeight = 0;
  const rockNames = [
    'Near0', 'Near1', 'Near2', 'Near3', 'Near4', 'Near5',
    'Stone0', 'Stone1', 'Stone2', 'Stone3', 'Stone4', 'Stone5',
  ];
  var rockIndex = 0;
  for (final rock in meadow.rocks) {
    final worldX = rock.x - centerX;
    final z = rng.range(-25.0, 10.0);
    final groundY = meadowLandHeight(worldX, z) + 0.02;
    final turn = rng.range(0, math.pi * 2);
    occluders.add(
      _SunOccluder(
        vm.Vector3(worldX, groundY + rock.r * 0.4, z),
        rock.r * 1.3,
      ),
    );
    final glb = MeadowAssets.instanceRock(
      rockNames[rockIndex % rockNames.length],
      rockMaterial,
    );
    rockIndex++;
    if (glb != null) {
      root.add(
        Node(
          localTransform: vm.Matrix4.translation(
            vm.Vector3(worldX, groundY, z),
          )
            ..rotateY(turn)
            ..scaleByVector3(vm.Vector3.all(rock.r * 1.1)),
        )..add(glb),
      );
    } else {
      root.add(
        Node(
          localTransform: vm.Matrix4.translation(
            vm.Vector3(worldX, groundY, z),
          ),
          mesh: Mesh(
            _buildRock(rock, turn),
            PhysicallyBasedMaterial()
              ..roughnessFactor = 0.85
              ..baseColorTexture = MeadowTextures.rockFace(),
          ),
        ),
      );
    }
  }

  // Scree: the GLB pebbles scattered along the path.
  for (var i = 0; i < 10; i++) {
    final z = rng.range(-20.0, 25.0);
    final x = meadowPathX(z) + rng.range(-3.5, 3.5);
    final pebble = MeadowAssets.instancePebble('Pebble${i % 6}', rockMaterial);
    if (pebble == null) break;
    root.add(
      Node(
        localTransform: vm.Matrix4.translation(
          vm.Vector3(x, meadowLandHeight(x, z), z),
        )
          ..rotateY(rng.range(0, math.pi * 2))
          ..scaleByVector3(vm.Vector3.all(rng.range(0.5, 1.1))),
      )..add(pebble),
    );
  }

  // Framing trees and the foreground boulder compose the shot the way
  // the reference photograph does: big crowns at the frame edges and a
  // mossy boulder anchoring the near left.
  final framing = [
    (-14.0, 8.0, 1.4),
    (14.0, 10.0, 1.3),
    (-19.0, -8.0, 1.2),
  ];
  for (var i = 0; i < framing.length && i < meadow.trees.length; i++) {
    final spot = framing[i];
    final wx = spot.$1;
    final fz = spot.$2;
    final fgy = meadowLandHeight(wx, fz);
    final ftree = meadow.trees[i];
    final fsz = ftree.size * spot.$3;
    root.add(_buildTree(ftree, wx, fgy, fz, spot.$3));
    final fc = math.cos(ftree.turn);
    final fs = math.sin(ftree.turn);
    for (final m in meadowCrownMasses(ftree.kind)) {
      occluders.add(
        _SunOccluder(
          vm.Vector3(
            (m.x * fc + m.z * fs) * fsz + wx,
            m.y * fsz + fgy,
            (m.z * fc - m.x * fs) * fsz + fz,
          ),
          m.rx * fsz * 1.8,
        ),
      );
    }
  }
  if (meadow.rocks.isNotEmpty) {
    const bx = -7.0;
    const bz = 6.0;
    occluders.add(
      _SunOccluder(
        vm.Vector3(bx, meadowLandHeight(bx, bz) + 1.6, bz),
        3.8,
      ),
    );
    final great = MeadowAssets.instanceRock('Great0', rockMaterial);
    if (great != null) {
      root.add(
        Node(
          localTransform: vm.Matrix4.translation(
            vm.Vector3(bx, meadowLandHeight(bx, bz), bz),
          )
            ..rotateY(0.7)
            ..scaleByVector3(vm.Vector3.all(1.3)),
        )..add(great),
      );
    } else {
      root.add(
        Node(
          localTransform: vm.Matrix4.translation(
            vm.Vector3(bx, meadowLandHeight(bx, bz), bz),
          )..scaleByVector3(vm.Vector3(2.2, 2.2, 2.2)),
          mesh: Mesh(
            _buildRock(meadow.rocks.first, 0.7),
            PhysicallyBasedMaterial()
              ..roughnessFactor = 0.85
              ..baseColorTexture = MeadowTextures.rockFace(),
          ),
        ),
      );
    }
  }

  // Grass and flowers: instanced draws over the whole field.
  root.add(_buildGrass(meadow, occluders));
  root.add(_buildFlowers(meadow));
  if (MeadowAssets.life != null) root.add(_buildButterflies(meadow));

  // The horizon: the reference's gray cliffs and its fair-weather
  // clouds, both softened by the fog.
  root.add(_buildCliffs(meadow));
  root.add(_buildClouds(meadow));
}

/// sRGB fraction to linear, for vertex colors the engine reads as linear.
double _linear(double c) => math.pow(c.clamp(0.0, 1.0), 2.2).toDouble();

vm.Vector4 _linearColor(MeadowRgb c) =>
    vm.Vector4(_linear(c.r), _linear(c.g), _linear(c.b), 1);

/// A [GeometryBuilder] that remembers every vertex position and normal
/// and orients each triangle so its winding matches the authored normal
/// (the engine wants front faces counter-clockwise around the outward
/// normal). Degenerate triangles are dropped.
class _OrientedBuilder {
  _OrientedBuilder() : builder = GeometryBuilder(deduplicate: false);

  final GeometryBuilder builder;
  final List<vm.Vector3> _positions = [];
  final List<vm.Vector3> _normals = [];

  set normal(vm.Vector3 n) {
    builder.normal(n);
    _currentNormal = n;
  }

  vm.Vector3 _currentNormal = vm.Vector3(0, 0, 1);

  set color(vm.Vector4 c) => builder.color(c);

  /// Sets the texture coordinate for vertices added after this call.
  void texCoord(vm.Vector2 t) => builder.texCoord(t);

  int get vertexCount => builder.vertexCount;

  int addVertex(vm.Vector3 p) {
    _positions.add(p);
    _normals.add(_currentNormal);
    return builder.addVertex(p);
  }

  /// Adds the triangle wound so its geometric normal agrees with the
  /// authored vertex normal; drops zero-area triangles.
  void tri(int a, int b, int c) {
    final geo =
        (_positions[b] - _positions[a]).cross(_positions[c] - _positions[a]);
    if (geo.length2 < 1e-14) return;
    if (geo.dot(_normals[a]) >= 0) {
      builder.addTriangle(a, b, c);
    } else {
      builder.addTriangle(a, c, b);
    }
  }

  /// Adds the triangle with exactly this winding, no orientation check.
  void triRaw(int a, int b, int c) => builder.addTriangle(a, b, c);

  MeshGeometry build() => builder.build();
}

/// The terrain grid: [meadowLandHeight] for the shape, [meadowGroundPaint]
/// for the vertex colors, with smooth normals sampled from the height
/// field so the hills shade softly instead of faceting.
MeshGeometry _buildTerrain(
  MeadowScene meadow,
  double centerX,
  List<_SunOccluder> occluders,
) {
  const cols = 180;
  const rows = 160;
  const zMin = -160.0;
  const zMax = 45.0;
  // Wider than the meadow itself, so the camera never sees the edge.
  const xMargin = 25.0;
  const eps = 0.35;
  final builder = _OrientedBuilder();
  for (var r = 0; r <= rows; r++) {
    final z = zMin + (zMax - zMin) * r / rows;
    for (var c = 0; c <= cols; c++) {
      final x = (c / cols) * (meadow.width + 2 * xMargin) - centerX - xMargin;
      final y = meadowLandHeight(x, z);
      // The height field's gradient, as a smooth up-facing normal.
      final paint = meadowGroundPaint(x, z, seed: meadow.seed)
          .scale(const MeadowRgb(0.85, 1.0, 1.12));
      // Baked sun visibility: hill and crown shadows cool the ground,
      // open sun warms it — the reference paints its shadows this way.
      final lit = _sunVisibility(x, y, z, occluders);
      builder
        ..normal = vm.Vector3(
          meadowLandHeight(x - eps, z) - meadowLandHeight(x + eps, z),
          2 * eps,
          meadowLandHeight(x, z - eps) - meadowLandHeight(x, z + eps),
        ).normalized()
        ..color = _shadeLinear(_linearColor(paint), lit)
        ..texCoord(vm.Vector2(x * 0.12, z * 0.12))
        ..addVertex(vm.Vector3(x, y, z));
    }
  }
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final v00 = r * (cols + 1) + c;
      final v10 = v00 + 1;
      final v01 = v00 + cols + 1;
      final v11 = v01 + 1;
      builder
        ..tri(v00, v01, v10)
        ..tri(v10, v01, v11);
    }
  }
  return builder.build();
}

/// One tree as two meshes: a tapered trunk tube with bark vertex
/// colors, and crown cards carrying the painted leaf cluster, tinted
/// by the tree's leaf color (green or gold).
Node _buildTree(
  MeadowTree tree,
  double worldX,
  double groundY,
  double z, [
  double sizeScale = 1.0,
]) {
  final size = tree.size * sizeScale;
  final turn = tree.turn;
  final c = math.cos(turn);
  final s = math.sin(turn);
  vm.Vector3 place(double x, double y, double depth) => vm.Vector3(
        (x * c + depth * s) * size + worldX,
        y * size + groundY,
        (depth * c - x * s) * size + z,
      );

  final masses = meadowCrownMasses(tree.kind);
  final fork = meadowForks[tree.kind.index];
  final thick = meadowGirth[tree.kind.index] * size * 0.9;
  final bark = meadowBarks[tree.bark].scale(const MeadowRgb(1.2, 1.15, 1.1));

  final trunk = _OrientedBuilder();
  // The trunk leans from its foot to the fork, then into the heart.
  _addTube(
    trunk,
    [
      place(0, -0.45, 0),
      place(fork.$1, fork.$2, 0),
      place(masses.first.x, masses.first.y, masses.first.z),
    ],
    [thick * 0.85, thick * 0.6, thick * 0.3],
    bark,
  );

  final crown = _OrientedBuilder();
  final leafTint = tree.tint.scale(const MeadowRgb(1.15, 1.15, 1.15));
  for (final m in masses) {
    final center = place(m.x, m.y, m.z);
    final rx = m.rx * size * 1.6;
    final ry = m.ry * size * 1.6;
    for (var plane = 0; plane < 3; plane++) {
      _addCrownCard(crown, center, rx, ry, plane, leafTint);
    }
  }

  // A lower crown cluster fills the mid-trunk so tall kinds do not
  // read as bare poles.
  final midY = fork.$2 + (masses.first.y - fork.$2) * 0.45;
  for (var plane = 0; plane < 3; plane++) {
    _addCrownCard(
      crown,
      place(fork.$1 * 0.6, midY, 0),
      size * 1.1,
      size * 0.8,
      plane,
      leafTint,
    );
  }

  return Node()
    ..add(
      Node(
        mesh: Mesh(
          trunk.build(),
          PhysicallyBasedMaterial()..roughnessFactor = 0.9,
        ),
      ),
    )
    ..add(
      Node(
        mesh: Mesh(
          crown.build(),
          PhysicallyBasedMaterial()
            ..roughnessFactor = 0.9
            ..baseColorTexture = MeadowTextures.leafCluster()
            ..alphaMode = AlphaMode.mask
            ..alphaCutoff = 0.4,
        ),
      ),
    );
}

/// One alpha-tested card of painted leaves in [plane] (0: XY, 1: ZY,
/// 2: XZ), added in both windings with an up normal so the crown is
/// lit like the turf from every side.
void _addCrownCard(
  _OrientedBuilder builder,
  vm.Vector3 center,
  double rx,
  double ry,
  int plane,
  MeadowRgb tint,
) {
  final color = _linearColor(tint);
  const corners = [(-1.0, -1.0), (1.0, -1.0), (-1.0, 1.0), (1.0, 1.0)];
  const uvs = [(0.0, 1.0), (1.0, 1.0), (0.0, 0.0), (1.0, 0.0)];
  final base = builder.vertexCount;
  for (var i = 0; i < 4; i++) {
    final u = corners[i].$1;
    final v = corners[i].$2;
    final offset = switch (plane) {
      0 => vm.Vector3(u * rx, v * ry, 0),
      1 => vm.Vector3(0, v * ry, u * rx),
      _ => vm.Vector3(u * rx, 0, v * ry),
    };
    builder
      ..normal = vm.Vector3(0, 1, 0)
      ..color = color
      ..texCoord(vm.Vector2(uvs[i].$1, uvs[i].$2))
      ..addVertex(center + offset);
  }
  builder
    ..triRaw(base, base + 1, base + 2)
    ..triRaw(base, base + 2, base + 1)
    ..triRaw(base + 1, base + 3, base + 2)
    ..triRaw(base + 1, base + 2, base + 3);
}

/// A tapered tube through [points] with [radii], flat-shaded per side.
void _addTube(
  _OrientedBuilder builder,
  List<vm.Vector3> points,
  List<double> radii,
  MeadowRgb color,
) {
  const sides = 6;
  final base = builder.vertexCount;
  for (var i = 0; i < points.length; i++) {
    final p = points[i];
    final r = radii[i];
    for (var k = 0; k < sides; k++) {
      final a = k / sides * math.pi * 2;
      final normal = vm.Vector3(math.cos(a), 0.15, math.sin(a)).normalized();
      builder
        ..normal = normal
        ..color = _linearColor(color)
        ..addVertex(vm.Vector3(p.x + normal.x * r, p.y, p.z + normal.z * r));
    }
  }
  for (var i = 0; i < points.length - 1; i++) {
    for (var k = 0; k < sides; k++) {
      final a = base + i * sides + k;
      final b = base + i * sides + (k + 1) % sides;
      final c = a + sides;
      final d = b + sides;
      builder
        ..tri(a, c, b)
        ..tri(b, c, d);
    }
  }
}

/// A rock: its cut polygon extruded into a prism, flat-shaded per face,
/// with moss on the faces that look up.
MeshGeometry _buildRock(MeadowRock rock, double turn) {
  final builder = _OrientedBuilder();
  final poly = rock.polygon;
  final n = poly.length;
  if (n < 3) return builder.build();
  final halfDepth = rock.r * 0.75;
  final stone = MeadowRgb(0.98, 0.96, 0.90) * rock.tone;
  final moss = MeadowRgb.hex('#5F8F3E');

  // The turn is baked into the geometry (positions AND normals); the
  // node only translates.
  final c = math.cos(turn);
  final s = math.sin(turn);
  vm.Vector3 rot(double x, double y, double z) =>
      vm.Vector3(x * c + z * s, y, -x * s + z * c);

  // Albedo only: the scene lights do the shading, the way the reference
  // lights its rocks (MeshStandardMaterial with vertexColors).
  vm.Vector4 faceColor(vm.Vector3 normal, int face) {
    final tone = 0.92 + 0.16 * ((face * 0.618) % 1);
    var color = stone * tone;
    if (normal.y > 0.6) {
      color = color.mix(moss, 0.55);
    }
    return _linearColor(color);
  }

  // The centroid, so the back face can taper inward like a boulder
  // instead of reading as a box.
  var cx = 0.0;
  var cy = 0.0;
  for (final p in poly) {
    cx += p.dx;
    cy += p.dy;
  }
  cx /= n;
  cy /= n;
  const taper = 0.78;

  // Front (+Z) face, fanned from the first vertex; the back (-Z) face
  // is the same polygon tapered toward the centroid. The fan is
  // oriented per triangle, so concave polygons shade correctly.
  for (final side in [1.0, -1.0]) {
    final normal = rot(0, 0, side);
    builder.normal = normal;
    final color = faceColor(normal, side > 0 ? 0 : 1);
    final base = builder.vertexCount;
    for (final p in poly) {
      final px = side > 0 ? p.dx : cx + (p.dx - cx) * taper;
      final py = side > 0 ? p.dy : cy + (p.dy - cy) * taper;
      builder
        ..color = color
        ..texCoord(vm.Vector2(px * 0.35, py * 0.35))
        ..addVertex(rot(px, py, side * halfDepth));
    }
    for (var i = 1; i < n - 1; i++) {
      builder.tri(base, base + i, base + i + 1);
    }
  }

  // The sides, one quad per polygon edge, front edge full size and
  // back edge tapered.
  for (var i = 0; i < n; i++) {
    final a = poly[i];
    final b = poly[(i + 1) % n];
    final ex = b.dx - a.dx;
    final ey = b.dy - a.dy;
    final length = math.sqrt(ex * ex + ey * ey);
    if (length < 0.0001) continue;
    // Outward normal of a counter-clockwise polygon is (ey, -ex); the
    // triangle orientation check fixes polygons wound the other way.
    final normal = rot(ey / length, -ex / length, 0);
    builder.normal = normal;
    final color = faceColor(normal, i + 2);
    final base = builder.vertexCount;
    builder
      ..color = color
      ..texCoord(vm.Vector2(a.dx * 0.35, a.dy * 0.35))
      ..addVertex(rot(a.dx, a.dy, halfDepth))
      ..color = color
      ..texCoord(
        vm.Vector2(
          (cx + (a.dx - cx) * taper) * 0.35,
          (cy + (a.dy - cy) * taper) * 0.35,
        ),
      )
      ..addVertex(
        rot(cx + (a.dx - cx) * taper, cy + (a.dy - cy) * taper, -halfDepth),
      )
      ..color = color
      ..texCoord(vm.Vector2(b.dx * 0.35, b.dy * 0.35))
      ..addVertex(rot(b.dx, b.dy, halfDepth))
      ..color = color
      ..texCoord(
        vm.Vector2(
          (cx + (b.dx - cx) * taper) * 0.35,
          (cy + (b.dy - cy) * taper) * 0.35,
        ),
      )
      ..addVertex(
        rot(cx + (b.dx - cx) * taper, cy + (b.dy - cy) * taper, -halfDepth),
      );
    builder
      ..tri(base, base + 1, base + 2)
      ..tri(base + 2, base + 1, base + 3);
  }
  return builder.build();
}

/// The grass: one blade geometry drawn thousands of times as a single
/// instanced mesh, scattered on turf by the same soil rule as the 2D
/// view, each instance tinted by the turf tone where it stands. Every
/// triangle is added in both windings with an up-facing normal, so a
/// blade is lit like the turf from either side; the blade's own vertex
/// colors darken its root, shading it from deep green to bright tip.
Node _buildGrass(MeadowScene meadow, List<_SunOccluder> occluders) {
  final blade = _OrientedBuilder();
  // Two crossed quads carrying the painted tuft, pivot at the root,
  // added in both windings with an up normal so a card is lit from
  // either side.
  for (final angle in [0.0, math.pi / 2]) {
    final c = math.cos(angle);
    final sn = math.sin(angle);
    final base = blade.vertexCount;
    blade
      ..normal = vm.Vector3(0, 1, 0)
      ..color = vm.Vector4(1, 1, 1, 1)
      ..texCoord(vm.Vector2(0, 1))
      ..addVertex(vm.Vector3(-0.5 * c, 0, 0.5 * sn))
      ..texCoord(vm.Vector2(1, 1))
      ..addVertex(vm.Vector3(0.5 * c, 0, -0.5 * sn))
      ..texCoord(vm.Vector2(0, 0))
      ..addVertex(vm.Vector3(-0.5 * c, 1, 0.5 * sn))
      ..texCoord(vm.Vector2(1, 0))
      ..addVertex(vm.Vector3(0.5 * c, 1, -0.5 * sn));
    blade
      ..triRaw(base, base + 1, base + 2)
      ..triRaw(base, base + 2, base + 1)
      ..triRaw(base + 1, base + 3, base + 2)
      ..triRaw(base + 1, base + 2, base + 3);
  }

  final grass = InstancedMesh(
    geometry: blade.build(),
    material: PhysicallyBasedMaterial()
      ..roughnessFactor = 1.0
      ..baseColorTexture = MeadowTextures.grassTuft()
      ..alphaMode = AlphaMode.mask
      ..alphaCutoff = 0.15,
  );

  final rng = MeadowRng(meadow.seed + 778);
  var placed = 0;
  for (var gx = -meadow.width / 2 - 8;
      gx < meadow.width / 2 + 8 && placed < 90000;
      gx += 0.28) {
    for (var gz = -45.0; gz < 30.0 && placed < 90000; gz += 0.28) {
      final x = gx + rng.range(-0.3, 0.3);
      final z = gz + rng.range(-0.3, 0.3);
      if (meadowSoilAt(x, z) > 0.25) continue;
      if (rng.nextDouble() > 0.6) continue;
      final y = meadowLandHeight(x, z);
      final scale = rng.range(0.6, 1.2);
      final transform = vm.Matrix4.translation(vm.Vector3(x, y - 0.02, z))
        ..rotateY(rng.range(0, math.pi * 2))
        ..scaleByVector3(
          vm.Vector3(scale * 0.55, scale * rng.range(0.45, 0.8), scale * 0.55),
        );
      final tone = meadowNoise01(meadow.seed + 3, x * 0.55 + 4, z * 0.55);
      final paint = meadowTurfColor(tone)
          .mix(MeadowRgb.hex('#95CE4D'), 0.6);
      final lit = _sunVisibility(x, y, z, occluders, 6, false);
      grass.addInstance(
        transform,
        color: _shadeLinear(_linearColor(paint) * 1.35, lit),
      );
      placed++;
    }
  }

  // Thin blades self-shadow into acne at this shadow-map resolution,
  // so the grass casts no shadows; the terrain shades it instead.
  return Node()
    ..shadowCastingMode = ShadowCastingMode.off
    ..addComponent(InstancedMeshComponent(grass));
}

/// The flowers: small crossed petals on the turf, in the reference's
/// white, gold, and blue, one instanced draw like the grass.
Node _buildFlowers(MeadowScene meadow) {
  final petal = _OrientedBuilder();
  // Two crossed vertical quads, so a flower reads from every side.
  for (final angle in [0.0, math.pi / 2]) {
    final c = math.cos(angle);
    final s = math.sin(angle);
    final base = petal.vertexCount;
    petal
      ..normal = vm.Vector3(-s, 0.3, c).normalized()
      ..color = vm.Vector4(1, 1, 1, 1)
      ..addVertex(vm.Vector3(-0.07 * c, 0.22, 0.07 * s))
      ..addVertex(vm.Vector3(0.07 * c, 0.22, -0.07 * s))
      ..addVertex(vm.Vector3(-0.07 * c, 0.36, 0.07 * s))
      ..addVertex(vm.Vector3(0.07 * c, 0.36, -0.07 * s));
    petal
      ..tri(base, base + 1, base + 2)
      ..tri(base + 1, base + 3, base + 2);
  }

  final flowers = InstancedMesh(
    geometry: petal.build(),
    material: PhysicallyBasedMaterial()
      ..doubleSided = true
      ..roughnessFactor = 1.0,
  );

  final rng = MeadowRng(meadow.seed + 779);
  var placed = 0;
  for (var gx = -meadow.width / 2 - 6;
      gx < meadow.width / 2 + 6 && placed < 500;
      gx += 0.9) {
    for (var gz = -40.0; gz < 30.0 && placed < 500; gz += 0.9) {
      final x = gx + rng.range(-0.4, 0.4);
      final z = gz + rng.range(-0.4, 0.4);
      if (meadowSoilAt(x, z) > 0.2) continue;
      if (rng.nextDouble() > 0.2) continue;
      final y = meadowLandHeight(x, z);
      final scale = rng.range(0.7, 1.4);
      final transform = vm.Matrix4.translation(vm.Vector3(x, y, z))
        ..rotateY(rng.range(0, math.pi * 2))
        ..scaleByVector3(vm.Vector3(scale, scale, scale));
      flowers.addInstance(
        transform,
        color: _linearColor(
          meadowPetalColors[rng.nextInt(meadowPetalColors.length)],
        ),
      );
      placed++;
    }
  }

  return Node()
    ..shadowCastingMode = ShadowCastingMode.off
    ..addComponent(InstancedMeshComponent(flowers));
}

/// The horizon cliffs: broad flat-shaded stone prisms with mossy tops
/// and an irregular silhouette, plus a white waterfall strip down the
/// front-most face — the landmark of the reference's finished meadow,
/// softened by the fog.
Node _buildCliffs(MeadowScene meadow) {
  final builder = _OrientedBuilder();
  final falls = _OrientedBuilder();
  final tops = _OrientedBuilder();
  final rng = MeadowRng(meadow.seed + 780);
  final stone = MeadowRgb(0.62, 0.62, 0.60);
  final moss = MeadowRgb.hex('#5F8F3E');

  for (final spot in [
    (-45.0, -190.0, 30.0, 24.0),
    (25.0, -210.0, 38.0, 32.0),
    (85.0, -180.0, 24.0, 20.0),
  ]) {
    final cx = spot.$1;
    final cz = spot.$2;
    final radius = spot.$3;
    final height = spot.$4;
    final baseY = meadowLandHeight(cx, cz) - 2;
    const sides = 14;
    // Irregular cross-sections; the top ring gets its own radii, so
    // the silhouette breaks up instead of reading as a trapezoid.
    final radii = List.generate(
      sides,
      (_) => radius * rng.range(0.55, 1.45),
    );
    final topRadii = List.generate(
      sides,
      (_) => radius * rng.range(0.40, 0.95),
    );
    final topJitter = List.generate(
      sides,
      (_) => rng.range(0.72, 1.18),
    );
    final base = builder.vertexCount;
    // Bottom ring, top ring, and the mossy top center.
    for (var k = 0; k < sides; k++) {
      final a = k / sides * math.pi * 2;
      builder
        ..normal = vm.Vector3(math.cos(a), 0.1, math.sin(a)).normalized()
        ..color = _linearColor(stone * rng.range(0.7, 1.15))
        ..texCoord(vm.Vector2(k / sides * 10.0, 0))
        ..addVertex(
          vm.Vector3(
            cx + math.cos(a) * radii[k],
            baseY,
            cz + math.sin(a) * radii[k],
          ),
        );
    }
    for (var k = 0; k < sides; k++) {
      final a = k / sides * math.pi * 2;
      builder
        ..normal = vm.Vector3(math.cos(a), 0.1, math.sin(a)).normalized()
        ..color = _linearColor(stone * rng.range(0.7, 1.15))
        ..texCoord(vm.Vector2(k / sides * 10.0, height * 0.16))
        ..addVertex(
          vm.Vector3(
            cx + math.cos(a) * topRadii[k],
            baseY + height * topJitter[k],
            cz + math.sin(a) * topRadii[k],
          ),
        );
    }
    final topCenter = builder.vertexCount;
    builder
      ..normal = vm.Vector3(0, 1, 0)
      ..color = _linearColor(stone.mix(moss, 0.7))
      ..texCoord(vm.Vector2(0.5, height * 0.16))
      ..addVertex(vm.Vector3(cx, baseY + height * 0.95, cz));
    for (var k = 0; k < sides; k++) {
      final b0 = base + k;
      final b1 = base + (k + 1) % sides;
      final t0 = base + sides + k;
      final t1 = base + sides + (k + 1) % sides;
      builder
        ..tri(b0, t0, b1)
        ..tri(b1, t0, t1)
        ..tri(topCenter, t1, t0);
    }

    // The waterfall: a white strip down the front-most face, following
    // the face as it tapers, held half a metre proud of the stone.
    var bestK = 0;
    var bestZ = -1e9;
    for (var k = 0; k < sides; k++) {
      final kNext = (k + 1) % sides;
      final a0 = k / sides * math.pi * 2;
      final a1 = kNext / sides * math.pi * 2;
      final mz =
          (math.sin(a0) * radii[k] + math.sin(a1) * radii[kNext]) / 2;
      if (mz > bestZ) {
        bestZ = mz;
        bestK = k;
      }
    }
    final kNext = (bestK + 1) % sides;
    final a0 = bestK / sides * math.pi * 2;
    final a1 = kNext / sides * math.pi * 2;
    final bx0 = math.cos(a0) * radii[bestK];
    final bz0 = math.sin(a0) * radii[bestK];
    final bx1 = math.cos(a1) * radii[kNext];
    final bz1 = math.sin(a1) * radii[kNext];
    final tx0 = math.cos(a0) * topRadii[bestK];
    final tz0 = math.sin(a0) * topRadii[bestK];
    final tx1 = math.cos(a1) * topRadii[kNext];
    final tz1 = math.sin(a1) * topRadii[kNext];
    final mbx = cx + (bx0 + bx1) / 2;
    final mbz = cz + (bz0 + bz1) / 2;
    final mtx = cx + (tx0 + tx1) / 2;
    final mtz = cz + (tz0 + tz1) / 2;
    final edx = bx1 - bx0;
    final edz = bz1 - bz0;
    final elen = math.max(math.sqrt(edx * edx + edz * edz), 1e-6);
    final ux = edx / elen;
    final uz = edz / elen;
    final w = math.min(elen * 0.3, 1.1);
    final ox = mbx - cx;
    final oz = mbz - cz;
    final olen = math.max(math.sqrt(ox * ox + oz * oz), 1e-6);
    final px = ox / olen * 0.5;
    final pz = oz / olen * 0.5;
    final wBase = falls.vertexCount;
    final fall = MeadowRgb(0.92, 0.96, 1.0);
    falls
      ..normal = vm.Vector3(ox / olen, 0.2, oz / olen).normalized()
      ..color = _linearColor(fall)
      ..addVertex(
        vm.Vector3(mbx - ux * w + px, baseY + 1, mbz - uz * w + pz),
      )
      ..addVertex(
        vm.Vector3(mbx + ux * w + px, baseY + 1, mbz + uz * w + pz),
      )
      ..addVertex(
        vm.Vector3(
          mtx - ux * w * 0.7 + px,
          baseY + height * 0.85,
          mtz - uz * w * 0.7 + pz,
        ),
      )
      ..addVertex(
        vm.Vector3(
          mtx + ux * w * 0.7 + px,
          baseY + height * 0.85,
          mtz + uz * w * 0.7 + pz,
        ),
      );
    falls
      ..tri(wBase, wBase + 1, wBase + 2)
      ..tri(wBase + 1, wBase + 3, wBase + 2);

    // Trees and bushes on the cliff top, as in the reference.
    final topTint =
        MeadowRgb.hex('#4E7A3A').scale(const MeadowRgb(1.15, 1.15, 1.15));
    for (var t2 = 0; t2 < 2; t2++) {
      final tc = vm.Vector3(
        cx + rng.range(-0.35, 0.35) * radius,
        baseY + height * 0.95,
        cz + rng.range(-0.35, 0.35) * radius,
      );
      for (var plane = 0; plane < 3; plane++) {
        _addCrownCard(
          tops,
          tc,
          rng.range(3.0, 5.0),
          rng.range(2.0, 3.5),
          plane,
          topTint,
        );
      }
    }
  }

  return Node()
    ..shadowCastingMode = ShadowCastingMode.off
    ..add(
      Node(
        mesh: Mesh(
          builder.build(),
          PhysicallyBasedMaterial()
            ..roughnessFactor = 1.0
            ..baseColorTexture = MeadowTextures.rockFace(),
        ),
      ),
    )
    ..add(
      Node(
        mesh: Mesh(
          falls.build(),
          PhysicallyBasedMaterial()
            ..roughnessFactor = 1.0
            ..emissiveFactor = vm.Vector4(0.25, 0.28, 0.32, 1),
        ),
      ),
    )
    ..add(
      Node(
        mesh: Mesh(
          tops.build(),
          PhysicallyBasedMaterial()
            ..roughnessFactor = 0.9
            ..baseColorTexture = MeadowTextures.leafCluster()
            ..alphaMode = AlphaMode.mask
            ..alphaCutoff = 0.4,
        ),
      ),
    );
}

/// The painted sky: one wide billboard carrying cumulus, cirrus, and
/// birds, hanging beyond the cliffs. Slightly emissive so the paint
/// keeps its color, alpha-blended over the gradient sky. It faces +Z,
/// where the meadow's cameras live.
Node _buildClouds(MeadowScene meadow) {
  final builder = _OrientedBuilder();
  const halfWidth = 200.0;
  const halfHeight = 58.0;
  final center = vm.Vector3(0, 66, -190);
  final base = builder.vertexCount;
  builder
    ..normal = vm.Vector3(0, 0, 1)
    ..color = vm.Vector4(1, 1, 1, 1)
    ..texCoord(vm.Vector2(0, 1))
    ..addVertex(center + vm.Vector3(-halfWidth, -halfHeight, 0))
    ..texCoord(vm.Vector2(1, 1))
    ..addVertex(center + vm.Vector3(halfWidth, -halfHeight, 0))
    ..texCoord(vm.Vector2(0, 0))
    ..addVertex(center + vm.Vector3(-halfWidth, halfHeight, 0))
    ..texCoord(vm.Vector2(1, 0))
    ..addVertex(center + vm.Vector3(halfWidth, halfHeight, 0));
  builder
    ..tri(base, base + 1, base + 2)
    ..tri(base + 1, base + 3, base + 2);
  final sky = MeadowTextures.skyStrip();
  return Node(
    mesh: Mesh(
      builder.build(),
      PhysicallyBasedMaterial()
        ..roughnessFactor = 1.0
        ..baseColorTexture = sky
        ..emissiveTexture = sky
        ..emissiveFactor = vm.Vector4(0.55, 0.55, 0.6, 1)
        ..alphaMode = AlphaMode.blend,
    ),
  )..shadowCastingMode = ShadowCastingMode.off;
}

/// A sphere the baked sun shadows march against: a tree crown or a
/// boulder, approximated generously so shadows read soft and blobby
/// like the reference's painted ones.
class _SunOccluder {
  _SunOccluder(this.center, this.radius);

  final vm.Vector3 center;
  final double radius;
}

/// How much sun reaches (`x`, `y`, `z`). Each occluder sphere casts an
/// ellipse-shaped footprint on the ground plane at this height —
/// elongated along the sun's azimuth — plus contact darkening right
/// under it; the height field is marched for hill shadows. Returns
/// 0..1; the terrain grid's interpolation softens the edges.
double _sunVisibility(
  double x,
  double y,
  double z,
  List<_SunOccluder> occluders, [
  int steps = 8,
  bool testHeight = true,
]) {
  final sun = meadowSunToward;
  var vis = 1.0;
  // The sun's horizontal azimuth, for the footprint elongation.
  final azLen = math.sqrt(sun.x * sun.x + sun.z * sun.z);
  final dirX = sun.x / azLen;
  final dirZ = sun.z / azLen;
  const elong = 1.3;
  for (final o in occluders) {
    // Contact darkening directly under the crown or boulder.
    final cdx = x - o.center.x;
    final cdz = z - o.center.z;
    final cd = math.sqrt(cdx * cdx + cdz * cdz);
    if (cd < o.radius) {
      vis = math.min(vis, 0.30 + 0.50 * (cd / o.radius));
    }
    // The sphere's shadow footprint on the plane at this height.
    final drop = (o.center.y - y) / sun.y;
    if (drop <= 0) continue;
    final sx = o.center.x - sun.x * drop;
    final sz = o.center.z - sun.z * drop;
    final dx = x - sx;
    final dz = z - sz;
    final along = dx * dirX + dz * dirZ;
    final across = dz * dirX - dx * dirZ;
    final d =
        math.sqrt((along / elong) * (along / elong) + across * across) /
            o.radius;
    if (d < 1.0) {
      vis = math.min(vis, 0.05 + 0.40 * d);
    }
  }
  if (vis <= 0.15 || !testHeight) return vis;
  // Hill shadows: march the height field toward the sun.
  for (var i = 1; i <= steps; i++) {
    final t = i * 2.0;
    final px = x + sun.x * t;
    final py = y + sun.y * t + 0.05;
    final pz = z + sun.z * t;
    if (meadowLandHeight(px, pz) > py + 0.6) {
      vis = math.min(vis, 0.35);
      break;
    }
  }
  return vis;
}

/// Butterflies cut from the reference's painted life.png sheet (four
/// sprites across the top row), as alpha-blended billboards drifting
/// over the flowers.
Node _buildButterflies(MeadowScene meadow) {
  final tex = MeadowAssets.life!;
  final builder = _OrientedBuilder();
  final rng = MeadowRng(meadow.seed + 782);
  for (var i = 0; i < 7; i++) {
    final x = rng.range(-meadow.width / 2, meadow.width / 2);
    final z = rng.range(-15.0, 25.0);
    final y = meadowLandHeight(x, z) + rng.range(0.8, 1.8);
    final u0 = (i % 4) * 0.25;
    const s = 0.22;
    final base = builder.vertexCount;
    builder
      ..normal = vm.Vector3(0, 0, 1)
      ..color = vm.Vector4(1, 1, 1, 1)
      ..texCoord(vm.Vector2(u0, 0.30))
      ..addVertex(vm.Vector3(x - s, y - s, z))
      ..texCoord(vm.Vector2(u0 + 0.25, 0.30))
      ..addVertex(vm.Vector3(x + s, y - s, z))
      ..texCoord(vm.Vector2(u0, 0.0))
      ..addVertex(vm.Vector3(x - s, y + s, z))
      ..texCoord(vm.Vector2(u0 + 0.25, 0.0))
      ..addVertex(vm.Vector3(x + s, y + s, z));
    builder
      ..tri(base, base + 1, base + 2)
      ..tri(base + 1, base + 3, base + 2);
  }
  return Node(
    mesh: Mesh(
      builder.build(),
      PhysicallyBasedMaterial()
        ..baseColorTexture = tex
        ..emissiveTexture = tex
        ..emissiveFactor = vm.Vector4(0.6, 0.6, 0.6, 1)
        ..alphaMode = AlphaMode.blend
        ..doubleSided = true
        ..roughnessFactor = 1.0,
    ),
  )..shadowCastingMode = ShadowCastingMode.off;
}

/// Shades a linear albedo by baked sun visibility: cool dark shade,
/// warm full sun, mixed in linear space (sRGB-domain multipliers would
/// be raised to 2.2 by the color conversion and come out far too dark).
vm.Vector4 _shadeLinear(vm.Vector4 base, double lit) {
  final sr = base.x * 0.30;
  final sg = base.y * 0.36;
  final sb = base.z * 0.46;
  final wr = base.x * 1.05;
  final wg = base.y * 1.02;
  final wb = base.z * 0.95;
  return vm.Vector4(
    sr + (wr - sr) * lit,
    sg + (wg - sg) * lit,
    sb + (wb - sb) * lit,
    1,
  );
}
