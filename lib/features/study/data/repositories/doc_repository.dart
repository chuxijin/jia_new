
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/study/data/models/doc.dart';
import 'package:jia/features/study/data/models/doc_folder.dart';

/// 文档数据仓库
class DocRepository {
  DocRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  // ===================== Folder =====================

  /// 获取文件夹树
  Future<List<DocFolder>> getFolderTree() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.docFolderTree,
    );
    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final list = data['data'] as List<dynamic>;
      return list
          .map((e) => DocFolder.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  /// 创建文件夹
  Future<DocFolder> createFolder({
    required String name,
    int? parentId,
    String? icon,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.docFolders,
      data: {
        'name': name,
        'parent_id': ?parentId,
        'icon': ?icon,
      },
    );
    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      return DocFolder.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception(data['msg'] ?? '创建文件夹失败');
  }

  /// 更新文件夹
  Future<void> updateFolder(int id, {String? name, String? icon}) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (icon != null) body['icon'] = icon;

    final response = await _apiClient.put<Map<String, dynamic>>(
      ApiEndpoints.docFolder(id),
      data: body,
    );
    final data = response.data!;
    if (data['code'] != 200) {
      throw Exception(data['msg'] ?? '更新文件夹失败');
    }
  }

  /// 删除文件夹
  Future<void> deleteFolder(int id) async {
    final response = await _apiClient.delete<Map<String, dynamic>>(
      ApiEndpoints.docFolder(id),
    );
    final data = response.data!;
    if (data['code'] != 200) {
      throw Exception(data['msg'] ?? '删除文件夹失败');
    }
  }

  // ===================== Doc =====================

  /// 获取文档列表（分页）
  Future<List<Doc>> getDocs({
    int? folderId,
    bool isTrashed = false,
    bool? isPinned,
    String? title,
    int page = 1,
    int size = 50,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'size': size,
      'is_trashed': isTrashed,
    };
    if (folderId != null) queryParams['folder_id'] = folderId;
    if (isPinned != null) queryParams['is_pinned'] = isPinned;
    if (title != null) queryParams['title'] = title;

    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.docs,
      queryParameters: queryParams,
    );
    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      final pageData = data['data'] as Map<String, dynamic>;
      final items = pageData['items'] as List<dynamic>;
      return items.map((e) => Doc.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [];
  }

  /// 获取文档详情（含 content）
  Future<DocDetail> getDoc(int id) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.doc(id),
    );
    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      return DocDetail.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception(data['msg'] ?? '获取文档失败');
  }

  /// 创建文档
  Future<DocDetail> createDoc({
    String title = '未命名文档',
    int? folderId,
    Map<String, dynamic>? content,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.docs,
      data: {
        'title': title,
        'folder_id': ?folderId,
        'content': ?content,
      },
    );
    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      return DocDetail.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception(data['msg'] ?? '创建文档失败');
  }

  /// 更新文档
  Future<void> updateDoc(
    int id, {
    String? title,
    Map<String, dynamic>? content,
    bool? isPinned,
    int? folderId,
    int? wordCount,
    bool? accessEncrypted,
    String? accessPassword,
    bool? storageEncrypted,
  }) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (content != null) body['content'] = content;
    if (isPinned != null) body['is_pinned'] = isPinned;
    if (folderId != null) body['folder_id'] = folderId;
    if (wordCount != null) body['word_count'] = wordCount;
    if (accessEncrypted != null) body['access_encrypted'] = accessEncrypted;
    if (accessPassword != null) body['access_password'] = accessPassword;
    if (storageEncrypted != null) body['storage_encrypted'] = storageEncrypted;

    final response = await _apiClient.put<Map<String, dynamic>>(
      ApiEndpoints.doc(id),
      data: body,
    );
    final data = response.data!;
    if (data['code'] != 200) {
      throw Exception(data['msg'] ?? '更新文档失败');
    }
  }

  /// 验证文档访问密码
  Future<DocDetail> verifyDocAccess(int id, String password) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.docVerifyAccess(id),
      data: {'password': password},
    );
    final data = response.data!;
    if (data['code'] == 200 && data['data'] != null) {
      return DocDetail.fromJson(data['data'] as Map<String, dynamic>);
    }
    throw Exception(data['msg'] ?? '验证失败');
  }

  /// 移入回收站
  Future<void> trashDoc(int id) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      ApiEndpoints.docTrash(id),
    );
    final data = response.data!;
    if (data['code'] != 200) {
      throw Exception(data['msg'] ?? '操作失败');
    }
  }

  /// 从回收站恢复
  Future<void> restoreDoc(int id) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      ApiEndpoints.docRestore(id),
    );
    final data = response.data!;
    if (data['code'] != 200) {
      throw Exception(data['msg'] ?? '操作失败');
    }
  }

  /// 移动文档到目标文件夹
  Future<void> moveDocs(List<int> docIds, {int? folderId}) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      ApiEndpoints.docMove,
      data: {
        'doc_ids': docIds,
        'target_folder_id': folderId,
      },
    );
    final data = response.data!;
    if (data['code'] != 200) {
      throw Exception(data['msg'] ?? '移动文档失败');
    }
  }

  /// 永久删除文档
  Future<void> deleteDoc(int id) async {
    final response = await _apiClient.delete<Map<String, dynamic>>(
      ApiEndpoints.doc(id),
    );
    final data = response.data!;
    if (data['code'] != 200) {
      throw Exception(data['msg'] ?? '删除文档失败');
    }
  }
}
