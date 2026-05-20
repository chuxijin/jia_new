import 'dart:async';
import 'package:flutter/material.dart';
import 'package:jia/features/study/data/models/doc.dart';
import 'package:jia/features/study/data/models/doc_folder.dart';
import 'package:jia/features/study/data/repositories/doc_repository.dart';
import 'package:jia/features/study/view/note_editor_page.dart';

/// 文档列表页（类似 AppFlowy / Notion 侧边栏）
class StudyPage extends StatefulWidget {
  const StudyPage({super.key});

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  final DocRepository _repo = DocRepository();

  /// 当前文件夹路径栈（id, name）
  final List<_FolderBreadcrumb> _folderStack = [
    const _FolderBreadcrumb(id: null, name: '个人的'),
  ];

  /// 文件夹树（从 API 获取）
  List<DocFolder> _folderTree = [];

  /// 当前文件夹下的文档
  List<Doc> _docs = [];

  bool _isLoading = true;
  String? _error;

  /// 多选模式
  bool _isSelectMode = false;
  final Set<int> _selectedDocIds = {};

  int? get _currentFolderId => _folderStack.last.id;

  /// 从树中提取当前层级的文件夹
  List<DocFolder> get _currentFolders {
    if (_currentFolderId == null) {
      // 根目录：返回顶层文件夹
      return _folderTree;
    }
    // 在树中递归查找当前文件夹的 children
    final folder = _findFolder(_folderTree, _currentFolderId!);
    return folder?.children ?? [];
  }

  DocFolder? _findFolder(List<DocFolder> folders, int id) {
    for (final f in folders) {
      if (f.id == id) return f;
      final found = _findFolder(f.children, id);
      if (found != null) return found;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadData());
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _repo.getFolderTree(),
        _repo.getDocs(folderId: _currentFolderId),
      ]);
      if (mounted) {
        setState(() {
          _folderTree = results[0] as List<DocFolder>;
          _docs = results[1] as List<Doc>;
          _isLoading = false;
        });
      }
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  /// 仅刷新当前文件夹的文档列表
  Future<void> _refreshDocs() async {
    try {
      final docs = await _repo.getDocs(folderId: _currentFolderId);
      if (mounted) setState(() => _docs = docs);
    } on Exception catch (_) {}
  }

  void _exitSelectMode() {
    setState(() {
      _isSelectMode = false;
      _selectedDocIds.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final folders = _currentFolders;
    final docs = _docs;
    final itemCount = folders.length + docs.length;

    return PopScope(
      canPop: !_isSelectMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isSelectMode) {
          _exitSelectMode();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _isSelectMode
                  ? _buildSelectHeader(context)
                  : _buildHeader(context),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? _buildError()
                    : itemCount == 0
                    ? _buildEmpty()
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 80),
                          itemCount: itemCount,
                          itemBuilder: (context, index) {
                            if (index < folders.length) {
                              return _buildFolderTile(folders[index]);
                            }
                            return _buildDocTile(
                              docs[index - folders.length],
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 正常模式顶栏 ──

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(child: _buildBreadcrumb()),
          if (_docs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.checklist, size: 22),
              onPressed: () {
                setState(() => _isSelectMode = true);
              },
            ),
          IconButton(
            icon: const Icon(Icons.add, size: 24),
            onPressed: _showCreateMenu,
          ),
        ],
      ),
    );
  }

  // ── 多选模式顶栏 ──

  Widget _buildSelectHeader(BuildContext context) {
    final allSelected = _selectedDocIds.length == _docs.length &&
        _docs.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Text(
            '已选 ${_selectedDocIds.length} 项',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          TextButton(
            onPressed: () {
              setState(() {
                if (allSelected) {
                  _selectedDocIds.clear();
                } else {
                  _selectedDocIds
                    ..clear()
                    ..addAll(_docs.map((d) => d.id));
                }
              });
            },
            child: Text(allSelected ? '取消全选' : '全选'),
          ),
          TextButton(
            onPressed: _selectedDocIds.isEmpty
                ? null
                : () => _showMoveToFolderDialog(_selectedDocIds.toList()),
            child: const Text('移动到'),
          ),
          TextButton(
            onPressed: _exitSelectMode,
            child: const Text('取消'),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumb() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _folderStack.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Colors.grey[500],
                ),
              ),
            GestureDetector(
              onTap: i < _folderStack.length - 1
                  ? () {
                      setState(() {
                        _folderStack.removeRange(
                          i + 1,
                          _folderStack.length,
                        );
                        _docs = [];
                      });
                      unawaited(_refreshDocs());
                    }
                  : null,
              child: Text(
                _folderStack[i].name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: i < _folderStack.length - 1
                      ? Colors.grey[600]
                      : Colors.black87,
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Icon(Icons.chevron_right, size: 18, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  // ── 错误状态 ──

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 12),
          Text('加载失败', style: TextStyle(color: Colors.grey[500], fontSize: 15)),
          const SizedBox(height: 8),
          TextButton(onPressed: _loadData, child: const Text('重试')),
        ],
      ),
    );
  }

  // ── 空状态 ──

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.description_outlined, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 12),
          Text('暂无文档', style: TextStyle(color: Colors.grey[500], fontSize: 15)),
          const SizedBox(height: 4),
          Text(
            '点击右上角 + 创建',
            style: TextStyle(color: Colors.grey[400], fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ── 文件夹行（拖放目标） ──

  Widget _buildFolderTile(DocFolder folder) {
    return DragTarget<Doc>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) {
        unawaited(_moveDocsToFolder([details.data.id], folder.id));
      },
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;
        return Container(
          decoration: isHovering
              ? BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary,
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(8),
                )
              : null,
          child: InkWell(
            onTap: () => _openFolder(folder),
            onLongPress: () => _showFolderOptions(folder),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Text(
                    folder.icon ?? '📁',
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      folder.name,
                      style:
                          const TextStyle(fontSize: 15, color: Colors.black87),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: Colors.grey[400]),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── 文档行（可拖拽 + 可多选） ──

  Widget _buildDocTile(Doc doc) {
    if (_isSelectMode) {
      return _buildSelectableDocTile(doc);
    }
    return _buildDraggableDocTile(doc);
  }

  Widget _buildDraggableDocTile(Doc doc) {
    final child = _buildDocContent(doc);

    return LongPressDraggable<Doc>(
      data: doc,
      feedback: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 240,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            doc.title.isEmpty ? '未命名页面' : doc.title,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.4, child: child),
      child: child,
    );
  }

  Widget _buildSelectableDocTile(Doc doc) {
    final isSelected = _selectedDocIds.contains(doc.id);
    return InkWell(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedDocIds.remove(doc.id);
          } else {
            _selectedDocIds.add(doc.id);
          }
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          children: [
            Checkbox(
              value: isSelected,
              onChanged: (v) {
                setState(() {
                  if (v == true) {
                    _selectedDocIds.add(doc.id);
                  } else {
                    _selectedDocIds.remove(doc.id);
                  }
                });
              },
            ),
            const SizedBox(width: 4),
            if (doc.isPinned)
              const Text('⭐', style: TextStyle(fontSize: 20))
            else
              Icon(
                Icons.description_outlined,
                size: 22,
                color: Colors.grey[500],
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                doc.title.isEmpty ? '未命名页面' : doc.title,
                style: TextStyle(
                  fontSize: 15,
                  color: doc.title.isEmpty ? Colors.grey[500] : Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocContent(Doc doc) {
    final hasPreview =
        doc.contentPreview != null && doc.contentPreview!.isNotEmpty;
    final dateStr = _formatDate(doc.updatedTime);

    return InkWell(
      onTap: () => _openDoc(doc),
      onLongPress: () => _showDocOptions(doc),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: doc.isPinned
                  ? const Text('⭐', style: TextStyle(fontSize: 20))
                  : Icon(
                      Icons.description_outlined,
                      size: 22,
                      color: Colors.grey[500],
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doc.title.isEmpty ? '未命名页面' : doc.title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color:
                          doc.title.isEmpty ? Colors.grey[500] : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (hasPreview) ...[
                    const SizedBox(height: 3),
                    Text(
                      doc.contentPreview!,
                      style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (dateStr != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      dateStr,
                      style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                    ),
                  ],
                ],
              ),
            ),
            if (doc.accessEncrypted)
              Padding(
                padding: const EdgeInsets.only(left: 6, top: 2),
                child: Icon(Icons.lock, size: 16, color: Colors.orange[400]),
              ),
            if (doc.storageEncrypted)
              Padding(
                padding: const EdgeInsets.only(left: 6, top: 2),
                child: Icon(Icons.shield, size: 16, color: Colors.blue[400]),
              ),
          ],
        ),
      ),
    );
  }

  String? _formatDate(DateTime? date) {
    if (date == null) return null;
    final now = DateTime.now();
    if (date.year == now.year) {
      return '${date.month}月${date.day}日';
    }
    return '${date.year}年${date.month}月${date.day}日';
  }

  // ── 操作 ──

  void _openFolder(DocFolder folder) {
    setState(() {
      _folderStack.add(_FolderBreadcrumb(id: folder.id, name: folder.name));
      _docs = [];
    });
    unawaited(_refreshDocs());
  }

  Future<void> _openDoc(Doc doc) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorPage(
          docId: doc.id,
          initialTitle: doc.title,
        ),
      ),
    );
    // 返回后刷新列表（标题可能改了）
    if (mounted) await _refreshDocs();
  }

  Future<void> _moveDocsToFolder(List<int> docIds, int? folderId) async {
    try {
      await _repo.moveDocs(docIds, folderId: folderId);
      if (mounted) {
        if (_isSelectMode) _exitSelectMode();
        await _refreshDocs();
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('移动失败: $e')),
        );
      }
    }
  }

  void _showCreateMenu() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('新建文档'),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(_createDoc());
                },
              ),
              ListTile(
                leading: const Icon(Icons.create_new_folder_outlined),
                title: const Text('新建文件夹'),
                onTap: () {
                  Navigator.pop(context);
                  _createFolder();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createDoc() async {
    try {
      final detail = await _repo.createDoc(
        title: '',
        folderId: _currentFolderId,
      );
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => NoteEditorPage(
              docId: detail.id,
              initialTitle: detail.title,
            ),
          ),
        );
        if (mounted) unawaited(_refreshDocs());
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('创建失败: $e')),
        );
      }
    }
  }

  void _createFolder() {
    final controller = TextEditingController();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('新建文件夹'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: '文件夹名称'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(dialogContext);
                try {
                  await _repo.createFolder(
                    name: name,
                    parentId: _currentFolderId,
                  );
                  unawaited(_loadData()); // 刷新文件夹树 + 文档列表
                } on Exception catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('创建失败: $e')),
                    );
                  }
                }
              },
              child: const Text('创建'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDocOptions(Doc doc) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(doc.isPinned ? Icons.star : Icons.star_border),
                title: Text(doc.isPinned ? '取消置顶' : '置顶'),
                onTap: () async {
                  Navigator.pop(context);
                  try {
                    await _repo.updateDoc(doc.id, isPinned: !doc.isPinned);
                    if (mounted) await _refreshDocs();
                  } on Exception catch (_) {}
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('重命名'),
                onTap: () {
                  Navigator.pop(context);
                  _renameDoc(doc);
                },
              ),
              ListTile(
                leading: const Icon(Icons.drive_file_move_outline),
                title: const Text('移动到'),
                onTap: () {
                  Navigator.pop(context);
                  _showMoveToFolderDialog([doc.id]);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('删除', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteDoc(doc);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFolderOptions(DocFolder folder) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('重命名'),
                onTap: () {
                  Navigator.pop(context);
                  _renameFolder(folder);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('删除', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  try {
                    await _repo.deleteFolder(folder.id);
                    if (mounted) unawaited(_loadData());
                  } on Exception catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('删除失败: $e')),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 移动到文件夹对话框 ──

  void _showMoveToFolderDialog(List<int> docIds) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (context) => DraggableScrollableSheet(
          initialChildSize: 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.8,
          expand: false,
          builder: (context, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Text(
                      '移动到',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    // 根目录选项
                    ListTile(
                      leading: const Icon(Icons.folder_open),
                      title: const Text('根目录（个人的）'),
                      enabled: _currentFolderId != null,
                      onTap: _currentFolderId != null
                          ? () {
                              Navigator.pop(context);
                              unawaited(
                                _moveDocsToFolder(docIds, null),
                              );
                            }
                          : null,
                    ),
                    const Divider(height: 1),
                    // 递归展示文件夹树
                    ..._buildFolderTreeItems(
                      _folderTree,
                      docIds,
                      context,
                      depth: 0,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFolderTreeItems(
    List<DocFolder> folders,
    List<int> docIds,
    BuildContext sheetContext, {
    required int depth,
  }) {
    final items = <Widget>[];
    for (final folder in folders) {
      final isCurrent = folder.id == _currentFolderId;
      items.add(
        ListTile(
          contentPadding: EdgeInsets.only(left: 16.0 + depth * 24),
          leading: Text(
            folder.icon ?? '📁',
            style: const TextStyle(fontSize: 20),
          ),
          title: Text(
            folder.name,
            style: TextStyle(
              color: isCurrent ? Colors.grey : null,
            ),
          ),
          trailing: isCurrent
              ? Text(
                  '当前',
                  style: TextStyle(color: Colors.grey[400], fontSize: 12),
                )
              : null,
          enabled: !isCurrent,
          onTap: !isCurrent
              ? () {
                  Navigator.pop(sheetContext);
                  unawaited(_moveDocsToFolder(docIds, folder.id));
                }
              : null,
        ),
      );
      if (folder.children.isNotEmpty) {
        items.addAll(
          _buildFolderTreeItems(
            folder.children,
            docIds,
            sheetContext,
            depth: depth + 1,
          ),
        );
      }
    }
    return items;
  }

  void _renameDoc(Doc doc) {
    final controller = TextEditingController(text: doc.title);
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('重命名'),
          content: TextField(controller: controller, autofocus: true),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                final name = controller.text.trim();
                Navigator.pop(context);
                try {
                  await _repo.updateDoc(doc.id, title: name);
                  if (mounted) await _refreshDocs();
                } on Exception catch (_) {}
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }

  void _renameFolder(DocFolder folder) {
    final controller = TextEditingController(text: folder.name);
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('重命名'),
          content: TextField(controller: controller, autofocus: true),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(context);
                try {
                  await _repo.updateFolder(folder.id, name: name);
                  if (mounted) unawaited(_loadData());
                } on Exception catch (_) {}
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteDoc(Doc doc) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('删除文档'),
          content: Text('确定删除「${doc.title.isEmpty ? "未命名页面" : doc.title}」？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                try {
                  await _repo.trashDoc(doc.id);
                  if (mounted) await _refreshDocs();
                } on Exception catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('删除失败: $e')),
                    );
                  }
                }
              },
              child: const Text('删除', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderBreadcrumb {
  const _FolderBreadcrumb({required this.id, required this.name});
  final int? id;
  final String name;
}
