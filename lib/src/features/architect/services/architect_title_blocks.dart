import 'dart:ui';
import 'dart:math' as math;

import '../../../core/l10n/generated/app_localizations.dart';
import '../models/architect_document.dart';

/// Built-in content profiles. The paper layout is shared with custom blocks.
abstract final class ArchitectTitleBlocks {
  static const isoId = 'iso7200';
  static const usId = 'usNcs';
  static const chinaId = 'chinaGb50001';
  static const bulgariaId = 'bulgariaInvestment';
  // Give caption and value rows room at the shared 2.5 mm text height.
  static const _rowHeightFactor = 1.4;

  static final _iso = ArchitectSheetTemplate(
    id: isoId,
    items: [
      ..._masthead(180),
      _cell(ArchitectTitleField.project, 0, 17, 138, 11, bold: true),
      _cell(ArchitectTitleField.drawing, 0, 28, 138, 11, bold: true),
      _cell(ArchitectTitleField.author, 0, 39, 69, 9),
      _cell(ArchitectTitleField.approver, 69, 39, 69, 9),
      _cell(ArchitectTitleField.documentType, 0, 48, 69, 10),
      _cell(ArchitectTitleField.documentId, 69, 48, 69, 10),
      _cell(ArchitectTitleField.documentOwner, 0, 58, 138, 10),
      _cell(ArchitectTitleField.seal, 138, 17, 42, 51),
      _cell(ArchitectTitleField.date, 0, 68, 52, 10),
      _cell(ArchitectTitleField.revision, 52, 68, 26, 10),
      _cell(ArchitectTitleField.scale, 78, 68, 48, 10),
      _cell(ArchitectTitleField.number, 126, 68, 54, 10, bold: true),
    ],
  );

  static final _us = ArchitectSheetTemplate(
    id: usId,
    items: [
      ..._masthead(144),
      _cell(ArchitectTitleField.project, 0, 17, 144, 11, bold: true),
      _cell(ArchitectTitleField.site, 0, 28, 144, 9),
      _cell(ArchitectTitleField.client, 0, 37, 102, 9),
      _cell(ArchitectTitleField.drawing, 0, 46, 102, 11, bold: true),
      _cell(ArchitectTitleField.projectNumber, 0, 57, 55, 10),
      _cell(ArchitectTitleField.phase, 55, 57, 47, 10),
      _cell(ArchitectTitleField.date, 0, 67, 55, 10),
      _cell(ArchitectTitleField.revision, 55, 67, 47, 10),
      _cell(ArchitectTitleField.seal, 102, 37, 42, 42),
      _cell(ArchitectTitleField.author, 0, 77, 55, 11),
      _cell(ArchitectTitleField.checker, 55, 77, 47, 11),
      _cell(ArchitectTitleField.scale, 0, 88, 55, 10),
      _cell(ArchitectTitleField.discipline, 55, 88, 47, 10),
      _cell(ArchitectTitleField.number, 102, 79, 42, 19, bold: true),
    ],
  );

  static final _bulgaria = ArchitectSheetTemplate(
    id: bulgariaId,
    items: [
      ..._masthead(174),
      _cell(ArchitectTitleField.project, 0, 17, 132, 11, bold: true),
      _cell(ArchitectTitleField.site, 0, 28, 132, 9),
      _cell(ArchitectTitleField.client, 0, 37, 132, 9),
      _cell(ArchitectTitleField.drawing, 0, 46, 132, 11, bold: true),
      _cell(ArchitectTitleField.seal, 132, 17, 42, 40),
      _cell(ArchitectTitleField.author, 0, 57, 64, 11),
      _cell(ArchitectTitleField.signature, 64, 57, 27, 11),
      _cell(ArchitectTitleField.discipline, 91, 57, 47, 11),
      _cell(ArchitectTitleField.phase, 138, 57, 36, 11),
      _cell(ArchitectTitleField.projectNumber, 0, 68, 61, 10),
      _cell(ArchitectTitleField.year, 61, 68, 28, 10),
      _cell(ArchitectTitleField.scale, 89, 68, 31, 10),
      _cell(ArchitectTitleField.number, 120, 68, 54, 10, bold: true),
    ],
  );

  static const _chinaSigners = [
    ArchitectTitleField.projectLead,
    ArchitectTitleField.disciplineLead,
    ArchitectTitleField.author,
    ArchitectTitleField.checker,
    ArchitectTitleField.reviewer,
    ArchitectTitleField.approver,
  ];

  static final _china = ArchitectSheetTemplate(
    id: chinaId,
    chineseCaptions: true,
    items: [
      ..._masthead(180),
      _cell(ArchitectTitleField.signerName, 0, 17, 53, 7),
      _cell(ArchitectTitleField.signature, 53, 17, 19, 7),
      for (final (index, signer) in _chinaSigners.indexed) ...[
        _cell(signer, 0, 24.0 + index * 10, 53, 10),
        _cell(
          ArchitectTitleField.signature,
          53,
          24.0 + index * 10,
          19,
          10,
          caption: false,
        ),
      ],
      _cell(ArchitectTitleField.project, 72, 17, 66, 12, bold: true),
      _cell(ArchitectTitleField.subproject, 72, 29, 66, 10),
      _cell(ArchitectTitleField.drawing, 72, 39, 66, 12, bold: true),
      _cell(ArchitectTitleField.projectNumber, 72, 51, 66, 10),
      _cell(ArchitectTitleField.seal, 138, 17, 42, 44),
      _cell(ArchitectTitleField.discipline, 72, 61, 58, 11),
      _cell(ArchitectTitleField.phase, 130, 61, 50, 11),
      _cell(ArchitectTitleField.date, 72, 72, 36, 12),
      _cell(ArchitectTitleField.scale, 108, 72, 22, 12),
      _cell(ArchitectTitleField.revision, 130, 72, 22, 12),
      _cell(ArchitectTitleField.number, 152, 72, 28, 12, bold: true),
    ],
  );

  static List<ArchitectTitleItem> _masthead(double width) => [
    _cell(ArchitectTitleField.logo, 0, 0, 25, 17),
    _cell(ArchitectTitleField.studio, 25, 0, width - 25, 10, bold: true),
    _cell(
      ArchitectTitleField.studioDetails,
      25,
      10,
      width - 25,
      7,
      caption: false,
    ),
  ];

  static ArchitectTitleItem _cell(
    ArchitectTitleField field,
    double x,
    double y,
    double width,
    double height, {
    bool caption = true,
    bool bold = false,
  }) => ArchitectTitleItem(
    id: '${field.name}-$x-$y',
    rect: Rect.fromLTWH(x, y * _rowHeightFactor, width, height * _rowHeightFactor),
    field: field,
    caption: caption,
    emphasis: bold,
  );

  static List<ArchitectSheetTemplate> available(ArchitectDocument document) => [
    _iso,
    _us,
    _china,
    _bulgaria,
    ...document.templates.where((t) => !isProfile(t.id)),
  ];

  static bool isProfile(String id) =>
      id == isoId || id == usId || id == chinaId || id == bulgariaId;

  static ArchitectSheetTemplate? resolve(
    ArchitectDocument document,
    String id,
  ) => switch (id) {
    isoId => _iso,
    usId => _us,
    chinaId => _china,
    bulgariaId => _bulgaria,
    _ => document.templates.where((t) => t.id == id).firstOrNull,
  };

  static String name(ArchitectSheetTemplate template, AppLocalizations l) =>
      switch (template.id) {
        isoId => l.architectTitleBlockIso,
        usId => l.architectTitleBlockUs,
        chinaId => l.architectTitleBlockChina,
        bulgariaId => l.architectTitleBlockBulgaria,
        'standard' => l.architectTitleBlockClassic,
        _ => template.name.isEmpty ? l.architectSheetCustom : template.name,
      };

  static String? description(String id, AppLocalizations l) => switch (id) {
    isoId => l.architectTitleBlockIsoDescription,
    usId => l.architectTitleBlockUsDescription,
    chinaId => l.architectTitleBlockChinaDescription,
    bulgariaId => l.architectTitleBlockBulgariaDescription,
    _ => null,
  };

  static String fieldLabel(AppLocalizations l, ArchitectTitleField f) =>
      switch (f) {
        ArchitectTitleField.text => l.architectSheetText,
        ArchitectTitleField.project => l.architectDossierObjectName,
        ArchitectTitleField.drawing => l.architectTitleDrawing,
        ArchitectTitleField.number => l.architectTitleSheetNumber,
        ArchitectTitleField.scale => l.architectSheetScale,
        ArchitectTitleField.author => l.architectSheetAuthor,
        ArchitectTitleField.date => l.architectSheetDate,
        ArchitectTitleField.client => l.architectDossierClient,
        ArchitectTitleField.site => l.architectDossierLocation,
        ArchitectTitleField.year => l.architectDossierYear,
        ArchitectTitleField.disciplines => l.architectDossierDisciplines,
        ArchitectTitleField.studio => l.architectDossierStudio,
        ArchitectTitleField.studioDetails => l.architectDossierStudioDetails,
        ArchitectTitleField.projectNumber => l.architectDossierProjectNumber,
        ArchitectTitleField.logo => l.architectDossierLogo,
        ArchitectTitleField.seal => l.architectTitleSeal,
        ArchitectTitleField.subproject => l.architectTitleSubproject,
        ArchitectTitleField.discipline => l.architectTitleDiscipline,
        ArchitectTitleField.phase => l.architectTitlePhase,
        ArchitectTitleField.revision => l.architectTitleRevision,
        ArchitectTitleField.documentOwner => l.architectTitleDocumentOwner,
        ArchitectTitleField.documentId => l.architectTitleDocumentId,
        ArchitectTitleField.documentType => l.architectTitleDocumentType,
        ArchitectTitleField.projectLead => l.architectTitleProjectLead,
        ArchitectTitleField.disciplineLead => l.architectTitleDisciplineLead,
        ArchitectTitleField.checker => l.architectTitleChecker,
        ArchitectTitleField.reviewer => l.architectTitleReviewer,
        ArchitectTitleField.approver => l.architectTitleApprover,
        ArchitectTitleField.signerName => l.architectTitleSignerName,
        ArchitectTitleField.signature => l.architectTitleSignature,
      };

  /// The China profile uses Chinese paper captions in either app language.
  static String paperLabel(
    AppLocalizations l,
    ArchitectTitleField f, {
    required bool chinese,
  }) => !chinese
      ? fieldLabel(l, f)
      : switch (f) {
          ArchitectTitleField.project => l.architectTitlePaperZhProject,
          ArchitectTitleField.drawing => l.architectTitlePaperZhDrawing,
          ArchitectTitleField.number => l.architectTitlePaperZhNumber,
          ArchitectTitleField.scale => l.architectTitlePaperZhScale,
          ArchitectTitleField.author => l.architectTitlePaperZhDesigner,
          ArchitectTitleField.date => l.architectTitlePaperZhDate,
          ArchitectTitleField.studio => l.architectTitlePaperZhStudio,
          ArchitectTitleField.projectNumber =>
            l.architectTitlePaperZhProjectNumber,
          ArchitectTitleField.logo => l.architectTitlePaperZhLogo,
          ArchitectTitleField.seal => l.architectTitlePaperZhSeal,
          ArchitectTitleField.subproject => l.architectTitlePaperZhSubproject,
          ArchitectTitleField.discipline => l.architectTitlePaperZhDiscipline,
          ArchitectTitleField.phase => l.architectTitlePaperZhPhase,
          ArchitectTitleField.revision => l.architectTitlePaperZhRevision,
          ArchitectTitleField.projectLead => l.architectTitlePaperZhProjectLead,
          ArchitectTitleField.disciplineLead =>
            l.architectTitlePaperZhDisciplineLead,
          ArchitectTitleField.checker => l.architectTitlePaperZhChecker,
          ArchitectTitleField.reviewer => l.architectTitlePaperZhReviewer,
          ArchitectTitleField.approver => l.architectTitlePaperZhApprover,
          ArchitectTitleField.signerName => l.architectTitlePaperZhName,
          ArchitectTitleField.signature => l.architectTitlePaperZhSignature,
          _ => fieldLabel(l, f),
        };

  static void paintLogo(Canvas canvas, ArchitectTitleLogo logo, Rect cell) {
    final area = cell.deflate(1.5);
    if (area.isEmpty) return;
    final scale = math.min(area.width / logo.width, area.height / logo.height);
    final origin =
        area.center - Offset(logo.width * scale, logo.height * scale) / 2;
    final ink = Paint()..color = const Color(0xFF000000);
    for (final r in logo.marks) {
      canvas.drawRect(
        Rect.fromLTWH(
          origin.dx + scale * r.left,
          origin.dy + scale * r.top,
          scale * r.width,
          scale * r.height,
        ),
        ink,
      );
    }
  }

  /// Draw every shared rule once, including when a long cell borders several
  /// shorter cells. The resulting lines also stay clean in CAD exports.
  static Path rules(Iterable<ArchitectTitleItem> items) {
    final horizontal = <double, List<(double, double)>>{};
    final vertical = <double, List<(double, double)>>{};
    for (final item in items) {
      final r = item.rect;
      if (!item.border || !r.isFinite) continue;
      (horizontal[r.top] ??= []).add((r.left, r.right));
      (horizontal[r.bottom] ??= []).add((r.left, r.right));
      (vertical[r.left] ??= []).add((r.top, r.bottom));
      (vertical[r.right] ??= []).add((r.top, r.bottom));
    }
    final path = Path();
    void add(Map<double, List<(double, double)>> groups, bool horizontal) {
      for (final MapEntry(key: fixed, value: spans) in groups.entries) {
        spans.sort((a, b) => a.$1.compareTo(b.$1));
        var (start, end) = spans.first;
        void draw() {
          if (end <= start) return;
          path.moveTo(horizontal ? start : fixed, horizontal ? fixed : start);
          path.lineTo(horizontal ? end : fixed, horizontal ? fixed : end);
        }

        for (final (a, b) in spans.skip(1)) {
          if (a > end) {
            draw();
            start = a;
            end = b;
          } else if (b > end) {
            end = b;
          }
        }
        draw();
      }
    }

    add(horizontal, true);
    add(vertical, false);
    return path;
  }
}
