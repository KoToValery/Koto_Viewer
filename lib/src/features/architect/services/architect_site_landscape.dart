import 'dart:ui';

import '../models/architect_project.dart';

abstract final class ArchitectSiteLandscape {
  static ArchitectProject translate(ArchitectProject project, Offset delta) {
    final site = project.siteStorey;
    if (site == null || delta == Offset.zero) return project;

    List<Offset> shift(List<Offset> points) => [
      for (final p in points) p + delta,
    ];

    ArchitectTerrainSurface shiftTerrain(ArchitectTerrainSurface terrain) =>
        terrain.translatedMembers({
          for (final boundary in terrain.boundaries) boundary.id,
          for (final contour in terrain.contours) contour.id,
          for (final spot in terrain.spots) spot.id,
        }, delta);

    final survey = project.geodeticSurvey;
    final shiftedSurvey = survey != null && survey.hasDataForStorey(site.id)
        ? survey.withStoreyData(
            storeyId: site.id,
            storeyContours: [
              for (final c in survey.contoursForStorey(site.id))
                ArchitectGeodeticContour(
                  id: c.id,
                  storeyId: c.storeyId,
                  points: shift(c.points),
                  elevation: c.elevation,
                  isMajor: c.isMajor,
                  closed: c.closed,
                  sourceLayer: c.sourceLayer,
                ),
            ],
            storeyPoints: [
              for (final p in survey.pointsForStorey(site.id))
                ArchitectGeodeticPoint(
                  id: p.id,
                  storeyId: p.storeyId,
                  position: p.position + delta,
                  geodeticX: p.geodeticX,
                  geodeticY: p.geodeticY,
                  elevation: p.elevation,
                  sourceLayer: p.sourceLayer,
                ),
            ],
          )
        : survey;

    return project
        .updateStorey(
          site.copyWith(
            pathways: [
              for (final path in site.pathways)
                path.copyWith(points: shift(path.points)),
            ],
            vegetation: [
              for (final plant in site.vegetation)
                plant.copyWith(
                  position: plant.position + delta,
                  points: shift(plant.points),
                ),
            ],
            siteFences: [
              for (final fence in site.siteFences)
                fence.copyWith(points: shift(fence.points)),
            ],
            streets: [
              for (final street in site.streets)
                street.copyWith(points: shift(street.points)),
            ],
            siteParcel: site.siteParcel?.transformed((p) => p + delta),
          ),
        )
        .copyWith(
          existingTerrain: shiftTerrain(project.existingTerrain),
          proposedTerrain: shiftTerrain(project.proposedTerrain),
          geodeticSurvey: shiftedSurvey,
        );
  }
}
