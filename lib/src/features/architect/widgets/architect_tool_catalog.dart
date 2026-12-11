import 'package:flutter/material.dart';
import '../../../core/icons/app_icon.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../rendering/architect_2d_painter.dart' show ArchitectTool;

bool architectToolEditsWalls(ArchitectTool tool) =>
    tool == ArchitectTool.wall ||
    tool == ArchitectTool.door ||
    tool == ArchitectTool.window;

enum ArchitectToolCategory {
  plan,
  build,
  structure,
  stairs,
  decorative,
  services,
  furnishing,
  views,
  annotations,
  drawing,
  landscape,
  underlays,
  selection;

  String label(AppLocalizations l) => switch (this) {
    selection => l.architectCategoryEdit,
    plan => l.architectCategoryPlan,
    build => l.architectCategoryBuild,
    stairs => l.architectCategoryStairs,
    decorative => l.architectCategoryDecorative,
    structure => l.architectCategoryStructure,
    services => l.architectCategoryServices,
    furnishing => l.architectFurnishing,
    views => l.architectCategoryViews,
    annotations => l.architectCategoryAnnotations,
    drawing => l.architectCategoryDrawing,
    landscape => l.architectCategoryLandscape,
    underlays => l.architectToolCategoryUnderlays,
  };

  AppIconId get iconId => switch (this) {
    selection => AppIconId.select,
    plan => AppIconId.zone,
    build => AppIconId.wall,
    structure => AppIconId.beam,
    stairs => AppIconId.stairs,
    decorative => AppIconId.decorative3D,
    services => AppIconId.opening,
    furnishing => AppIconId.furniture,
    views => AppIconId.section,
    annotations => AppIconId.dimension,
    drawing => AppIconId.polyline,
    landscape => AppIconId.terrain,
    underlays => AppIconId.cadUnderlay,
  };

  Widget toolbarSymbol(
    AppLocalizations l, {
    required double size,
    Color? color,
  }) =>
      this == drawing
          ? Text(
              label(l),
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            )
          : AppIcon(iconId, size: size, color: color);

  bool get availableInDrawing =>
      this == selection ||
      this == annotations ||
      this == drawing ||
      this == decorative;

  static List<ArchitectToolCategory> forView({required bool drawingOnly}) => [
    selection,
    for (final category in values)
      if (category != selection &&
          (!drawingOnly || category.availableInDrawing))
        category,
  ];

  // A tool has one home. Sanitary fittings belong to furnishing; roofs are
  // architectural building elements rather than structural analysis tools.
  static ArchitectToolCategory of(ArchitectTool tool) => switch (tool) {
    ArchitectTool.select ||
    ArchitectTool.pan ||
    ArchitectTool.drag => selection,
    ArchitectTool.zone ||
    ArchitectTool.apartment ||
    ArchitectTool.zoneTable ||
    ArchitectTool.axis => plan,
    ArchitectTool.wall ||
    ArchitectTool.door ||
    ArchitectTool.window ||
    ArchitectTool.ceiling ||
    ArchitectTool.roof => build,
    ArchitectTool.stair => stairs,
    ArchitectTool.decorativeProfile ||
    ArchitectTool.decorativeFrame ||
    ArchitectTool.decorativeArc ||
    ArchitectTool.decorativeVoid ||
    ArchitectTool.decorativeLibrary => decorative,
    ArchitectTool.opening || ArchitectTool.services => services,
    ArchitectTool.component || ArchitectTool.floorDrain => furnishing,
    ArchitectTool.column ||
    ArchitectTool.beam ||
    ArchitectTool.slab => structure,
    ArchitectTool.section || ArchitectTool.elevation => views,
    ArchitectTool.dimension ||
    ArchitectTool.level ||
    ArchitectTool.text ||
    ArchitectTool.leader ||
    ArchitectTool.roofSlope ||
    ArchitectTool.measure => annotations,
    ArchitectTool.cadLine ||
    ArchitectTool.cadRect ||
    ArchitectTool.hatch ||
    ArchitectTool.cadCircle ||
    ArchitectTool.cadArc ||
    ArchitectTool.mask ||
    ArchitectTool.spline ||
    ArchitectTool.cadEllipse => drawing,
    ArchitectTool.cadUnderlay || ArchitectTool.rasterUnderlay => underlays,
    ArchitectTool.terrain ||
    ArchitectTool.contour ||
    ArchitectTool.terrainPad ||
    ArchitectTool.pathway ||
    ArchitectTool.vegetation ||
    ArchitectTool.siteFence ||
    ArchitectTool.street => landscape,
  };

  List<ArchitectTool> get tools => [
    for (final tool in ArchitectTool.values)
      if (of(tool) == this) tool,
  ];
}

extension ArchitectToolCatalogLabel on ArchitectTool {
  (AppIconId, String) presentation(AppLocalizations l) => switch (this) {
    ArchitectTool.pan => (AppIconId.pan, l.architectToolPan),
    ArchitectTool.select => (AppIconId.select, l.architectToolSelect),
    ArchitectTool.drag => (AppIconId.move, l.architectToolDrag),
    ArchitectTool.wall => (AppIconId.wall, l.architectToolWall),
    ArchitectTool.door => (AppIconId.door, l.architectToolDoor),
    ArchitectTool.window => (AppIconId.window, l.architectToolWindow),
    ArchitectTool.column => (AppIconId.column, l.architectToolColumn),
    ArchitectTool.beam => (AppIconId.beam, l.architectToolBeam),
    ArchitectTool.slab => (AppIconId.slab, l.architectToolSlab),
    ArchitectTool.ceiling => (AppIconId.layoutGrid, l.architectToolCeiling),
    ArchitectTool.floorDrain => (
      AppIconId.floorDrain,
      l.architectToolFloorDrain,
    ),
    ArchitectTool.roof => (AppIconId.roof, l.architectToolRoof),
    ArchitectTool.opening => (AppIconId.opening, l.architectToolOpening),
    ArchitectTool.stair => (AppIconId.stairs, l.architectToolStair),
    ArchitectTool.component => (AppIconId.furniture, l.architectToolComponent),
    ArchitectTool.services => (AppIconId.component, l.architectServiceBodies),
    ArchitectTool.zone => (AppIconId.zone, l.architectToolZone),
    ArchitectTool.apartment => (AppIconId.home, l.architectToolApartment),
    ArchitectTool.zoneTable => (AppIconId.schedule, l.architectToolZoneTable),
    ArchitectTool.dimension => (AppIconId.dimension, l.architectToolDimension),
    ArchitectTool.level => (AppIconId.level, l.architectToolLevel),
    ArchitectTool.text => (AppIconId.text, l.architectToolText),
    ArchitectTool.leader => (AppIconId.multileader, l.architectToolLeader),
    ArchitectTool.cadLine => (AppIconId.line, l.architectToolCadLine),
    ArchitectTool.cadRect => (AppIconId.rectangle, l.architectToolCadRect),
    ArchitectTool.hatch => (AppIconId.hatch, l.architectToolHatch),
    ArchitectTool.cadCircle => (AppIconId.radioOff, l.architectToolCadCircle),
    ArchitectTool.cadArc => (AppIconId.arc, l.architectToolCadArc),
    ArchitectTool.mask => (AppIconId.mask, l.architectToolMask),
    ArchitectTool.spline => (AppIconId.spline, l.architectToolSpline),
    ArchitectTool.cadEllipse => (AppIconId.ellipse, l.architectToolCadEllipse),
    ArchitectTool.roofSlope => (AppIconId.roofSlope, l.architectToolRoofSlope),
    ArchitectTool.section => (AppIconId.section, l.architectToolSection),
    ArchitectTool.elevation => (AppIconId.elevation, l.architectToolElevation),
    ArchitectTool.axis => (AppIconId.axis, l.architectToolAxis),
    ArchitectTool.measure => (AppIconId.measure, l.architectToolMeasure),
    ArchitectTool.decorativeProfile => (
      AppIconId.polygon,
      l.architectToolDecorativeProfile,
    ),
    ArchitectTool.decorativeFrame => (
      AppIconId.offset,
      l.architectToolDecorativeFrame,
    ),
    ArchitectTool.decorativeArc => (
      AppIconId.arc,
      l.architectToolDecorativeArc,
    ),
    ArchitectTool.decorativeVoid => (
      AppIconId.cutOpening,
      l.architectToolDecorativeVoid,
    ),
    ArchitectTool.decorativeLibrary => (
      AppIconId.library,
      l.architectToolDecorativeLibrary,
    ),
    ArchitectTool.cadUnderlay => (
      AppIconId.cadUnderlay,
      l.architectToolCadUnderlay,
    ),
    ArchitectTool.rasterUnderlay => (
      AppIconId.rasterUnderlay,
      l.architectToolRasterUnderlay,
    ),
    ArchitectTool.terrain => (AppIconId.terrain, l.architectToolTerrain),
    ArchitectTool.contour => (AppIconId.spline, l.architectToolContour),
    ArchitectTool.terrainPad => (
      AppIconId.rectangle,
      l.architectTerrainModePad,
    ),
    ArchitectTool.pathway => (AppIconId.pathway, l.architectToolPathway),
    ArchitectTool.vegetation => (
      AppIconId.vegetation,
      l.architectToolVegetation,
    ),
    ArchitectTool.siteFence => (AppIconId.fence, l.architectToolSiteFence),
    ArchitectTool.street => (AppIconId.roadEdit, l.architectToolStreet),
  };
}

typedef ArchitectToolChoice = ({
  ArchitectToolCategory category,
  ArchitectTool? tool,
});

/// Category overview and direct tool search share the same localized catalog.
class ArchitectToolBrowser extends StatefulWidget {
  final ArchitectToolCategory category;
  final ArchitectTool activeTool;
  final bool drawingOnly;
  final bool wallsReadOnly;
  final bool decorativeToolsEnabled;
  const ArchitectToolBrowser({
    super.key,
    required this.category,
    required this.activeTool,
    this.drawingOnly = false,
    this.wallsReadOnly = false,
    this.decorativeToolsEnabled = false,
  });

  @override
  State<ArchitectToolBrowser> createState() => _ToolBrowserState();
}

class _ToolBrowserState extends State<ArchitectToolBrowser> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final categories = ArchitectToolCategory.forView(
      drawingOnly: widget.drawingOnly,
    );
    bool categoryEnabled(ArchitectToolCategory category) =>
        category != ArchitectToolCategory.decorative ||
        widget.decorativeToolsEnabled;
    final current = categories.contains(widget.category) &&
            categoryEnabled(widget.category)
        ? widget.category
        : ArchitectToolCategory.drawing;
    Iterable<ArchitectTool> toolsFor(ArchitectToolCategory category) =>
        category.tools.where(
          (tool) => !widget.wallsReadOnly || !architectToolEditsWalls(tool),
        );
    final matches = [
      for (final c in categories)
        for (final t in toolsFor(c))
          if (query.isEmpty ||
              '${t.presentation(l).$2} ${c.label(l)}'.toLowerCase().contains(
                query.trim().toLowerCase(),
              ))
            t,
    ];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          12 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.architectToolCategories,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: l.close,
                  icon: const AppIcon(AppIconId.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            TextField(
              key: const ValueKey('architect-tool-search'),
              decoration: InputDecoration(
                labelText: l.architectToolSearch,
                prefixIcon: const AppIcon(AppIconId.search),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => query = value),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (query.isEmpty)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 600 ? 4 : 2;
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final c in categories)
                                SizedBox(
                                  width:
                                      (constraints.maxWidth -
                                          (columns - 1) * 8) /
                                      columns,
                                  child: Material(
                                    color: c == current
                                        ? colors.secondaryContainer
                                        : colors.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(12),
                                    child: InkWell(
                                      key: ValueKey(
                                        'architect-category-${c.name}',
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: categoryEnabled(c)
                                          ? () => Navigator.pop(context, (
                                              category: c,
                                              tool: null,
                                            ))
                                          : null,
                                      child: Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                if (c !=
                                                    ArchitectToolCategory.drawing) ...[
                                                  c.toolbarSymbol(
                                                    l,
                                                    size: 20,
                                                    color: categoryEnabled(c)
                                                        ? colors.primary
                                                        : colors.onSurface
                                                            .withValues(alpha: .38),
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                Expanded(
                                                  child: Text(
                                                    c.label(l),
                                                    style: Theme.of(
                                                      context,
                                                    ).textTheme.labelLarge,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              toolsFor(c)
                                                  .map(
                                                    (t) => t.presentation(l).$2,
                                                  )
                                                  .join(' · '),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color:
                                                        colors.onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    if (query.isEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        current.label(l),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (query.isNotEmpty && matches.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(l.architectToolNoResults),
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in query.isEmpty ? toolsFor(current) : matches)
                          OutlinedButton.icon(
                            key: ValueKey('architect-catalog-tool-${t.name}'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              backgroundColor: t == widget.activeTool
                                  ? colors.secondaryContainer
                                  : null,
                            ),
                            icon: t == ArchitectTool.mask
                                ? null
                                : AppIcon(t.presentation(l).$1, size: 20),
                            label: Text(t.presentation(l).$2),
                            onPressed: categoryEnabled(ArchitectToolCategory.of(t))
                                ? () => Navigator.pop(context, (
                                    category: ArchitectToolCategory.of(t),
                                    tool: t,
                                  ))
                                : null,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
