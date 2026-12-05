import 'dart:ui';

import 'architect_mask_regions.dart';
import 'architect_project_dossier.dart';

export 'architect_project_dossier.dart';

enum ArchitectAnnotationRole {
  ordinary,
  dimension,
  area,
  roomName,
  title,
  table,
  symbol,
  axis,
  section,
  opening,
  site,
  siteAxis,
  leaderNote,
  projectLevel,
  contourLevel;

  /// Canonical role categories exposed in layout typography settings.
  static const List<ArchitectAnnotationRole> editableRoles = [
    axis,
    siteAxis,
    section,
    title,
    roomName,
    area,
    dimension,
    projectLevel,
    contourLevel,
    opening,
    site,
    ordinary,
    leaderNote,
    table,
  ];
}

enum ArchitectDrawingKind { plan, section, elevation }

enum ArchitectPlacementOrientation { projectNorth, trueNorth, custom }

enum ArchitectTitleField {
  text,
  project,
  drawing,
  number,
  scale,
  author,
  date,
  client,
  site,
  year,
  disciplines,
  studio,
  studioDetails,
  projectNumber,
  logo,
  seal,
  subproject,
  discipline,
  phase,
  revision,
  documentOwner,
  documentId,
  documentType,
  projectLead,
  disciplineLead,
  checker,
  reviewer,
  approver,
  signerName,
  signature;

  static const sheetDetails = [
    subproject,
    discipline,
    phase,
    revision,
    documentOwner,
    documentId,
    documentType,
    projectLead,
    disciplineLead,
    checker,
    reviewer,
    approver,
  ];
}

double _number(Object? value, double fallback) =>
    value is num && value.isFinite ? value.toDouble() : fallback;
Offset _point(Object? value) {
  final p = value as List? ?? const [0, 0];
  return Offset(_number(p[0], 0), _number(p[1], 0));
}

List<double> _xy(Offset p) => [p.dx, p.dy];
List<Offset>? _crop(Object? value) {
  if (value == null) return null;
  // Preserve invalid crops as invalid, rather than exposing the full source or
  // failing project loading. Preflight reports them and the editor can repair.
  if (value is! List || value.length < 3 || value.length > 2048) {
    return const [];
  }
  final points = <Offset>[];
  for (final point in value) {
    if (point is! List ||
        point.length != 2 ||
        point[0] is! num ||
        point[1] is! num ||
        !(point[0] as num).isFinite ||
        !(point[1] as num).isFinite) {
      return const [];
    }
    points.add(
      Offset((point[0] as num).toDouble(), (point[1] as num).toDouble()),
    );
  }
  return points;
}

Rect _rect(Object? value) {
  final r = value as List? ?? const [0, 0, 100, 100];
  return Rect.fromLTWH(
    _number(r[0], 0),
    _number(r[1], 0),
    _number(r[2], 100),
    _number(r[3], 100),
  );
}

List<double> _rectJson(Rect r) => [r.left, r.top, r.width, r.height];

/// Paper millimetres and model metres are independent of display/input units.
class ArchitectDrawingScale {
  /// OS/2 sCapHeight / unitsPerEm of bundled Noto Sans. Paper text sizes
  /// describe capital-letter height, rather than the font's larger em square.
  static const fontCapRatio = .714;
  static const presets = [5, 10, 20, 50, 100, 200, 250, 500, 1000];
  final int denominator;
  const ArchitectDrawingScale(this.denominator) : assert(denominator > 0);
  double modelToPaper(double metres) => metres * 1000 / denominator;
  double paperToModel(double mm) => mm * denominator / 1000;
  String get ratio => '1:$denominator';

  /// Default paper capital-letter height (mm) per annotation role and scale.
  /// Plan texts remain compact to preserve space, while grid axes, section
  /// cut markers and layout titles stand out larger.
  static double defaultMmFor(ArchitectAnnotationRole role, int denominator) =>
      switch (role) {
        ArchitectAnnotationRole.axis || ArchitectAnnotationRole.section =>
          denominator <= 10
              ? 3.6
              : denominator <= 20
              ? 3.5
              : denominator <= 50
              ? 3.4
              : denominator <= 200
              ? 3.0
              : denominator <= 250
              ? 3.2
              : denominator <= 500
              ? 3.5
              : 3.6,
        ArchitectAnnotationRole.title =>
          denominator <= 10
              ? 3.8
              : denominator <= 20
              ? 3.6
              : denominator <= 50
              ? 3.5
              : denominator <= 200
              ? 3.2
              : denominator <= 250
              ? 3.4
              : denominator <= 500
              ? 3.6
              : 3.8,
        ArchitectAnnotationRole.roomName || ArchitectAnnotationRole.area =>
          denominator <= 5
              ? 2.0
              : denominator <= 10
              ? 1.9
              : denominator <= 20
              ? 1.8
              : denominator <= 50
              ? 1.6
              : denominator <= 200
              ? 1.5
              : denominator <= 250
              ? 1.8
              : denominator <= 500
              ? 2.2
              : 2.3,
        ArchitectAnnotationRole.opening =>
          denominator <= 10
              ? 2.2
              : denominator <= 20
              ? 2.1
              : denominator <= 50
              ? 2.0
              : denominator <= 200
              ? 1.5
              : denominator <= 250
              ? 1.6
              : 1.8,
        ArchitectAnnotationRole.dimension =>
          denominator <= 10
              ? 2.5
              : denominator <= 20
              ? 2.4
              : denominator <= 50
              ? 2.3
              : denominator <= 200
              ? 1.6
              : denominator <= 250
              ? 1.9
              : denominator <= 500
              ? 2.4
              : 2.5,
        ArchitectAnnotationRole.site => 1.35,
        ArchitectAnnotationRole.siteAxis => 1.25,
        ArchitectAnnotationRole.projectLevel => 1.35,
        ArchitectAnnotationRole.contourLevel => 1.1,
        ArchitectAnnotationRole.leaderNote => defaultMmFor(
          ArchitectAnnotationRole.ordinary,
          denominator,
        ),
        ArchitectAnnotationRole.ordinary =>
          denominator <= 10
              ? 2.2
              : denominator <= 20
              ? 2.0
              : denominator <= 50
              ? 1.9
              : denominator <= 200
              ? 1.6
              : denominator <= 250
              ? 1.8
              : denominator <= 500
              ? 2.2
              : 2.3,
        ArchitectAnnotationRole.table =>
          denominator <= 10
              ? 2.1
              : denominator <= 20
              ? 2.0
              : denominator <= 50
              ? 1.9
              : denominator <= 200
              ? 1.7
              : denominator <= 250
              ? 1.8
              : denominator <= 500
              ? 2.1
              : 2.2,
        ArchitectAnnotationRole.symbol =>
          denominator >= 1000 ? 1.8 : 2.0,
      };

  double get defaultTextMm =>
      defaultMmFor(ArchitectAnnotationRole.dimension, denominator);

  /// Paper spacing, with enough room for larger user-defined lettering.
  /// 6 mm at 1:50 = 30 cm; 4 mm at 1:100 = 40 cm in the model.
  double dimensionRowSpacing(double textMm) {
    final base = denominator <= 50 || denominator >= 500 ? 6.0 : 4.0;
    final factor = textMm / defaultTextMm;
    return paperToModel(base * (factor > 1 ? factor : 1));
  }
}

class ArchitectSavedDrawing {
  final String id, sourceId, name;
  final ArchitectDrawingKind kind;
  final int scale;
  final int sourceNumber;
  final bool roof;
  final bool sitePlan;
  final bool ceilingPlan;
  final Map<String, bool> visibility;
  const ArchitectSavedDrawing({
    required this.id,
    required this.sourceId,
    required this.kind,
    this.name = '',
    this.scale = 100,
    this.sourceNumber = 1,
    this.roof = false,
    this.sitePlan = false,
    this.ceilingPlan = false,
    this.visibility = const {},
  });
  ArchitectSavedDrawing copyWith({
    String? name,
    int? scale,
    bool? ceilingPlan,
    Map<String, bool>? visibility,
  }) => ArchitectSavedDrawing(
    id: id,
    sourceId: sourceId,
    kind: kind,
    name: name ?? this.name,
    scale: scale ?? this.scale,
    sourceNumber: sourceNumber,
    roof: roof,
    sitePlan: sitePlan,
    ceilingPlan: ceilingPlan ?? this.ceilingPlan,
    visibility: visibility ?? this.visibility,
  );
  String get sourceKey =>
      ceilingPlan && kind == ArchitectDrawingKind.plan
          ? 'ceiling:$sourceId'
          : '${kind.name}:$sourceId';
  Map<String, dynamic> toJson() => {
    'id': id,
    'sourceId': sourceId,
    'kind': kind.name,
    'name': name,
    'scale': scale,
    'sourceNumber': sourceNumber,
    'roof': roof,
    if (sitePlan) 'sitePlan': true,
    if (ceilingPlan) 'ceilingPlan': true,
    'visibility': visibility,
  };
  factory ArchitectSavedDrawing.fromJson(Map j) => ArchitectSavedDrawing(
    id: j['id'] as String,
    sourceId: j['sourceId'] as String,
    kind: ArchitectDrawingKind.values.byName(j['kind'] as String),
    name: j['name'] as String? ?? '',
    scale: (j['scale'] as num?)?.toInt() ?? 100,
    sourceNumber: (j['sourceNumber'] as num?)?.toInt() ?? 1,
    roof: j['roof'] == true,
    sitePlan: j['sitePlan'] == true,
    ceilingPlan: j['ceilingPlan'] == true,
    visibility: Map<String, bool>.from(j['visibility'] as Map? ?? {}),
  );
}

/// Frame is on paper (mm); anchor is a fixed point in the source view (metres).
class ArchitectDrawingPlacement {
  final String id, drawingId, number;
  final Rect frame;
  final Offset anchor;
  final int scale;
  final double rotation;
  final ArchitectPlacementOrientation orientation;
  final bool locked, showTitle;

  /// Optional visible boundary, in paper mm relative to [frame.topLeft].
  /// A null boundary retains the legacy rectangular viewport.
  final List<Offset>? crop;

  /// Excluded contours in source metres. They follow the drawing on the sheet.
  final List<List<Offset>> hiddenRegions;

  /// Sheet-instance visibility layered over the saved drawing defaults.
  final Map<String, bool> visibilityOverrides;
  const ArchitectDrawingPlacement({
    required this.id,
    required this.drawingId,
    required this.frame,
    required this.anchor,
    this.number = '1',
    this.scale = 100,
    this.rotation = 0,
    this.orientation = ArchitectPlacementOrientation.projectNorth,
    this.locked = false,
    this.showTitle = true,
    this.crop,
    this.hiddenRegions = const [],
    this.visibilityOverrides = const {},
  });
  ArchitectDrawingPlacement copyWith({
    String? id,
    String? drawingId,
    String? number,
    Rect? frame,
    Offset? anchor,
    int? scale,
    double? rotation,
    ArchitectPlacementOrientation? orientation,
    bool? locked,
    bool? showTitle,
    List<Offset>? crop,
    bool clearCrop = false,
    List<List<Offset>>? hiddenRegions,
    Map<String, bool>? visibilityOverrides,
  }) => ArchitectDrawingPlacement(
    id: id ?? this.id,
    drawingId: drawingId ?? this.drawingId,
    number: number ?? this.number,
    frame: frame ?? this.frame,
    anchor: anchor ?? this.anchor,
    scale: scale ?? this.scale,
    rotation: rotation ?? this.rotation,
    orientation: orientation ?? this.orientation,
    locked: locked ?? this.locked,
    showTitle: showTitle ?? this.showTitle,
    crop: clearCrop ? null : crop ?? this.crop,
    hiddenRegions: hiddenRegions ?? this.hiddenRegions,
    visibilityOverrides: visibilityOverrides ?? this.visibilityOverrides,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'drawingId': drawingId,
    'number': number,
    'frame': _rectJson(frame),
    'anchor': _xy(anchor),
    'scale': scale,
    'rotation': rotation,
    if (orientation != ArchitectPlacementOrientation.projectNorth)
      'orientation': orientation.name,
    'locked': locked,
    'showTitle': showTitle,
    if (crop != null) 'crop': crop!.map(_xy).toList(),
    if (hiddenRegions.isNotEmpty)
      'hiddenRegions': ArchitectMaskRegions.toJson(hiddenRegions),
    if (visibilityOverrides.isNotEmpty)
      'visibilityOverrides': visibilityOverrides,
  };
  factory ArchitectDrawingPlacement.fromJson(Map j) {
    final rot = _number(j['rotation'], 0);
    final rawOrientation = j['orientation'] as String?;
    final orientation = rawOrientation != null
        ? ArchitectPlacementOrientation.values
            .where((e) => e.name == rawOrientation)
            .firstOrNull ??
            ArchitectPlacementOrientation.projectNorth
        : (rot.abs() > 1e-6
            ? ArchitectPlacementOrientation.custom
            : ArchitectPlacementOrientation.projectNorth);
    return ArchitectDrawingPlacement(
      id: j['id'] as String,
      drawingId: j['drawingId'] as String,
      number: j['number'] as String? ?? '1',
      frame: _rect(j['frame']),
      anchor: _point(j['anchor']),
      scale: (j['scale'] as num?)?.toInt() ?? 100,
      rotation: rot,
      orientation: orientation,
      locked: j['locked'] == true,
      showTitle: j['showTitle'] != false,
      crop: _crop(j['crop']),
      hiddenRegions: ArchitectMaskRegions.fromJson(j['hiddenRegions']),
      visibilityOverrides: Map<String, bool>.from(
        j['visibilityOverrides'] as Map? ?? {},
      ),
    );
  }
}

class ArchitectTitleItem {
  final String id, text;
  final ArchitectTitleField field;
  final Rect rect;
  final double textMm;
  final bool border, caption, emphasis;
  const ArchitectTitleItem({
    required this.id,
    required this.rect,
    this.field = ArchitectTitleField.text,
    this.text = '',
    this.textMm = 2.2,
    this.border = true,
    this.caption = false,
    this.emphasis = false,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'rect': _rectJson(rect),
    'field': field.name,
    'text': text,
    'textMm': textMm,
    'border': border,
    if (caption) 'caption': true,
    if (emphasis) 'emphasis': true,
  };
  factory ArchitectTitleItem.fromJson(Map j) => ArchitectTitleItem(
    id: j['id'] as String,
    rect: _rect(j['rect']),
    field: ArchitectTitleField.values.byName(j['field'] as String),
    text: j['text'] as String? ?? '',
    textMm: _number(j['textMm'], 2.2),
    border: j['border'] != false,
    caption: j['caption'] == true,
    emphasis: j['emphasis'] == true,
  );
}

class ArchitectSheetTemplate {
  final String id, name;
  final List<ArchitectTitleItem> items;
  final bool chineseCaptions;
  const ArchitectSheetTemplate({
    required this.id,
    this.name = '',
    this.items = const [],
    this.chineseCaptions = false,
  });
  static const standard = ArchitectSheetTemplate(
    id: 'standard',
    items: [
      ArchitectTitleItem(
        id: 'project',
        rect: Rect.fromLTWH(0, 0, 180, 10),
        field: ArchitectTitleField.project,
        textMm: 3.3,
      ),
      ArchitectTitleItem(
        id: 'drawing',
        rect: Rect.fromLTWH(0, 10, 180, 10),
        field: ArchitectTitleField.drawing,
      ),
      ArchitectTitleItem(
        id: 'number',
        rect: Rect.fromLTWH(0, 20, 40, 10),
        field: ArchitectTitleField.number,
      ),
      ArchitectTitleItem(
        id: 'scale',
        rect: Rect.fromLTWH(40, 20, 40, 10),
        field: ArchitectTitleField.scale,
      ),
      ArchitectTitleItem(
        id: 'author',
        rect: Rect.fromLTWH(80, 20, 60, 10),
        field: ArchitectTitleField.author,
      ),
      ArchitectTitleItem(
        id: 'date',
        rect: Rect.fromLTWH(140, 20, 40, 10),
        field: ArchitectTitleField.date,
      ),
    ],
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'items': items.map((e) => e.toJson()).toList(),
    if (chineseCaptions) 'chineseCaptions': true,
  };
  factory ArchitectSheetTemplate.fromJson(Map j) => ArchitectSheetTemplate(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    chineseCaptions: j['chineseCaptions'] == true,
    items: (j['items'] as List? ?? [])
        .map((e) => ArchitectTitleItem.fromJson(e as Map))
        .toList(),
  );
}

class ArchitectSheet {
  final String id, name, number, templateId, author, date;
  final double widthMm, heightMm, marginMm;
  final List<ArchitectDrawingPlacement> placements;
  final Map<ArchitectTitleField, String> titleDetails;
  const ArchitectSheet({
    required this.id,
    this.name = '',
    this.number = 'A-01',
    this.templateId = 'standard',
    this.author = '',
    this.date = '',
    this.widthMm = 420,
    this.heightMm = 297,
    this.marginMm = 10,
    this.placements = const [],
    this.titleDetails = const {},
  });
  ArchitectSheet copyWith({
    String? name,
    String? number,
    String? templateId,
    String? author,
    String? date,
    double? widthMm,
    double? heightMm,
    double? marginMm,
    List<ArchitectDrawingPlacement>? placements,
    Map<ArchitectTitleField, String>? titleDetails,
  }) => ArchitectSheet(
    id: id,
    name: name ?? this.name,
    number: number ?? this.number,
    templateId: templateId ?? this.templateId,
    author: author ?? this.author,
    date: date ?? this.date,
    widthMm: widthMm ?? this.widthMm,
    heightMm: heightMm ?? this.heightMm,
    marginMm: marginMm ?? this.marginMm,
    placements: placements ?? this.placements,
    titleDetails: titleDetails ?? this.titleDetails,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'number': number,
    'templateId': templateId,
    'author': author,
    'date': date,
    'widthMm': widthMm,
    'heightMm': heightMm,
    'marginMm': marginMm,
    'placements': placements.map((e) => e.toJson()).toList(),
    if (titleDetails.isNotEmpty)
      'titleDetails': {
        for (final e in titleDetails.entries) e.key.name: e.value,
      },
  };
  factory ArchitectSheet.fromJson(Map j) => ArchitectSheet(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    number: j['number'] as String? ?? '',
    templateId: j['templateId'] as String? ?? 'standard',
    author: j['author'] as String? ?? '',
    date: j['date'] as String? ?? '',
    widthMm: _number(j['widthMm'], 420),
    heightMm: _number(j['heightMm'], 297),
    marginMm: _number(j['marginMm'], 10),
    placements: (j['placements'] as List? ?? [])
        .map((e) => ArchitectDrawingPlacement.fromJson(e as Map))
        .toList(),
    titleDetails: Map.unmodifiable({
      for (final field in ArchitectTitleField.sheetDetails)
        if ((j['titleDetails'] as Map?)?[field.name] case final String value)
          field: value,
    }),
  );
}

class ArchitectDocument {
  final Map<String, int> viewScales;

  /// Keys: scale/role for profiles; view/element/role/scale for overrides.
  final Map<String, double> profileMm, overrideMm;
  final List<ArchitectSavedDrawing> drawings;
  final List<ArchitectSheet> sheets;
  final List<ArchitectSheetTemplate> templates;
  final ArchitectProjectDossier dossier;
  const ArchitectDocument({
    this.viewScales = const {},
    this.profileMm = const {},
    this.overrideMm = const {},
    this.drawings = const [],
    this.sheets = const [],
    this.templates = const [ArchitectSheetTemplate.standard],
    this.dossier = const ArchitectProjectDossier(),
  });
  ArchitectDocument copyWith({
    Map<String, int>? viewScales,
    Map<String, double>? profileMm,
    Map<String, double>? overrideMm,
    List<ArchitectSavedDrawing>? drawings,
    List<ArchitectSheet>? sheets,
    List<ArchitectSheetTemplate>? templates,
    ArchitectProjectDossier? dossier,
  }) => ArchitectDocument(
    viewScales: viewScales ?? this.viewScales,
    profileMm: profileMm ?? this.profileMm,
    overrideMm: overrideMm ?? this.overrideMm,
    drawings: drawings ?? this.drawings,
    sheets: sheets ?? this.sheets,
    templates: templates ?? this.templates,
    dossier: dossier ?? this.dossier,
  );
  ArchitectDocument copyElementOverrides(Map<String, String> ids) {
    final sizes = Map<String, double>.of(overrideMm);
    for (final entry in overrideMm.entries) {
      final parts = entry.key.split('/');
      if (parts.length != 4) continue;
      final id = ids[parts[1]];
      if (id != null) {
        sizes['${parts[0]}/$id/${parts[2]}/${parts[3]}'] = entry.value;
      }
    }
    return copyWith(overrideMm: sizes);
  }

  double textMm(
    String view,
    String element,
    ArchitectAnnotationRole role,
    int scale,
  ) {
    final legacyRole = switch (role) {
      ArchitectAnnotationRole.leaderNote ||
      ArchitectAnnotationRole.projectLevel => ArchitectAnnotationRole.ordinary,
      ArchitectAnnotationRole.siteAxis => ArchitectAnnotationRole.axis,
      ArchitectAnnotationRole.contourLevel => ArchitectAnnotationRole.site,
      _ => null,
    };
    final specific =
        overrideMm['$view/$element/${role.name}/$scale'] ??
        (legacyRole == null
            ? null
            : overrideMm['$view/$element/${legacyRole.name}/$scale']) ??
        profileMm['$scale/${role.name}'];
    if (specific != null) return specific;
    // Older room stamps used the room-name size for their area as well.
    if (role == ArchitectAnnotationRole.area) {
      return textMm(view, element, ArchitectAnnotationRole.roomName, scale);
    }
    if (role == ArchitectAnnotationRole.axis ||
        role == ArchitectAnnotationRole.section) {
      final legacy =
          overrideMm['$view/$element/symbol/$scale'] ??
          profileMm['$scale/symbol'];
      if (legacy != null) return legacy;
    }
    return ArchitectDrawingScale.defaultMmFor(role, scale);
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'viewScales': viewScales,
    'profileMm': profileMm,
    'overrideMm': overrideMm,
    'drawings': drawings.map((e) => e.toJson()).toList(),
    'sheets': sheets.map((e) => e.toJson()).toList(),
    'templates': templates.map((e) => e.toJson()).toList(),
    if (!dossier.isEmpty) 'dossier': dossier.toJson(),
  };
  factory ArchitectDocument.fromProjectJson(Map json) {
    if (json['document'] is Map) {
      return ArchitectDocument.fromJson(json['document'] as Map);
    }
    final scale = (json['dimensionScale'] as num?)?.toInt() ?? 100;
    final overrides = <String, double>{};
    void migrate(String view, Map data) {
      for (final a in data['annotations'] as List? ?? []) {
        final record = a as Map;
        overrides['$view/${record['id']}/ordinary/$scale'] =
            _number(record['fontSize'], .30) *
            1000 /
            scale *
            ArchitectDrawingScale.fontCapRatio;
      }
    }

    for (final s in json['storeys'] as List? ?? []) {
      migrate('plan:${s['id']}', s as Map);
    }
    for (final s in json['sections'] as List? ?? []) {
      migrate('section:${s['id']}', s['drawing'] as Map? ?? {});
    }
    for (final s in json['elevations'] as List? ?? []) {
      migrate('elevation:${s['id']}', s['drawing'] as Map? ?? {});
    }
    return ArchitectDocument(overrideMm: overrides);
  }
  factory ArchitectDocument.fromJson(Map j) => ArchitectDocument(
    dossier: ArchitectProjectDossier.fromJson(j['dossier']),
    viewScales: (j['viewScales'] as Map? ?? {}).map(
      (k, v) => MapEntry(k as String, (v as num).toInt()),
    ),
    profileMm: (j['profileMm'] as Map? ?? {}).map(
      (k, v) => MapEntry(k as String, _number(v, 2.2)),
    ),
    overrideMm: (j['overrideMm'] as Map? ?? {}).map(
      (k, v) => MapEntry(k as String, _number(v, 2.2)),
    ),
    drawings: (j['drawings'] as List? ?? [])
        .map((e) => ArchitectSavedDrawing.fromJson(e as Map))
        .toList(),
    sheets: (j['sheets'] as List? ?? [])
        .map((e) => ArchitectSheet.fromJson(e as Map))
        .toList(),
    templates: j['templates'] == null
        ? const [ArchitectSheetTemplate.standard]
        : (j['templates'] as List)
              .map((e) => ArchitectSheetTemplate.fromJson(e as Map))
              .toList(),
  );
}
