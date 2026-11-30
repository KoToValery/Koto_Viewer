import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// 3D Vector representation with mathematical operations.
class Vector3 {
  final double x;
  final double y;
  final double z;

  const Vector3(this.x, this.y, this.z);

  static const Vector3 zero = Vector3(0, 0, 0);

  Vector3 operator +(Vector3 v) => Vector3(x + v.x, y + v.y, z + v.z);
  Vector3 operator -(Vector3 v) => Vector3(x - v.x, y - v.y, z - v.z);
  Vector3 operator *(double s) => Vector3(x * s, y * s, z * s);
  Vector3 operator /(double s) => Vector3(x / s, y / s, z / s);
  Vector3 operator -() => Vector3(-x, -y, -z);

  double dot(Vector3 v) => x * v.x + y * v.y + z * v.z;

  Vector3 cross(Vector3 v) =>
      Vector3(y * v.z - z * v.y, z * v.x - x * v.z, x * v.y - y * v.x);

  double get lengthSquared => x * x + y * y + z * z;
  double get length => math.sqrt(lengthSquared);

  Vector3 normalized() {
    final len = length;
    if (len < 1e-9) return zero;
    return Vector3(x / len, y / len, z / len);
  }

  double distanceTo(Vector3 v) => (this - v).length;

  @override
  String toString() =>
      'Vector3(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}, ${z.toStringAsFixed(2)})';
}

/// 3D Axis-Aligned Bounding Box.
class BoundingBox3D {
  final Vector3 min;
  final Vector3 max;

  const BoundingBox3D({required this.min, required this.max});

  double get sizeX => max.x - min.x;
  double get sizeY => max.y - min.y;
  double get sizeZ => max.z - min.z;

  Vector3 get center => Vector3(
    (min.x + max.x) / 2.0,
    (min.y + max.y) / 2.0,
    (min.z + max.z) / 2.0,
  );

  double get maxDimension => math.max(sizeX, math.max(sizeY, sizeZ));
  double get diagonal =>
      math.sqrt(sizeX * sizeX + sizeY * sizeY + sizeZ * sizeZ);

  bool intersects(BoundingBox3D other) {
    return min.x <= other.max.x &&
        max.x >= other.min.x &&
        min.y <= other.max.y &&
        max.y >= other.min.y &&
        min.z <= other.max.z &&
        max.z >= other.min.z;
  }

  static BoundingBox3D fromPoints(List<Vector3> points) {
    if (points.isEmpty) {
      return const BoundingBox3D(min: Vector3.zero, max: Vector3.zero);
    }
    double minX = points[0].x, maxX = points[0].x;
    double minY = points[0].y, maxY = points[0].y;
    double minZ = points[0].z, maxZ = points[0].z;

    for (int i = 1; i < points.length; i++) {
      final p = points[i];
      if (p.x < minX) minX = p.x;
      if (p.x > maxX) maxX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.y > maxY) maxY = p.y;
      if (p.z < minZ) minZ = p.z;
      if (p.z > maxZ) maxZ = p.z;
    }

    return BoundingBox3D(
      min: Vector3(minX, minY, minZ),
      max: Vector3(maxX, maxY, maxZ),
    );
  }
}

/// Encoded image and sampler data. Decoding/upload belongs to the renderer.
class MeshTexture {
  final Uint8List bytes;
  final String? mimeType;
  final int wrapS;
  final int wrapT;
  final int? magFilter;
  final int? minFilter;

  /// Keep a representative face color in the compatibility renderers.
  final bool gpuOnly;

  const MeshTexture({
    required this.bytes,
    this.mimeType,
    this.wrapS = 10497,
    this.wrapT = 10497,
    this.magFilter,
    this.minFilter,
    this.gpuOnly = false,
  });
}

/// A texture binding, including its selected UV set and optional UV transform.
class MeshTextureBinding {
  final MeshTexture texture;
  final int texCoord;
  final Offset offset;
  final Offset scale;
  final double rotation;

  const MeshTextureBinding({
    required this.texture,
    this.texCoord = 0,
    this.offset = Offset.zero,
    this.scale = const Offset(1, 1),
    this.rotation = 0,
  });
}

/// glTF metallic/roughness data, retained independently of display shading.
class MeshMaterial {
  final String? name;

  /// Linear RGBA factors (display colors on triangles are sRGB).
  final List<double> baseColorFactor;
  final double metallicFactor;
  final double roughnessFactor;
  final List<double> emissiveFactor;
  final String alphaMode;
  final double alphaCutoff;
  final bool doubleSided;
  final bool unlit;
  final MeshTextureBinding? baseColorTexture;
  final MeshTextureBinding? metallicRoughnessTexture;
  final MeshTextureBinding? normalTexture;
  final MeshTextureBinding? occlusionTexture;
  final MeshTextureBinding? emissiveTexture;
  final double normalScale;
  final double occlusionStrength;

  const MeshMaterial({
    this.name,
    this.baseColorFactor = const [1, 1, 1, 1],
    this.metallicFactor = 1,
    this.roughnessFactor = 1,
    this.emissiveFactor = const [0, 0, 0],
    this.alphaMode = 'OPAQUE',
    this.alphaCutoff = 0.5,
    this.doubleSided = false,
    this.unlit = false,
    this.baseColorTexture,
    this.metallicRoughnessTexture,
    this.normalTexture,
    this.occlusionTexture,
    this.emissiveTexture,
    this.normalScale = 1,
    this.occlusionStrength = 1,
  });
}

/// Single 3D Triangle face in a 3D mesh.
class Triangle3D {
  final Vector3 v0;
  final Vector3 v1;
  final Vector3 v2;
  final Vector3 normal;
  final Color? color;
  final bool isDoubleSided;
  final double depthBias;
  final MeshMaterial? material;

  /// Three UVs per set, in the same order as v0/v1/v2.
  final Map<int, List<Offset>> textureCoordinates;
  final List<Vector3>? vertexNormals;

  /// Display colors, with material and vertex factors already multiplied.
  final List<Color>? vertexColors;

  /// Original linear vertex RGBA factors, before material multiplication and
  /// alpha masking. Retained for physically based rendering.
  final List<List<double>>? linearVertexColors;

  Triangle3D({
    required this.v0,
    required this.v1,
    required this.v2,
    Vector3? normal,
    this.color,
    this.isDoubleSided = false,
    this.depthBias = 0.0,
    this.material,
    this.textureCoordinates = const {},
    this.vertexNormals,
    this.vertexColors,
    this.linearVertexColors,
  }) : normal = normal ?? _calculateNormal(v0, v1, v2);

  static Vector3 _calculateNormal(Vector3 a, Vector3 b, Vector3 c) {
    final edge1 = b - a;
    final edge2 = c - a;
    return edge1.cross(edge2).normalized();
  }

  Vector3 get centroid => (v0 + v1 + v2) / 3.0;

  double get area {
    final edge1 = v1 - v0;
    final edge2 = v2 - v0;
    return edge1.cross(edge2).length * 0.5;
  }

  /// Signed volume of the tetrahedron formed by origin and triangle
  double get signedVolume => v0.dot(v1.cross(v2)) / 6.0;
}

/// Represents a cohesive group or element inside a 3D Mesh (e.g. an IFC element, CAD layer, or submesh).
class ElementMeshGroup {
  final String id;
  final String category;
  final BoundingBox3D bounds;
  final List<Triangle3D> triangles;

  ElementMeshGroup({
    required this.id,
    this.category = '',
    BoundingBox3D? bounds,
    required this.triangles,
  }) : bounds =
           bounds ??
           BoundingBox3D.fromPoints(
             triangles.expand((t) => [t.v0, t.v1, t.v2]).toList(),
           );
}

/// Representation of a complete 3D Mesh.
class Mesh3D {
  final String name;
  final List<Triangle3D> triangles;
  final BoundingBox3D bounds;
  final double surfaceArea;
  final double volume;
  final List<ElementMeshGroup>? groups;

  Mesh3D({
    required this.name,
    required this.triangles,
    BoundingBox3D? bounds,
    double? surfaceArea,
    double? volume,
    this.groups,
  }) : bounds = bounds ?? _computeBounds(triangles),
       surfaceArea = surfaceArea ?? _computeSurfaceArea(triangles),
       volume = volume ?? _computeVolume(triangles);

  static BoundingBox3D _computeBounds(List<Triangle3D> tris) {
    if (tris.isEmpty) {
      return const BoundingBox3D(min: Vector3.zero, max: Vector3.zero);
    }
    double minX = tris[0].v0.x, maxX = tris[0].v0.x;
    double minY = tris[0].v0.y, maxY = tris[0].v0.y;
    double minZ = tris[0].v0.z, maxZ = tris[0].v0.z;

    for (final t in tris) {
      for (final v in [t.v0, t.v1, t.v2]) {
        if (v.x < minX) minX = v.x;
        if (v.x > maxX) maxX = v.x;
        if (v.y < minY) minY = v.y;
        if (v.y > maxY) maxY = v.y;
        if (v.z < minZ) minZ = v.z;
        if (v.z > maxZ) maxZ = v.z;
      }
    }

    return BoundingBox3D(
      min: Vector3(minX, minY, minZ),
      max: Vector3(maxX, maxY, maxZ),
    );
  }

  static double _computeSurfaceArea(List<Triangle3D> tris) {
    double total = 0;
    for (final t in tris) {
      total += t.area;
    }
    return total;
  }

  static double _computeVolume(List<Triangle3D> tris) {
    double total = 0;
    for (final t in tris) {
      total += t.signedVolume;
    }
    return total.abs();
  }

  int get triangleCount => triangles.length;
  int get vertexCount => triangles.length * 3;
}
