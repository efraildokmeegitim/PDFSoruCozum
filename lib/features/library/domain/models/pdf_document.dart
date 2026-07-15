class PdfDocument {
  final String id;
  final String name;
  final String filePath;
  final DateTime addedAt;
  final DateTime? lastOpenedAt;
  final int? pageCount;

  PdfDocument({
    required this.id,
    required this.name,
    required this.filePath,
    required this.addedAt,
    this.lastOpenedAt,
    this.pageCount,
  });

  PdfDocument copyWith({
    String? id,
    String? name,
    String? filePath,
    DateTime? addedAt,
    DateTime? lastOpenedAt,
    int? pageCount,
  }) {
    return PdfDocument(
      id: id ?? this.id,
      name: name ?? this.name,
      filePath: filePath ?? this.filePath,
      addedAt: addedAt ?? this.addedAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      pageCount: pageCount ?? this.pageCount,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'filePath': filePath,
      'addedAt': addedAt.toIso8601String(),
      'lastOpenedAt': lastOpenedAt?.toIso8601String(),
      'pageCount': pageCount,
    };
  }

  factory PdfDocument.fromJson(Map<String, dynamic> json) {
    return PdfDocument(
      id: json['id'],
      name: json['name'],
      filePath: json['filePath'],
      addedAt: DateTime.parse(json['addedAt']),
      lastOpenedAt: json['lastOpenedAt'] != null
          ? DateTime.parse(json['lastOpenedAt'])
          : null,
      pageCount: json['pageCount'],
    );
  }
}
