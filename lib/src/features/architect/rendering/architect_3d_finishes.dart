import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../cad_3d/models/mesh_3d.dart';
import '../models/architect_project.dart';
import '../models/architect_surface_texture.dart';
import '../models/architect_wall.dart';

/// Maps the visible faces in the 3D preview to real dimensions in metres.
class Architect3dFinishes {
  const Architect3dFinishes([this.materials = const {}]);

  final Map<ArchitectSurfaceTexture, MeshMaterial> materials;
  static final _cache = <ArchitectSurfaceTexture, Future<MeshMaterial?>>{};

  static Set<ArchitectSurfaceTexture> usedBy(ArchitectProject project) => {
    for (final storey in project.storeys) ...[
      for (final wall in storey.walls) ...[
        wall.exteriorTexture,
        wall.interiorTexture,
      ],
      for (final slab in storey.slabs) slab.surfaceTexture,
      for (final roof in storey.roofs) roof.surfaceTexture,
    ],
  }..remove(ArchitectSurfaceTexture.standard);

  static Future<Architect3dFinishes> load(
    Set<ArchitectSurfaceTexture> presets,
  ) async {
    final entries = await Future.wait([
      for (final preset in presets)
        _cache
            .putIfAbsent(preset, () => _load(preset))
            .then((material) => MapEntry(preset, material)),
    ]);
    return Architect3dFinishes({
      for (final entry in entries)
        if (entry.value != null) entry.key: entry.value!,
    });
  }

  static Future<MeshMaterial?> _load(ArchitectSurfaceTexture preset) async {
    try {
      final data = await rootBundle.load(preset.asset);
      return MeshMaterial(
        name: preset.name,
        metallicFactor: 0,
        roughnessFactor: preset == ArchitectSurfaceTexture.standingSeam
            ? .46
            : .82,
        baseColorTexture: MeshTextureBinding(
          texture: MeshTexture(
            bytes: Uint8List.sublistView(data),
            mimeType: 'image/jpeg',
            minFilter: 9987,
            gpuOnly: true,
          ),
        ),
      );
    } on FlutterError catch (error) {
      debugPrint('Architect texture ${preset.name}: $error');
      return null;
    }
  }

  Triangle3D _finish(
    Triangle3D face,
    ArchitectSurfaceTexture preset,
    Offset Function(Vector3) metres,
  ) {
    if (preset == ArchitectSurfaceTexture.standard) return face;
    final material = materials[preset];
    Offset uv(Vector3 vertex) {
      final point = metres(vertex);
      return Offset(
        point.dx / preset.repeatWidth,
        point.dy / preset.repeatHeight,
      );
    }

    return Triangle3D(
      v0: face.v0,
      v1: face.v1,
      v2: face.v2,
      normal: face.normal,
      color: preset.color,
      isDoubleSided: face.isDoubleSided,
      depthBias: face.depthBias,
      vertexNormals: face.vertexNormals,
      material: material,
      textureCoordinates: {
        if (material != null) 0: [uv(face.v0), uv(face.v1), uv(face.v2)],
      },
    );
  }

  Triangle3D wallFace(Triangle3D face, ArchitectWall wall, double elevation) {
    final arc = wall.arc;
    final base = elevation + wall.baseOffset;
    final tilt = math.tan((wall.tiltAngle ?? 0) * math.pi / 180);
    final thickness = wall.thickness / 2;
    double distance(Offset a, Offset b) => a.dx * b.dx + a.dy * b.dy;
    double faceOffset(Vector3 v) {
      final p = Offset(v.x, v.y);
      if (arc != null) {
        return (arc.radius - (p - arc.center).distance) * arc.bulge.sign -
            wall.centerLineOffset;
      }
      return distance(p - wall.centerStart, wall.normalVector) -
          (v.z - base) * tilt;
    }

    // All vertices must lie on the same long face. Jambs, wall ends and
    // exposed construction layers retain their own appearance.
    final tolerance = math.min(.004, thickness / 4);
    final firstOffset = faceOffset(face.v0);
    final side = firstOffset.sign;
    final envelope = thickness * side;
    if (side == 0 ||
        (firstOffset - envelope).abs() >= tolerance ||
        (faceOffset(face.v1) - envelope).abs() >= tolerance ||
        (faceOffset(face.v2) - envelope).abs() >= tolerance ||
        face.area < 1e-10) {
      return face;
    }
    final center = Offset(face.centroid.x, face.centroid.y);
    final normal = wall.normalAt(arc?.parameter(center) ?? 0);
    if (distance(normal, Offset(face.normal.x, face.normal.y)).abs() < .10) {
      return face;
    }
    final exterior = side == wall.exteriorSign;
    if (exterior && wall.plinth.enabled) {
      final z = face.centroid.z - base;
      if (z >= wall.plinth.baseElevation &&
          z <= wall.plinth.baseElevation + wall.plinth.height) {
        return face;
      }
    }
    return _finish(
      face,
      exterior ? wall.exteriorTexture : wall.interiorTexture,
      (v) {
        final p = Offset(v.x, v.y);
        final u = arc == null
            ? distance(p - wall.startPoint, wall.unitVector)
            : arc.parameter(p) *
                  (arc.radius -
                      arc.bulge.sign *
                          (wall.centerLineOffset + side * thickness)) *
                  arc.sweep.abs();
        return Offset(u, -(v.z - base) * math.sqrt(1 + tilt * tilt));
      },
    );
  }

  Triangle3D slabTop(Triangle3D face, ArchitectSurfaceTexture preset) =>
      _finish(face, preset, (v) => Offset(v.x, v.y));

  Triangle3D roofTop(Triangle3D face, ArchitectRoofPlane roof) {
    if (face.normal.z <= .01) return face;
    final origin = roof.eavesEdge.$1;
    final upslope = roof.slopeDirection;
    final cosLower = math.cos(roof.slopeRadians);
    return _finish(face, roof.surfaceTexture, (v) {
      final p = Offset(v.x, v.y) - origin;
      final u = p.dx * upslope.dy - p.dy * upslope.dx;
      final run = roof.signedDistanceFromEaves(Offset(v.x, v.y));
      final knuckle = roof.effectiveBreakDistance;
      final alongSlope = roof.isMansard && run > knuckle
          ? knuckle / cosLower +
                (run - knuckle) /
                    math.cos(roof.upperSlopeDegrees * math.pi / 180)
          : run / cosLower;
      return Offset(u, -alongSlope);
    });
  }
}
