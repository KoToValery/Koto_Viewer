import '../../../core/l10n/generated/app_localizations.dart';
import '../models/architect_project.dart';

/// Shared plan text for the drawing and ceiling properties.
String architectCeilingAnnotation(
  ArchitectProject project,
  ArchitectSuspendedCeiling ceiling,
  double clearHeight,
  AppLocalizations l10n,
) {
  if (ceiling.customAnnotation case final text?) {
    return ceiling.showLabel ? text.trim() : '';
  }
  final designation = ceiling.label.trim();
  return [
    if (ceiling.showLabel)
      if (designation.isNotEmpty)
        designation
      else if (ceiling.type == SuspendedCeilingType.armstrong)
        l10n.architectCeilingGridLabel(
          (ceiling.tileWidth * 100).round(),
          (ceiling.tileLength * 100).round(),
        )
      else
        l10n.architectCeilingGypsum,
    if (ceiling.showElevationMarker) 'H=${project.formatLength(clearHeight)}',
  ].join('\n');
}
