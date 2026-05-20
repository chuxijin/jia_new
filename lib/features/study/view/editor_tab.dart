import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jia/features/study/view/note_editor_page.dart';

class EditorTab extends StatefulWidget {
  const EditorTab({super.key});

  @override
  State<EditorTab> createState() => _EditorTabState();
}

class _EditorTabState extends State<EditorTab> {
  // 使用标准的 ScrollController
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // 模拟笔记列表
  final List<_NoteItem> _notes = [
    _NoteItem(
      id: '1',
      title: '学习笔记',
      icon: '📚',
      coverColor: Colors.blue.shade200,
      coverImage: 'https://picsum.photos/200/300',
      updatedAt: DateTime.now().subtract(const Duration(hours: 1)),
    ),
    _NoteItem(
      id: '2',
      title: '项目计划',
      icon: '🎯',
      coverColor: Colors.green.shade200,
      updatedAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    _NoteItem(
      id: '3',
      title: '读书摘录',
      icon: '📖',
      coverColor: Colors.orange.shade200,
      updatedAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _notes.isEmpty ? _buildEmptyState() : _buildNotesList(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewNote,
        icon: const Icon(Icons.add),
        label: const Text('新建笔记'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.note_add_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            '还没有笔记',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击下方按钮创建第一篇笔记',
            style: TextStyle(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      itemCount: _notes.length,
      itemBuilder: (context, index) {
        final note = _notes[index];
        return _buildNoteCard(note);
      },
    );
  }

  Widget _buildNoteCard(_NoteItem note) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openNote(note),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 封面
            if (note.coverColor != null || note.coverImage != null)
              Container(
                height: 80,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: note.coverColor,
                  image: note.coverImage != null
                      ? DecorationImage(
                          image: NetworkImage(note.coverImage!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
              ),
            // 内容
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // 图标
                  if (note.icon != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        note.icon!,
                        style: const TextStyle(fontSize: 32),
                      ),
                    ),
                  // 标题和时间
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.title.isEmpty ? '无标题' : note.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatTime(note.updatedAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 更多按钮
                  IconButton(
                    icon: const Icon(Icons.more_vert, size: 20),
                    onPressed: () => _showNoteOptions(note),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) {
      return '刚刚';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes} 分钟前';
    } else if (diff.inDays < 1) {
      return '${diff.inHours} 小时前';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} 天前';
    } else {
      return '${time.month}月${time.day}日';
    }
  }

  void _createNewNote() {
    unawaited(
      Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (context) => const NoteEditorPage(),
        ),
      ),
    );
  }

  void _openNote(_NoteItem note) {
    unawaited(
      Navigator.push<void>(
        context,
        MaterialPageRoute<void>(
          builder: (context) => NoteEditorPage(
            initialTitle: note.title,
          ),
        ),
      ),
    );
  }

  void _showNoteOptions(_NoteItem note) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('编辑'),
                onTap: () {
                  Navigator.pop(context);
                  _openNote(note);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined),
                title: const Text('复制'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO(User): 复制笔记
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: const Text('分享'),
                onTap: () {
                  Navigator.pop(context);
                  // TODO(User): 分享
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('删除', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteNote(note);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteNote(_NoteItem note) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('删除笔记'),
          content: Text(
            '确定要删除 "${note.title.isEmpty ? "无标题" : note.title}" 吗？',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _notes.removeWhere((n) => n.id == note.id);
                });
              },
              child: const Text('删除', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}

// 移除这里的 ExerciseRepository 定义，它已经在单独的文件中定义了
// 如果需要使用，请通过 import 引入。

class _NoteItem {
  _NoteItem({
    required this.id,
    required this.title,
    required this.updatedAt,
    this.icon,
    this.coverColor,
    this.coverImage,
  });
  final String id;
  final String title;
  final String? icon;
  final Color? coverColor;
  final String? coverImage;
  final DateTime updatedAt;
}
