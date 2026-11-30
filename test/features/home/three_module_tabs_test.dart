import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kotoview/src/core/l10n/generated/app_localizations.dart';
import 'package:kotoview/src/features/architect/screens/architect_studio_tab.dart';
import 'package:kotoview/src/features/architect/widgets/architect_project_wizard_dialog.dart';
import 'package:kotoview/src/features/bim_projects/models/bim_work_project.dart';
import 'package:kotoview/src/features/bim_projects/screens/structural_studio_tab.dart';
import 'package:kotoview/src/features/bim_projects/services/bim_project_library_service.dart';
import 'package:kotoview/src/features/home/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockLibraryService extends BimProjectLibraryService {
  final List<BimWorkProject> projects;
  MockLibraryService(this.projects);

  @override
  Future<List<BimWorkProject>> listProjects() async => projects;
}

Widget testApp(Widget home, {Locale locale = const Locale('bg')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
}

void main() {
  for (final locale in [const Locale('bg'), const Locale('en')]) {
    testWidgets('HomeScreen opens modules from startup cards in ${locale.languageCode}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(380, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        testApp(
          HomeScreen(
            onToggleTheme: (_) {},
            isDarkMode: false,
          ),
          locale: locale,
        ),
      );
      await tester.pump(const Duration(seconds: 4));

      final l10n = await AppLocalizations.delegate.load(locale);
      final moduleCards = [
        find.widgetWithText(OutlinedButton, l10n.moduleAioViewer),
        find.widgetWithText(OutlinedButton, l10n.moduleArchitectStudio),
        find.widgetWithText(OutlinedButton, l10n.moduleStructuralBim),
      ];
      expect(find.byType(TabBar), findsNothing);
      expect(find.byTooltip(l10n.supportDeveloper), findsNothing);
      for (final card in moduleCards) {
        expect(card.hitTestable(), findsOneWidget);
      }
      expect(
        tester.getCenter(moduleCards.first).dy,
        lessThan(tester.getCenter(moduleCards.last).dy),
      );

      await tester.binding.setSurfaceSize(const Size(1100, 700));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(moduleCards.first).dy,
        tester.getCenter(moduleCards.last).dy,
      );
      expect(
        tester.getCenter(moduleCards.first).dx,
        lessThan(tester.getCenter(moduleCards.last).dx),
      );

      await tester.binding.setSurfaceSize(const Size(380, 760));
      await tester.pumpAndSettle();
      for (var index = 0; index < moduleCards.length; index++) {
        await tester.tap(moduleCards[index]);
        await tester.pump();
        // The project libraries load asynchronously from platform storage.
        await tester.pump(const Duration(milliseconds: 300));

        final tabBar = tester.widget<TabBar>(find.byType(TabBar));
        expect(tabBar.controller!.index, index);
        switch (index) {
          case 0:
            expect(find.text(l10n.browseFiles), findsOneWidget);
          case 1:
            expect(find.byType(ArchitectStudioTab), findsOneWidget);
          case 2:
            expect(find.byType(StructuralStudioTab), findsOneWidget);
        }

        if (index == 1) {
          await tester.binding.handlePopRoute();
        } else {
          await tester.tap(find.byTooltip(l10n.homeModules));
        }
        await tester.pumpAndSettle();
        expect(find.byType(TabBar), findsNothing);
        expect(moduleCards[index].hitTestable(), findsOneWidget);
      }
    });
  }

  testWidgets('ArchitectStudioTab does not show alignment buttons or status', (tester) async {
    final now = DateTime.now();
    final mockProjects = [
      BimWorkProject(
        id: 'arch_1',
        name: 'Villa Architectural',
        location: 'Sofia',
        projectType: BimProjectType.architectural,
        createdAt: now,
        updatedAt: now,
        storeys: const [
          BimStoreyUnderlay(
            storeyId: 's1',
            name: '±0.00',
            elevation: 0.0,
            height: 3.0,
          ),
        ],
        alignmentConfirmed: false,
      ),
    ];

    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: ArchitectStudioTab(
            libraryService: MockLibraryService(mockProjects),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('bg'));

    // Open button should be present
    expect(find.text(l10n.bimProjectOpen), findsOneWidget);

    // "Align drawings" button must NOT be present
    expect(find.text(l10n.bimProjectAlignStoreys), findsNothing);

    // Alignment status badge must NOT be present
    expect(find.text(l10n.bimProjectStatusReady), findsNothing);
    expect(find.text(l10n.bimProjectStatusAlignment), findsNothing);
  });

  testWidgets('StructuralStudioTab displays alignment status and align button', (tester) async {
    final now = DateTime.now();
    final mockProjects = [
      BimWorkProject(
        id: 'struct_1',
        name: 'Building Structural',
        location: 'Plovdiv',
        projectType: BimProjectType.structural,
        createdAt: now,
        updatedAt: now,
        storeys: const [
          BimStoreyUnderlay(
            storeyId: 's1',
            name: '±0.00',
            elevation: 0.0,
            height: 3.0,
          ),
        ],
        alignmentConfirmed: false,
      ),
    ];

    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: StructuralStudioTab(
            libraryService: MockLibraryService(mockProjects),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('bg'));

    // Both open model and align buttons must be present
    expect(find.text(l10n.bimProjectOpen), findsOneWidget);
    expect(find.text(l10n.bimProjectAlignStoreys), findsOneWidget);

    // Alignment status badge must be present
    expect(find.text(l10n.bimProjectStatusAlignment), findsOneWidget);
  });

  testWidgets('ArchitectProjectWizardDialog offers Add Overlay for storey', (tester) async {
    await tester.pumpWidget(
      testApp(
        const ArchitectProjectWizardDialog(),
      ),
    );
    await tester.pumpAndSettle();

    // Switch to step 2 (Storeys)
    await tester.tap(find.byKey(const ValueKey('architect-wizard-step-2')));
    await tester.pumpAndSettle();

    final l10n = await AppLocalizations.delegate.load(const Locale('bg'));

    // The add overlay button must exist for storey 0
    expect(find.byKey(const ValueKey('architect-wizard-overlay-add-0')), findsOneWidget);
    expect(find.text(l10n.architectWizardAddOverlay), findsOneWidget);
  });
}
