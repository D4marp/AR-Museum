class Collection {
  Collection(this.json);
  final Map<String, dynamic> json;
  String get id => json['id'] as String;
  String get code => json['code'] as String;
  String get name => json['name'] as String;
  String get summary => json['summary'] as String? ?? '';
  String get history => json['history'] as String? ?? '';
  String get origin => json['origin'] as String? ?? '';
  String get category => json['category'] as String? ?? '';
  String get transcript => json['audio_transcript'] as String? ?? '';
  String get source => json['source_note'] as String? ?? '';
  String get attribution => json['attribution'] as String? ?? '';
  String? get thumbnail => json['thumbnail_url'] as String?;
  bool get isDemo => json['is_demo'] == true;
  bool get isFeatured => json['is_featured'] == true;
}

class Catalog {
  Catalog({required this.items, required this.museum, this.offline = false});
  final List<Collection> items;
  final Map<String, dynamic> museum;
  final bool offline;
  factory Catalog.fromJson(Map<String, dynamic> json, {bool offline = false}) =>
      Catalog(
        items: (json['collections'] as List)
            .map((e) => Collection(Map<String, dynamic>.from(e)))
            .toList(),
        museum: Map<String, dynamic>.from(json['museum']),
        offline: offline,
      );
  Map<String, dynamic> toJson() => {
    'collections': items.map((e) => e.json).toList(),
    'museum': museum,
  };
  Collection? find(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }
}

String? normalizeScanCode(String input) {
  if (input.length > 32) return null;
  final code = input.trim().toUpperCase();
  return RegExp(r'^MUSEUM-[0-9]{3}$').hasMatch(code) ? code : null;
}
