enum BimProjectStatus { active, completed, archived }

enum BimDocumentCategory { incoming, working, issued }

class BimProjectDocument {
  const BimProjectDocument({
    required this.id,
    required this.name,
    required this.addedAt,
    required this.category,
  });

  final String id, name;
  final DateTime addedAt;
  final BimDocumentCategory category;

  String get relativePath {
    final cleaned = name.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_');
    final extension = RegExp(r'\.[a-zA-Z0-9]{1,12}$').firstMatch(cleaned);
    final stem = cleaned.substring(0, extension?.start ?? cleaned.length);
    final shortened = String.fromCharCodes(stem.runes.take(80));
    final base = shortened.replaceFirst(RegExp(r'[ .]+$'), '');
    final reserved = RegExp(
      r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\.|$)',
      caseSensitive: false,
    );
    final safeName = base.isEmpty || reserved.hasMatch(base) ? '_$base' : base;
    return 'documents/$id/$safeName${extension?.group(0) ?? ''}';
  }

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'addedAt': addedAt.toIso8601String(),
    'category': category.name,
  };

  static List<BimProjectDocument> readList(Object? value) {
    if (value is! List) return const [];
    final documents = <BimProjectDocument>[];
    final ids = <String>{};
    for (final item in value.whereType<Map>()) {
      final id = item['id'], name = item['name'];
      final addedAt = DateTime.tryParse(item['addedAt']?.toString() ?? '');
      final category = BimDocumentCategory.values
          .where((category) => category.name == item['category'])
          .firstOrNull;
      if (id is String &&
          RegExp(r'^[a-f0-9-]{1,64}$').hasMatch(id) &&
          name is String &&
          name.trim().isNotEmpty &&
          addedAt != null &&
          category != null &&
          ids.add(id)) {
        documents.add(
          BimProjectDocument(
            id: id,
            name: name,
            addedAt: addedAt,
            category: category,
          ),
        );
      }
    }
    return List.unmodifiable(documents);
  }
}
