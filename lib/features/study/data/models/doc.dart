/// 文档模型（列表项，轻量，不含 content）
class Doc {

  const Doc({
    required this.id,
    required this.title,
    this.folderId,
    this.accessEncrypted = false,
    this.storageEncrypted = false,
    this.isPinned = false,
    this.isTrashed = false,
    this.wordCount = 0,
    this.coverUrl,
    this.tags,
    this.contentPreview,
    this.updatedTime,
  });

  factory Doc.fromJson(Map<String, dynamic> json) {
    return Doc(
      id: json['id'] as int,
      title: json['title'] as String? ?? '未命名文档',
      folderId: json['folder_id'] as int?,
      accessEncrypted: json['access_encrypted'] as bool? ?? false,
      storageEncrypted: json['storage_encrypted'] as bool? ?? false,
      isPinned: json['is_pinned'] as bool? ?? false,
      isTrashed: json['is_trashed'] as bool? ?? false,
      wordCount: json['word_count'] as int? ?? 0,
      coverUrl: json['cover_url'] as String?,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>(),
      contentPreview: json['content_preview'] as String?,
      updatedTime: _parseDateTime(json['updated_time']),
    );
  }
  final int id;
  final String title;
  final int? folderId;
  final bool accessEncrypted;
  final bool storageEncrypted;
  final bool isPinned;
  final bool isTrashed;
  final int wordCount;
  final String? coverUrl;
  final List<String>? tags;
  final String? contentPreview;
  final DateTime? updatedTime;

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    final str = value.toString().replaceFirst(' ', 'T');
    return DateTime.tryParse(str);
  }
}

/// 文档详情（含 content，用于编辑器）
class DocDetail {

  const DocDetail({
    required this.id,
    required this.title,
    this.folderId,
    this.content,
    this.accessEncrypted = false,
    this.storageEncrypted = false,
    this.isPinned = false,
    this.isTrashed = false,
    this.wordCount = 0,
    this.coverUrl,
    this.tags,
    this.meta,
    this.createdTime,
    this.updatedTime,
  });

  factory DocDetail.fromJson(Map<String, dynamic> json) {
    return DocDetail(
      id: json['id'] as int,
      title: json['title'] as String? ?? '未命名文档',
      folderId: json['folder_id'] as int?,
      content: json['content'] as Map<String, dynamic>?,
      accessEncrypted: json['access_encrypted'] as bool? ?? false,
      storageEncrypted: json['storage_encrypted'] as bool? ?? false,
      isPinned: json['is_pinned'] as bool? ?? false,
      isTrashed: json['is_trashed'] as bool? ?? false,
      wordCount: json['word_count'] as int? ?? 0,
      coverUrl: json['cover_url'] as String?,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>(),
      meta: json['meta'] as Map<String, dynamic>?,
      createdTime: _parseDateTime(json['created_time']),
      updatedTime: _parseDateTime(json['updated_time']),
    );
  }
  final int id;
  final String title;
  final int? folderId;
  final Map<String, dynamic>? content;
  final bool accessEncrypted;
  final bool storageEncrypted;
  final bool isPinned;
  final bool isTrashed;
  final int wordCount;
  final String? coverUrl;
  final List<String>? tags;
  final Map<String, dynamic>? meta;
  final DateTime? createdTime;
  final DateTime? updatedTime;

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    final str = value.toString().replaceFirst(' ', 'T');
    return DateTime.tryParse(str);
  }
}
