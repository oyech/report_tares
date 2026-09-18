class MasterItem {
  final String id;
  final int? no;
  final String code;
  final String name;
  final String? satuan;
  final String? category;
  final String? description;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  MasterItem({
    required this.id,
    this.no,
    required this.code,
    required this.name,
    this.satuan,
    this.category,
    this.description,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MasterItem.fromJson(Map<String, dynamic> json) {
    return MasterItem(
      id: json['id']?.toString() ?? '',
      no: json['no'] as int?,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      satuan: _optionalText(json['satuan']),
      category: json['category']?.toString(),
      description: json['description']?.toString(),
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'no': no,
      'code': code,
      'name': name,
      'satuan': satuan,
      'category': category,
      'description': description,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  MasterItem copyWith({
    String? id,
    int? no,
    String? code,
    String? name,
    String? satuan,
    String? category,
    String? description,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MasterItem(
      id: id ?? this.id,
      no: no ?? this.no,
      code: code ?? this.code,
      name: name ?? this.name,
      satuan: satuan ?? this.satuan,
      category: category ?? this.category,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Search helper methods
  bool matchesQuery(String query) {
    final lowerQuery = query.toLowerCase();
    return code.toLowerCase().contains(lowerQuery) ||
        name.toLowerCase().contains(lowerQuery) ||
        (satuan?.toLowerCase().contains(lowerQuery) ?? false) ||
        (category?.toLowerCase().contains(lowerQuery) ?? false);
  }

  @override
  String toString() {
    return 'MasterItem(id: $id, code: $code, name: $name, satuan: $satuan)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MasterItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

String? _optionalText(dynamic value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}
