import '../../../core/l10n/generated/app_localizations.dart';
import '../models/architect_section.dart';

String _alphabeticMark(int index) {
  final letter = String.fromCharCode(65 + index % 26);
  return index < 26 ? letter : _alphabeticMark(index ~/ 26 - 1) + letter;
}

// Exact matches against the formats used to save automatic titles before
// the marker had its own field, including titles created in another locale.
final _legacyMarks = <String, String>{
  for (final marker in Iterable.generate(26, _alphabeticMark)) ...{
    '$marker-$marker': marker,
    for (final locale in AppLocalizations.supportedLocales)
      '${lookupAppLocalizations(locale).architectToolSection} $marker-$marker':
          marker,
  },
};

String architectSectionMarker(ArchitectSection section, int index) {
  final marker = section.marker;
  if (marker != null && marker.isNotEmpty) return marker;
  return _legacyMarks[section.name] ?? _alphabeticMark(index);
}

String nextArchitectSectionMarker(List<ArchitectSection> sections) {
  final used = {
    for (final (index, section) in sections.indexed)
      architectSectionMarker(section, index),
  };
  var index = 0;
  while (used.contains(_alphabeticMark(index))) {
    index++;
  }
  return _alphabeticMark(index);
}
