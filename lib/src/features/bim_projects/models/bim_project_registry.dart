import 'bim_work_project.dart';

String _normalize(String value) => value.trim().toLowerCase();

class BimProjectRegistryEntry {
  BimProjectRegistryEntry(this.project)
    : _text = [
        project.name,
        project.details.objectName,
        project.details.projectNumber,
        project.projectYear.toString(),
        project.details.client,
        project.details.settlement,
        project.details.location,
        project.details.cadastralId,
        for (final document in project.documents) document.name,
      ].map(_normalize).join('\n');

  final BimWorkProject project;
  final String _text;
}

class BimProjectRegistryFilter {
  const BimProjectRegistryFilter({
    this.year,
    this.settlement,
    this.status,
    this.groupByYear = false,
  });

  final int? year;
  final String? settlement;
  final BimProjectStatus? status;
  final bool groupByYear;

  List<BimWorkProject> apply(
    Iterable<BimProjectRegistryEntry> entries, {
    String query = '',
    BimProjectType? type,
  }) {
    final words = _normalize(
      query,
    ).split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    final selected = [
      for (final entry in entries)
        if ((type == null || entry.project.projectType == type) &&
            (year == null || entry.project.projectYear == year) &&
            (status == null || entry.project.status == status) &&
            (settlement == null ||
                _normalize(entry.project.details.settlement) ==
                    _normalize(settlement!)) &&
            words.every(entry._text.contains))
          entry.project,
    ];
    selected.sort((a, b) {
      if (groupByYear) {
        final yearOrder = b.projectYear.compareTo(a.projectYear);
        if (yearOrder != 0) return yearOrder;
      }
      final recent = b.updatedAt.compareTo(a.updatedAt);
      return recent != 0 ? recent : a.id.compareTo(b.id);
    });
    return selected;
  }
}
