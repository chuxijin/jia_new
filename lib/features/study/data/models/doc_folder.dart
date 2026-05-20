/// 文件夹模型
class DocFolder {

  const DocFolder({
    required this.id,
    required this.name,
    this.parentId,
    this.icon,
    this.sortOrder = 0,
    this.createdTime,
    this.updatedTime,
    this.children = const [],
  });

  factory DocFolder.fromJson(Map<String, dynamic> json) {
    return DocFolder(
      id: json['id'] as int,
      name: json['name'] as String,
      parentId: json['parent_id'] as int?,
      icon: json['icon'] as String?,
      sortOrder: json['sort_order'] as int? ?? 0,
      createdTime: _parseDateTime(json['created_time']),
      updatedTime: _parseDateTime(json['updated_time']),
      children:
          (json['children'] as List<dynamic>?)
              ?.map((e) => DocFolder.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
  final int id;
  final String name;
  final int? parentId;
  final String? icon;
  final int sortOrder;
  final DateTime? createdTime;
  final DateTime? updatedTime;
  final List<DocFolder> children;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      if (parentId != null) 'parent_id': parentId,
      if (icon != null) 'icon': icon,
      'sort_order': sortOrder,
    };
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    final str = value.toString().replaceFirst(' ', 'T');
    return DateTime.tryParse(str);
  }
}
