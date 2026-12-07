import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/models/architect_project.dart';
import 'package:kotoview/src/features/architect/models/architect_wall.dart';
import 'package:kotoview/src/features/architect/services/architect_command_controller.dart';
import 'package:kotoview/src/features/architect/widgets/architect_exchange_export_dialog.dart';
import 'package:kotoview/src/features/architect/widgets/architect_sheets_screen.dart';
import 'package:kotoview/src/features/architect/widgets/architect_export_feedback.dart';

const _view = ArchitectSavedDrawing(
  id: 'plan:s',
  sourceId: 's',
  kind: ArchitectDrawingKind.plan,
);

ArchitectProject _project() => ArchitectProject(
  id: 'exchange-ui',
  name: 'Проверка',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  activeStoreyId: 's',
  storeys: const [
    ArchitectStorey(
      id: 's',
      name: 'Етаж 1',
      walls: [
        ArchitectWall(id: 'w', startPoint: Offset.zero, endPoint: Offset(4, 0)),
      ],
    ),
  ],
  document: const ArchitectDocument(
    drawings: [_view],
    sheets: [
      ArchitectSheet(id: 'sheet-a'),
      ArchitectSheet(id: 'sheet-b'),
    ],
  ),
);

class _SavePicker extends FilePicker {
  _SavePicker(this.path, {this.failure, this.cancel = false});
  final String path;
  final FileSystemException? failure;
  final bool cancel;
  String? name;

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async {
    name = fileName;
    if (failure case final error?) throw error;
    return cancel ? null : path;
  }
}

Future<AppLocalizations> _open(
  WidgetTester tester,
  ArchitectExchangeFormat format, {
  ArchitectProject? project,
  String language = 'en',
  bool dark = false,
  double textScale = 1,
  ArchitectExportArchive? archive,
  VoidCallback? onDismiss,
}) async {
  await tester.binding.setSurfaceSize(const Size(360, 740));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showArchitectExchangeExport(
              context,
              project: project ?? _project(),
              format: format,
              drawings: const [_view],
              initialSheetId: 'sheet-b',
              archive: archive,
            ).whenComplete(() => onDismiss?.call()),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return AppLocalizations.of(
    tester.element(find.byType(ArchitectExchangeExportDialog)),
  )!;
}

void main() {
  setUp(() => FilePicker.platform = _SavePicker('', cancel: true));

  for (final (optIn, cancel) in [(false, false), (true, false), (true, true)]) {
    testWidgets('DXF dossier copy (opt in $optIn, cancelled $cancel)', (
      tester,
    ) async {
      final directory = Directory.systemTemp.createTempSync('export_dossier_');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/Issued.dxf');
      final picker = _SavePicker(file.path, cancel: cancel);
      FilePicker.platform = picker;
      final archived = <(String, Uint8List)>[];
      var dismissed = false;
      await _open(
        tester,
        ArchitectExchangeFormat.dxfSheets,
        archive: (name, bytes) async => archived.add((name, bytes)),
        onDismiss: () => dismissed = true,
      );
      final checkbox = find.byKey(
        const ValueKey('architect-exchange-save-to-dossier'),
      );
      await tester.ensureVisible(checkbox);
      expect(tester.widget<CheckboxListTile>(checkbox).value, isFalse);
      if (optIn) await tester.tap(checkbox);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('architect-export-run')));
        for (
          var i = 0;
          i < 500 && (picker.name == null || (!cancel && !dismissed));
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(picker.name, isNotNull);
      expect(dismissed, !cancel);
      if (optIn && !cancel) {
        expect(archived.single.$1, 'Issued.dxf');
        expect(archived.single.$2, file.readAsBytesSync());
      } else {
        expect(archived, isEmpty);
      }
    });
  }

  testWidgets('PDF save failure keeps the locked file message visible', (
    tester,
  ) async {
    final controller = ArchitectCommandController(_project());
    addTearDown(controller.dispose);
    const path = 'C:/Export/Plan.pdf';
    var archived = false;
    final picker = _SavePicker(
      path,
      failure: const FileSystemException(
        'Sharing violation',
        path,
        OSError('Sharing violation', 32),
      ),
    );
    FilePicker.platform = picker;
    final l = lookupAppLocalizations(const Locale('bg'));
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bg'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ArchitectSheetsScreen(
          controller: controller,
          archive: (_, _) async => archived = true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('architect-sheet-export')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('architect-sheet-export-pdf')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('architect-pdf-save-to-dossier')),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(
        find.widgetWithText(FilledButton, l.architectSheetExport),
      );
      await tester.pump();
      for (var i = 0; i < 500 && picker.name == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 30));
      }
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    final failure = find.byKey(const ValueKey('architect-export-failure'));
    expect(failure, findsOneWidget);
    expect(find.text(l.architectExportFileNotSaved), findsOneWidget);
    expect(
      find.text(
        Platform.isWindows
            ? l.architectExportFileInUse
            : l.architectExportSaveHelp,
      ),
      findsOneWidget,
    );
    expect(find.text(path), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await tester.pump();
    expect(failure, findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, l.close));
    await tester.pumpAndSettle();
    expect(failure, findsNothing);
    expect(archived, isFalse);
  });

  testWidgets(
    'DXF shows the destination after a failed write and allows retry',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'architect_bad_export_',
      );
      addTearDown(directory.deleteSync);
      final picker = _SavePicker(directory.path);
      FilePicker.platform = picker;
      final l = await _open(tester, ArchitectExchangeFormat.dxfViews);
      final run = find.byKey(const ValueKey('architect-export-run'));
      await tester.runAsync(() async {
        await tester.tap(run);
        await tester.pump();
        for (var i = 0; i < 500 && picker.name == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final failure = find.byKey(const ValueKey('architect-export-failure'));
      expect(failure, findsOneWidget);
      expect(find.text(l.architectExportSaveHelp), findsOneWidget);
      expect(find.text(directory.path), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, l.close));
      await tester.pumpAndSettle();
      expect(run, findsOneWidget);

      final cancelledPicker = _SavePicker(directory.path, cancel: true);
      FilePicker.platform = cancelledPicker;
      await tester.runAsync(() async {
        await tester.tap(run);
        await tester.pump();
        for (var i = 0; i < 500 && cancelledPicker.name == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      await tester.pumpAndSettle();
      expect(cancelledPicker.name, endsWith('.dxf'));
      expect(failure, findsNothing);
      expect(run, findsOneWidget);
    },
  );

  testWidgets('Layouts exposes IFC and source DXF before the first sheet', (
    tester,
  ) async {
    final controller = ArchitectCommandController(
      _project().copyWith(document: const ArchitectDocument()),
    );
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bg'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ArchitectSheetsScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('architect-sheet-export')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<PopupMenuItem<String>>(
            find.byKey(const ValueKey('architect-sheet-export-dwg-views')),
          )
          .enabled,
      isTrue,
    );
    expect(
      tester
          .widget<PopupMenuItem<String>>(
            find.byKey(const ValueKey('architect-sheet-export-dwg-sheets')),
          )
          .enabled,
      isFalse,
    );
    expect(
      tester
          .widget<PopupMenuItem<String>>(
            find.byKey(const ValueKey('architect-sheet-export-dxf-views')),
          )
          .enabled,
      isTrue,
    );
    expect(
      tester
          .widget<PopupMenuItem<String>>(
            find.byKey(const ValueKey('architect-sheet-export-dxf-sheets')),
          )
          .enabled,
      isFalse,
    );
    await tester.tap(find.byKey(const ValueKey('architect-sheet-export-ifc')));
    await tester.pumpAndSettle();
    expect(find.byType(ArchitectExchangeExportDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final language in ['en', 'bg']) {
    for (final dark in [false, true]) {
      testWidgets('$language ${dark ? 'dark' : 'light'} phone IFC controls', (
        tester,
      ) async {
        final l = await _open(
          tester,
          ArchitectExchangeFormat.ifc,
          language: language,
          dark: dark,
          textScale: 1.5,
        );
        expect(find.text(l.architectExportIfc), findsOneWidget);
        expect(find.text(l.architectExportIfcHint), findsOneWidget);
        expect(find.text('IFC2x3'), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey('architect-export-ifc-schema')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('IFC4').last);
        await tester.pumpAndSettle();
        expect(find.text('IFC4'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const ValueKey('architect-export-cancel')));
        await tester.pumpAndSettle();
        expect(find.byType(ArchitectExchangeExportDialog), findsNothing);
      });
    }
  }

  testWidgets(
    'DXF selection starts at current sheet and disables empty export',
    (tester) async {
      await _open(tester, ArchitectExchangeFormat.dxfSheets);
      final a = find.byKey(const ValueKey('architect-export-sheet-sheet-a'));
      final b = find.byKey(const ValueKey('architect-export-sheet-sheet-b'));
      expect(tester.widget<CheckboxListTile>(a).value, isFalse);
      expect(tester.widget<CheckboxListTile>(b).value, isTrue);
      await tester.tap(b);
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('architect-export-run')),
            )
            .onPressed,
        isNull,
      );
    },
  );

  for (final language in ['bg', 'en']) {
    testWidgets(
      '$language DWG uses the existing view and sheet selection flow',
      (tester) async {
        final l = await _open(
          tester,
          ArchitectExchangeFormat.dwgViews,
          language: language,
          textScale: 1.5,
        );
        expect(find.text(l.architectExportDwgViews), findsOneWidget);
        expect(
          tester
              .widget<CheckboxListTile>(
                find.byKey(const ValueKey('architect-export-view-plan:s')),
              )
              .value,
          isTrue,
        );
        await tester.tap(find.byKey(const ValueKey('architect-export-cancel')));
        await tester.pumpAndSettle();
        await _open(
          tester,
          ArchitectExchangeFormat.dwgSheets,
          language: language,
        );
        expect(find.text(l.architectExportDwgSheets), findsOneWidget);
        final current = find.byKey(
          const ValueKey('architect-export-sheet-sheet-b'),
        );
        expect(tester.widget<CheckboxListTile>(current).value, isTrue);
        await tester.tap(current);
        await tester.pump();
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const ValueKey('architect-export-run')),
              )
              .onPressed,
          isNull,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'IFC save closes the job and opens its report on surviving route',
    (tester) async {
      final temp = Directory.systemTemp.createTempSync(
        'architect_exchange_ui_',
      );
      addTearDown(() => temp.deleteSync(recursive: true));
      final picker = _SavePicker('${temp.path}/model.ifc');
      FilePicker.platform = picker;
      final l = await _open(tester, ArchitectExchangeFormat.ifc);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('architect-export-run')));
        await tester.pump();
        for (var i = 0; i < 500 && picker.name == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        // Let the desktop file write and navigation complete.
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(picker.name, endsWith('.ifc'));
      expect(
        File(picker.path).readAsStringSync(),
        contains("FILE_SCHEMA(('IFC2X3'))"),
      );
      expect(find.byType(ArchitectExchangeExportDialog), findsNothing);
      expect(find.text(l.architectExportReport), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('selected sheets save as ZIP with separate DXF files', (
    tester,
  ) async {
    final temp = Directory.systemTemp.createTempSync('architect_exchange_zip_');
    addTearDown(() => temp.deleteSync(recursive: true));
    final picker = _SavePicker('${temp.path}/sheets.zip');
    FilePicker.platform = picker;
    await _open(tester, ArchitectExchangeFormat.dxfSheets);
    await tester.tap(
      find.byKey(const ValueKey('architect-export-sheet-sheet-a')),
    );
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const ValueKey('architect-export-run')));
      await tester.pump();
      for (var i = 0; i < 500 && picker.name == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(picker.name, endsWith('.zip'));
    final archive = ZipDecoder().decodeBytes(
      File(picker.path).readAsBytesSync(),
    );
    expect(archive.files, hasLength(2));
    expect(archive.files.map((f) => f.name).toSet(), hasLength(2));
    for (final file in archive.files) {
      expect(file.name, endsWith('.dxf'));
      expect(file.name, isNot(contains('/')));
      expect(utf8.decode(file.content as List<int>), contains('AC1027'));
    }
    expect(find.byType(ArchitectExchangeExportDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'selected DWG sheets save as a ZIP of genuine binaries',
    (tester) async {
      final temp = Directory.systemTemp.createTempSync('architect_dwg_zip_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final picker = _SavePicker('${temp.path}/sheets.zip');
      FilePicker.platform = picker;
      await _open(tester, ArchitectExchangeFormat.dwgSheets);
      await tester.tap(
        find.byKey(const ValueKey('architect-export-sheet-sheet-a')),
      );
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('architect-export-run')));
        await tester.pump();
        for (var i = 0; i < 500 && picker.name == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      final archive = ZipDecoder().decodeBytes(
        File(picker.path).readAsBytesSync(),
      );
      expect(archive.files.length, 2);
      for (final file in archive.files) {
        expect(file.name, endsWith('.dwg'));
        expect(
          String.fromCharCodes((file.content as List<int>).take(6)),
          'AC1032',
        );
      }
      expect(find.byType(ArchitectExchangeExportDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
    skip:
        !Platform.isWindows ||
        !const bool.fromEnvironment('RUN_DWG_EXPORT_INTEGRATION'),
  );

  testWidgets(
    'geodetic toggle shows when survey/CAD frame is present and exports geodetic DXF',
    (tester) async {
      // Without CAD/geodetic frame, toggle is omitted.
      await _open(tester, ArchitectExchangeFormat.dxfViews, language: 'bg');
      expect(
        find.byKey(const ValueKey('architect-export-geodetic')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('architect-export-cancel')));
      await tester.pumpAndSettle();

      // With geodetic CAD underlay, toggle appears and shifts exported coordinates.
      final temp = Directory.systemTemp.createTempSync('architect_geo_export_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final picker = _SavePicker('${temp.path}/geo.dxf');
      FilePicker.platform = picker;

      final geoProject = _project().withCadUnderlayAdded(
        const ArchitectCadUnderlayConfig(
          id: 'survey',
          storeyId: 's',
          fileName: 'survey.dxf',
          internalCopyPath: '',
          unitsPerMeter: 1.0,
          lockedCadOriginX: 8500000.0,
          lockedCadOriginY: 4720000.0,
          cadOrientation: true,
          lockOrigin: true,
          isGeodetic: true,
        ),
      );
      final l = await _open(
        tester,
        ArchitectExchangeFormat.dxfViews,
        project: geoProject,
        language: 'bg',
      );
      final toggle = find.byKey(const ValueKey('architect-export-geodetic'));
      expect(toggle, findsOneWidget);
      expect(find.text(l.architectExportGeodetic), findsOneWidget);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pump();

      await tester.runAsync(() async {
        await tester.tap(find.byKey(const ValueKey('architect-export-run')));
        await tester.pump();
        for (var i = 0; i < 500 && picker.name == null; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();

      final dxf = File(picker.path).readAsStringSync();
      expect(dxf, contains('8500000.0'));
      expect(dxf, contains('4720000.0'));
      expect(tester.takeException(), isNull);
    },
  );
}
