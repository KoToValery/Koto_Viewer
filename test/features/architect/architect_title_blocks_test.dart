import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/rendering/architect_vector_scene.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/services/architect_dxf_export.dart';
import 'package:kotoview/src/features/architect/services/architect_pdf_export.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_composer.dart';
import 'package:kotoview/src/features/architect/services/architect_sheet_layout.dart';
import 'package:kotoview/src/features/architect/services/architect_title_blocks.dart';
import 'package:kotoview/src/features/architect/services/architect_title_logo_import.dart';
import 'package:kotoview/src/features/architect/widgets/architect_sheets_screen.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

const _dossier = ArchitectProjectDossier(
  objectName: 'Къща край реката',
  client: 'Възложител ООД',
  location: 'ул. Искър 12, София',
  year: '2026',
  disciplines: 'Архитектура, Конструкции',
  clientEmail: 'client@example.com',
  clientPhone: '+359 123 456 789',
  projectNumber: 'PR-26-044',
  studio: 'Архитектурно студио',
  studioDetails: 'office@example.com',
);

ArchitectProject _project([
  ArchitectDocument document = const ArchitectDocument(),
]) => ArchitectProject(
  id: 'project',
  name: 'Working name',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: 'ground',
  storeys: const [ArchitectStorey(id: 'ground', name: 'Ground')],
  document: document,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('ArchitectNoto')
          ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf')))
        .load();
    await (FontLoader(
      'ArchitectNotoSC',
    )..addFont(rootBundle.load('assets/fonts/NotoSansSC-Regular.ttf'))).load();
  });

  test('legacy sheets and persisted custom templates still resolve', () async {
    final old = ArchitectDocument.fromJson({
      'sheets': [
        {'id': 'old', 'number': 'A01'},
      ],
    });
    expect(old.dossier.isEmpty, isTrue);
    expect(old.sheets.single.templateId, 'standard');
    expect(
      ArchitectSheetLayout.template(_project(old), old.sheets.single),
      same(ArchitectSheetTemplate.standard),
    );

    const custom = ArchitectSheetTemplate(id: 'custom', chineseCaptions: true);
    const future = ArchitectDocument(
      templates: [custom],
      dossier: _dossier,
      sheets: [
        ArchitectSheet(
          id: 'one',
          templateId: 'custom',
          titleDetails: {ArchitectTitleField.projectLead: 'Л. Иванова'},
        ),
      ],
    );
    final restored = ArchitectProject.fromJson(
      jsonDecode(jsonEncode(_project(future).toJson())) as Map<String, dynamic>,
    );
    expect(restored.document.dossier.toJson(), _dossier.toJson());
    final sheet = restored.document.sheets.single;
    expect(
      ArchitectSheetLayout.template(restored, sheet)!.chineseCaptions,
      isTrue,
    );
    expect(sheet.titleDetails[ArchitectTitleField.projectLead], 'Л. Иванова');
    expect(
      ArchitectTitleBlocks.available(restored.document).map((t) => t.id),
      containsAll([
        'custom',
        ArchitectTitleBlocks.isoId,
        ArchitectTitleBlocks.chinaId,
      ]),
    );
  });

  test(
    'profiles fit A4 and publish different content in both app locales',
    () async {
      for (final language in ['en', 'bg']) {
        final l = await AppLocalizations.delegate.load(Locale(language));
        final p = _project(const ArchitectDocument(dossier: _dossier));
        for (final template in ArchitectTitleBlocks.available(
          p.document,
        ).where((t) => ArchitectTitleBlocks.isProfile(t.id))) {
          const base = ArchitectSheet(
            id: 'portrait',
            widthMm: 210,
            heightMm: 297,
          );
          final s = base.copyWith(
            templateId: template.id,
            name: 'Архитектурно разпределение',
            author: 'А. Иванова',
            number: 'A-101',
            date: '2026-04-04',
            titleDetails: {
              ArchitectTitleField.documentType: 'Работен чертеж',
              ArchitectTitleField.documentId: 'DOC-004',
              ArchitectTitleField.subproject: 'Жилищна сграда',
              ArchitectTitleField.approver: 'И. Петров',
            },
          );
          expect(
            ArchitectSheetComposer.issues(p, s, l),
            isEmpty,
            reason: '${template.id}/$language',
          );
          final text = ArchitectSheetComposer.compose(
            p,
            s,
            l,
          ).operations.whereType<ArchitectVectorText>().toList();
          expect(text.every((e) => e.role == 'sheet-title-block'), isTrue);
          for (final line in text) {
            expect(
              line.size * ArchitectDrawingScale.fontCapRatio,
              closeTo(2.5, 1e-8),
            );
          }
          expect(text.map((e) => e.text), contains(_dossier.objectName));
          final content = text.map((e) => e.text).join(' ');
          expect(content, isNot(contains(_dossier.clientEmail)));
          expect(content, isNot(contains(_dossier.clientPhone)));
          if (template.id == ArchitectTitleBlocks.chinaId) {
            expect(content, contains('签名'));
            expect(content, contains('Жилищна сграда'));
            final signatures = template.items.where(
              (e) => e.field == ArchitectTitleField.signature,
            );
            expect(signatures.where((e) => !e.caption), hasLength(6));
          }
          if (template.id == ArchitectTitleBlocks.isoId) {
            expect(content, contains('DOC-004'));
          }
          if (template.id == ArchitectTitleBlocks.bulgariaId) {
            expect(content, contains(_dossier.year));
          }
        }
      }
    },
  );

  test('ink logo and Chinese captions survive exported paper', () async {
    final pixels = image.Image(width: 8, height: 8, numChannels: 4);
    for (var y = 2; y < 5; y++) {
      for (var x = 1; x < 5; x++) {
        pixels.setPixelRgba(x, y, 0, 0, 0, 255);
      }
    }
    final logo = importArchitectTitleLogo(image.encodePng(pixels))!;
    final loaded = ArchitectTitleLogo.fromJson(logo.toJson())!;
    expect(loaded.marks, [const Rect.fromLTWH(0, 0, 4, 3)]);
    final p = _project(
      ArchitectDocument(
        dossier: ArchitectProjectDossier(
          objectName: '河边住宅',
          studio: '建筑事务所',
          logo: loaded,
        ),
      ),
    );
    const s = ArchitectSheet(
      id: 'chinese',
      templateId: ArchitectTitleBlocks.chinaId,
      name: '首层平面图',
    );
    final l = await AppLocalizations.delegate.load(const Locale('bg'));
    final scene = ArchitectSheetComposer.compose(p, s, l);
    expect(
      scene.operations.whereType<ArchitectVectorPath>().any(
        (op) =>
            op.fill &&
            op.role == 'sheet-title-block' &&
            op.color == Colors.black,
      ),
      isTrue,
    );

    final bytes = await ArchitectPdfExport.export(p, [s, s], l);
    final pdf = PdfDocument(inputBytes: bytes);
    try {
      expect(pdf.pages.count, 2);
      final text = PdfTextExtractor(pdf).extractText();
      expect(text, contains('工程名称'));
      expect(text, contains('首层平面图'));
      expect(text, contains('河边住宅'));
    } finally {
      pdf.dispose();
    }
    final files = await ArchitectDxfExport.exportSheets(p, [s], l);
    final dxf = utf8.decode(files.values.single);
    expect(dxf, contains('首层平面图'));
    expect(dxf, contains('simsun.ttc'));
  });

  testWidgets('dossier and profile selection use sheet undo history', (
    tester,
  ) async {
    const sheet = ArchitectSheet(id: 'active');
    final controller = ArchitectCommandController(
      _project(const ArchitectDocument(sheets: [sheet])),
    );
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(430, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: ArchitectSheetsScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    final more = find.byKey(const ValueKey('architect-sheet-more'));
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('architect-project-dossier')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Project name'),
      'River house',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(controller.project.document.dossier.objectName, 'River house');
    await tester.tap(more);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title block'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('China · GB/T 50001'));
    await tester.pumpAndSettle();
    expect(
      controller.project.document.sheets.single.templateId,
      ArchitectTitleBlocks.chinaId,
    );
    controller.undo();
    expect(controller.project.document.sheets.single.templateId, 'standard');
    controller.undo();
    expect(controller.project.document.dossier.isEmpty, isTrue);
    controller.redo();
    expect(controller.project.document.dossier.objectName, 'River house');
  });
}
