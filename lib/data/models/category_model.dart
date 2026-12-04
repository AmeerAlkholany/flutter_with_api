/// قسم واحد قادم من `/api/Categories`.
class CategoryModel {
  const CategoryModel({required this.id, required this.name, this.description});

  final int id;
  final String name;
  final String? description;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    // توحيد أسماء الحقول لتجنّب اختلاف حالة الأحرف بين الخوادم.
    final data = <String, dynamic>{
      for (final entry in json.entries) entry.key.toLowerCase(): entry.value,
    };

    final rawId = data['id'];
    final id = rawId is num
        ? rawId.toInt()
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    return CategoryModel(
      id: id,
      name: _asString(data['name']) ?? '',
      description: _asString(data['description']),
    );
  }

  /// يُستخدم في طلبات PUT حيث يتوقع الخادم الحقل `id` أيضاً.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'description': description,
      };

  Map<String, dynamic> toRequestJson() => <String, dynamic>{
        'name': name,
        'description': description,
      };

  static String? _asString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }
}
