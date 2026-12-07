import 'dart:ui';

/// A monochrome logo in its own pixel coordinates. Using filled rectangles
/// lets the paper scene publish the same mark to vector PDF and CAD.
class ArchitectTitleLogo {
  final int width, height;
  final List<Rect> marks;

  ArchitectTitleLogo(this.width, this.height, Iterable<Rect> marks)
    : marks = List.unmodifiable(marks);

  Map<String, Object> toJson() => {
    'width': width,
    'height': height,
    'marks': [
      for (final r in marks)
        [r.left.toInt(), r.top.toInt(), r.width.toInt(), r.height.toInt()],
    ],
  };

  static ArchitectTitleLogo? fromJson(Object? source) {
    if (source is! Map ||
        source['width'] is! int ||
        source['height'] is! int ||
        source['marks'] is! List) {
      return null;
    }
    final width = source['width'] as int, height = source['height'] as int;
    if (width <= 0 || height <= 0) return null;
    final marks = <Rect>[];
    for (final row in source['marks'] as List) {
      if (row case [final int x, final int y, final int w, final int h]
          when x >= 0 &&
              y >= 0 &&
              w > 0 &&
              h > 0 &&
              x + w <= width &&
              y + h <= height) {
        marks.add(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), w.toDouble(), h.toDouble()),
        );
      }
    }
    return marks.isEmpty ? null : ArchitectTitleLogo(width, height, marks);
  }
}

class ArchitectProjectDossier {
  final String objectName, client, location, year, disciplines;
  final String settlement, cadastralId;
  final String clientEmail, clientPhone, projectNumber, studio, studioDetails;
  final ArchitectTitleLogo? logo;

  const ArchitectProjectDossier({
    this.objectName = '',
    this.client = '',
    this.location = '',
    this.settlement = '',
    this.cadastralId = '',
    this.year = '',
    this.disciplines = '',
    this.clientEmail = '',
    this.clientPhone = '',
    this.projectNumber = '',
    this.studio = '',
    this.studioDetails = '',
    this.logo,
  });

  bool get isEmpty =>
      logo == null &&
      [
        objectName,
        client,
        location,
        settlement,
        cadastralId,
        year,
        disciplines,
        clientEmail,
        clientPhone,
        projectNumber,
        studio,
        studioDetails,
      ].every((value) => value.isEmpty);

  Map<String, Object> toJson() => {
    'objectName': objectName,
    'client': client,
    'location': location,
    'settlement': settlement,
    if (cadastralId.isNotEmpty) 'cadastralId': cadastralId,
    'year': year,
    'disciplines': disciplines,
    'clientEmail': clientEmail,
    'clientPhone': clientPhone,
    'projectNumber': projectNumber,
    'studio': studio,
    'studioDetails': studioDetails,
    if (logo case final logo?) 'logo': logo.toJson(),
  };

  factory ArchitectProjectDossier.fromJson(Object? source) {
    String read(String key) => switch (source) {
      Map() when source[key] is String => source[key] as String,
      _ => '',
    };
    return ArchitectProjectDossier(
      objectName: read('objectName'),
      client: read('client'),
      location: read('location'),
      settlement: read('settlement'),
      cadastralId: read('cadastralId'),
      year: read('year'),
      disciplines: read('disciplines'),
      clientEmail: read('clientEmail'),
      clientPhone: read('clientPhone'),
      projectNumber: read('projectNumber'),
      studio: read('studio'),
      studioDetails: read('studioDetails'),
      logo: ArchitectTitleLogo.fromJson(source is Map ? source['logo'] : null),
    );
  }
}
