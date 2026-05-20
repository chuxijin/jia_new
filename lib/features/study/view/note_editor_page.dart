import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jia/features/study/data/repositories/doc_repository.dart';
import 'package:jia/features/study/view/widgets/editor/plugins/plugins.dart';
import 'package:jia/features/study/view/widgets/editor/custom_mobile_toolbar.dart';

/// 笔记编辑页面
class NoteEditorPage extends StatefulWidget {
  const NoteEditorPage({
    super.key,
    this.docId,
    this.initialTitle,
    this.initialCoverUrl,
  });

  final int? docId;
  final String? initialTitle;
  final String? initialCoverUrl;

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final DocRepository _repo = DocRepository();

  late EditorState _editorState;
  late EditorScrollController _editorScrollController;
  late final TextEditingController _titleController;
  late final FocusNode _titleFocusNode;
  late Map<String, BlockComponentBuilder> _blockComponentBuilders;

  String? _coverImagePath;
  Color? _coverColor;
  String? _pageIcon;

  bool _isLoading = true;
  bool _hasUnsavedChanges = false;
  bool _isSaving = false;
  bool _autoSaveEnabled = true;

  /// 加密状态
  bool _accessEncrypted = false;
  bool _storageEncrypted = false;

  /// 自动保存防抖定时器（内容变化后 3 秒触发）
  Timer? _autoSaveTimer;

  /// transactionStream 订阅
  StreamSubscription<dynamic>? _transactionSub;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _titleFocusNode = FocusNode();
    _coverImagePath = widget.initialCoverUrl;

    _titleController.addListener(_onContentChanged);

    if (widget.docId != null) {
      unawaited(_loadDoc());
    } else {
      _initEditor(null);
      _isLoading = false;
    }
  }

  Future<void> _loadDoc() async {
    try {
      final detail = await _repo.getDoc(widget.docId!);
      if (!mounted) return;

      _titleController.text = detail.title;
      _coverImagePath = detail.coverUrl;
      _accessEncrypted = detail.accessEncrypted;
      _storageEncrypted = detail.storageEncrypted;

      if (detail.accessEncrypted && detail.content == null) {
        // 访问加密且未验证 -> 弹密码框 -> verifyDocAccess
        final password = await _showPasswordDialog(isDecrypt: true);
        if (password != null && password.isNotEmpty) {
          try {
            final verified = await _repo.verifyDocAccess(
              widget.docId!,
              password,
            );
            _initEditor(verified.content);
          } on Exception catch (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('密码错误，无法查看')),
              );
              Navigator.pop(context);
            }
            return;
          }
        } else {
          // 用户取消输入密码，返回上一页
          if (mounted) Navigator.pop(context);
          return;
        }
      } else {
        // 无访问加密 或 存储加密（服务端已解密）-> 直接加载
        _initEditor(detail.content);
      }
      setState(() => _isLoading = false);
    } on Exception catch (e) {
      if (mounted) {
        _initEditor(null);
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('加载文档失败: $e')),
        );
      }
    }
  }

  void _initEditor(Map<String, dynamic>? content) {
    Document doc;
    if (content != null && content.containsKey('document')) {
      try {
        doc = Document.fromJson(content);
      } on Exception catch (_) {
        doc = Document(
          root: pageNode(children: [paragraphNode(text: '')]),
        );
      }
    } else {
      doc = Document(
        root: pageNode(children: [paragraphNode(text: '')]),
      );
    }

    _editorState = EditorState(document: doc);
    _editorScrollController = EditorScrollController(
      editorState: _editorState,
    );
    _blockComponentBuilders = _buildBlockComponentBuilders();

    _editorState.selectionNotifier.addListener(_onSelectionChanged);
    _transactionSub = _editorState.transactionStream.listen((_) {
      _onContentChanged();
    });
  }

  /// 内容变化时启动自动保存防抖
  void _onContentChanged() {
    _hasUnsavedChanges = true;
    if (!_autoSaveEnabled) return;
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(seconds: 3), _saveDoc);
  }

  void _onSelectionChanged() {
    final selection = _editorState.selection;
    if (selection == null || !selection.isCollapsed) return;

    final node = _editorState.getNodeAtPath(selection.start.path);
    if (node == null) return;

    if (node.type == DividerBlockKeys.type) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showBlockActionMenu(node);
      });
    } else if (node.type == ImageBlockKeys.type) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showImageActionMenu(node);
      });
    } else if (node.type == CodeBlockKeys.type) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCodeBlockActionMenu(node);
      });
    } else if (node.type == MathEquationKeys.type) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showMathActionMenu(node);
      });
    } else if (node.type == LinkPreviewBlockKeys.type) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showLinkPreviewActionMenu(node);
      });
    } else if (node.type == MindMapBlockKeys.type) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showMindMapActionMenu(node);
      });
    }
  }

  Future<void> _saveDoc() async {
    if (widget.docId == null || !_hasUnsavedChanges || _isSaving) return;
    _isSaving = true;
    try {
      final content = _editorState.document.toJson();
      final title = _titleController.text.trim();
      final plainText = _editorState.document.root.children
          .map((n) => n.delta?.toPlainText() ?? '')
          .join();

      // 始终发送明文 content，服务端自动处理存储加密
      await _repo.updateDoc(
        widget.docId!,
        title: title.isEmpty ? '未命名文档' : title,
        content: content,
        wordCount: plainText.length,
      );
      _hasUnsavedChanges = false;
    } on Exception catch (_) {}
    _isSaving = false;
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    if (_transactionSub != null) unawaited(_transactionSub!.cancel());
    unawaited(_saveDoc()); // 退出时立即触发保存
    _editorState.selectionNotifier.removeListener(_onSelectionChanged);
    _titleController.dispose();
    _titleFocusNode.dispose();
    _editorState.dispose();
    _editorScrollController.dispose();
    super.dispose();
  }

  Map<String, BlockComponentBuilder> _buildBlockComponentBuilders() {
    final map = {...standardBlockComponentBuilderMap};

    map[ParagraphBlockKeys.type] = ParagraphBlockComponentBuilder(
      configuration: BlockComponentConfiguration(
        placeholderText: (node) => '输入内容...',
      ),
    );

    map[BulletedListBlockKeys.type] = BulletedListBlockComponentBuilder(
      configuration: BlockComponentConfiguration(
        padding: (node) => const EdgeInsets.symmetric(vertical: 2),
      ),
      iconBuilder: (context, node) {
        final level = _getListLevel(node);
        final icons = ['•', '◦', '▪'];
        final icon = icons[level % icons.length];
        final theme = Theme.of(context);
        return Container(
          width: 18,
          height: 24,
          alignment: Alignment.centerLeft,
          child: Text(
            icon,
            style: TextStyle(
              fontSize: 16,
              height: 1.5,
              color: theme.colorScheme.onSurface,
            ),
          ),
        );
      },
    );

    map[NumberedListBlockKeys.type] = NumberedListBlockComponentBuilder(
      configuration: BlockComponentConfiguration(
        padding: (node) => const EdgeInsets.symmetric(vertical: 2),
      ),
      iconBuilder: (context, node, direction) {
        final index = _getNumberedListIndex(node);
        final level = _getListLevel(node);
        String text;
        if (level == 0) {
          text = '$index.';
        } else if (level == 1) {
          text = '${String.fromCharCode(96 + index)}.';
        } else {
          text = '${_toRoman(index)}.';
        }
        final theme = Theme.of(context);
        return Container(
          constraints: const BoxConstraints(minWidth: 18),
          height: 24,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(right: 4),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 16,
              height: 1.5,
              color: theme.colorScheme.onSurface,
            ),
          ),
        );
      },
    );

    map[DividerBlockKeys.type] = DividerBlockComponentBuilder(
      configuration: BlockComponentConfiguration(
        padding: (node) => const EdgeInsets.symmetric(vertical: 8),
      ),
    );

    map[CodeBlockKeys.type] = CodeBlockComponentBuilder(
      configuration: BlockComponentConfiguration(
        padding: (node) => const EdgeInsets.symmetric(vertical: 8),
      ),
    );

    map[MathEquationKeys.type] = MathEquationComponentBuilder(
      configuration: BlockComponentConfiguration(
        padding: (node) => const EdgeInsets.symmetric(vertical: 8),
      ),
    );

    map[LinkPreviewBlockKeys.type] = LinkPreviewBlockComponentBuilder(
      configuration: BlockComponentConfiguration(
        padding: (node) => const EdgeInsets.symmetric(vertical: 8),
      ),
    );

    map[MindMapBlockKeys.type] = MindMapBlockComponentBuilder(
      configuration: BlockComponentConfiguration(
        padding: (node) => const EdgeInsets.symmetric(vertical: 8),
      ),
    );

    return map;
  }

  int _getListLevel(Node node) {
    var level = 0;
    var parent = node.parent;
    while (parent != null) {
      if (parent.type == BulletedListBlockKeys.type ||
          parent.type == NumberedListBlockKeys.type) {
        level++;
      }
      parent = parent.parent;
    }
    return level;
  }

  int _getNumberedListIndex(Node node) {
    var index = 1;
    var previous = node.previous;
    while (previous != null && previous.type == NumberedListBlockKeys.type) {
      index++;
      previous = previous.previous;
    }
    return index;
  }

  String _toRoman(int num) {
    final values = [10, 9, 5, 4, 1];
    final symbols = ['x', 'ix', 'v', 'iv', 'i'];
    final buffer = StringBuffer();
    var n = num;
    for (var i = 0; i < values.length && n > 0; i++) {
      while (n >= values[i]) {
        buffer.write(symbols[i]);
        n -= values[i];
      }
    }
    return buffer.toString();
  }

  void _showBlockActionMenu(Node node) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          '操作',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_up),
                title: const Text('在上方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockAbove(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_down),
                title: const Text('在下方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockBelow(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined),
                title: const Text('复制'),
                onTap: () {
                  Navigator.pop(context);
                  _copyBlock(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('删除', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteBlock(node);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showImageActionMenu(Node node) {
    final currentAlign = node.attributes[ImageBlockKeys.align] as String? ?? 'center';
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          '图片',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const Divider(height: 1),
              // 对齐方式
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    const Text('对齐', style: TextStyle(fontSize: 15)),
                    const Spacer(),
                    _alignButton(context, node, 'left', Icons.format_align_left, currentAlign),
                    const SizedBox(width: 8),
                    _alignButton(context, node, 'center', Icons.format_align_center, currentAlign),
                    const SizedBox(width: 8),
                    _alignButton(context, node, 'right', Icons.format_align_right, currentAlign),
                  ],
                ),
              ),
              const Divider(height: 1),
              // 大小比例
              Builder(
                builder: (context) {
                  final screenWidth = MediaQuery.of(context).size.width;
                  final currentWidth = (node.attributes[ImageBlockKeys.width] as num?)?.toDouble() ?? screenWidth;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        const Text('大小', style: TextStyle(fontSize: 15)),
                        const Spacer(),
                        for (final ratio in [0.25, 0.5, 0.75, 1.0]) ...[
                          if (ratio != 0.25) const SizedBox(width: 8),
                          _sizeButton(context, node, ratio, screenWidth, currentWidth),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_up),
                title: const Text('在上方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockAbove(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_down),
                title: const Text('在下方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockBelow(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('删除', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteBlock(node);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showCodeBlockActionMenu(Node node) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          '代码块',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_up),
                title: const Text('在上方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockAbove(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_down),
                title: const Text('在下方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockBelow(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('删除', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteBlock(node);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _showMathActionMenu(Node node) {
    final formula =
        node.attributes[MathEquationKeys.formula] as String? ?? '';
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Expanded(
                        child: Center(
                          child: Text(
                            '公式',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('编辑公式'),
                  onTap: () {
                    Navigator.pop(context);
                    _editMathFormula(node, formula);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_outlined),
                  title: const Text('复制公式'),
                  onTap: () {
                    Navigator.pop(context);
                    Clipboard.setData(ClipboardData(text: formula));
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(
                        content: Text('已复制'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.keyboard_arrow_up),
                  title: const Text('在上方插入'),
                  onTap: () {
                    Navigator.pop(context);
                    _insertBlockAbove(node);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.keyboard_arrow_down),
                  title: const Text('在下方插入'),
                  onTap: () {
                    Navigator.pop(context);
                    _insertBlockBelow(node);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text('删除', style: TextStyle(color: Colors.red)),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteBlock(node);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLinkPreviewActionMenu(Node node) {
    final url =
        node.attributes[LinkPreviewBlockKeys.url] as String? ?? '';
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          '链接预览',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.copy_outlined),
                title: const Text('复制链接'),
                onTap: () {
                  Navigator.pop(context);
                  Clipboard.setData(ClipboardData(text: url));
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text('已复制'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('修改链接'),
                onTap: () {
                  Navigator.pop(context);
                  _editLinkPreviewUrl(node, url);
                },
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_up),
                title: const Text('在上方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockAbove(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_down),
                title: const Text('在下方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockBelow(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('删除', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteBlock(node);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _editLinkPreviewUrl(Node node, String currentUrl) {
    final controller = TextEditingController(text: currentUrl);
    unawaited(
      showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (sheetContext) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                      const Expanded(
                        child: Center(
                          child: Text(
                            '修改链接',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            Navigator.pop(sheetContext, controller.text),
                        child: const Text('完成'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: '输入 URL',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ).then((result) {
        if (result != null && result.isNotEmpty) {
          final transaction = _editorState.transaction
            ..updateNode(node, {LinkPreviewBlockKeys.url: result});
          unawaited(_editorState.apply(transaction));
        }
      }),
    );
  }

  void _showMindMapActionMenu(Node node) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          '思维导图',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('编辑'),
                onTap: () {
                  Navigator.pop(context);
                  _editorState.updateSelectionWithReason(
                    Selection.collapsed(
                      Position(path: node.path, offset: 0),
                    ),
                    reason: SelectionUpdateReason.uiEvent,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_up),
                title: const Text('在上方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockAbove(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.keyboard_arrow_down),
                title: const Text('在下方插入'),
                onTap: () {
                  Navigator.pop(context);
                  _insertBlockBelow(node);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('删除', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteBlock(node);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _editMathFormula(Node node, String currentFormula) {
    final controller = TextEditingController(text: currentFormula);
    unawaited(
      showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (sheetContext) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SafeArea(
            child: MathFormulaEditor(controller: controller),
          ),
        ),
      ).then((result) {
        if (result != null) {
          final transaction = _editorState.transaction
            ..updateNode(node, {MathEquationKeys.formula: result});
          unawaited(_editorState.apply(transaction));
        }
      }),
    );
  }

  Widget _alignButton(
    BuildContext context,
    Node node,
    String align,
    IconData icon,
    String currentAlign,
  ) {
    final isActive = currentAlign == align;
    return IconButton(
      icon: Icon(icon, color: isActive ? Theme.of(context).colorScheme.primary : null),
      style: IconButton.styleFrom(
        backgroundColor: isActive
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
            : null,
      ),
      onPressed: () {
        // ResizableImage 缺少 didUpdateWidget，需要删除+重建
        final path = node.path;
        final newAttrs = {
          ...node.attributes,
          ImageBlockKeys.align: align,
        };
        final transaction = _editorState.transaction
          ..deleteNode(node)
          ..insertNode(
            path,
            Node(type: ImageBlockKeys.type, attributes: newAttrs),
          );
        unawaited(_editorState.apply(transaction));
        Navigator.pop(context);
      },
    );
  }

  Widget _sizeButton(
    BuildContext context,
    Node node,
    double ratio,
    double screenWidth,
    double currentWidth,
  ) {
    final targetWidth = screenWidth * ratio;
    final isActive = (currentWidth - targetWidth).abs() < 2;
    final label = '${(ratio * 100).toInt()}%';
    return SizedBox(
      height: 36,
      child: TextButton(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          backgroundColor: isActive
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
              : null,
          foregroundColor: isActive
              ? Theme.of(context).colorScheme.primary
              : Colors.grey[700],
          minimumSize: Size.zero,
        ),
        onPressed: () {
          // ResizableImage 缺少 didUpdateWidget，直接 updateNode 不会生效
          // 改为删除旧节点并插入新节点，强制重建
          final path = node.path;
          final newAttrs = {
            ...node.attributes,
            ImageBlockKeys.width: targetWidth,
          };
          final transaction = _editorState.transaction
            ..deleteNode(node)
            ..insertNode(
              path,
              Node(type: ImageBlockKeys.type, attributes: newAttrs),
            );
          unawaited(_editorState.apply(transaction));
          Navigator.pop(context);
        },
        child: Text(label, style: const TextStyle(fontSize: 13)),
      ),
    );
  }

  void _insertBlockAbove(Node node) {
    final transaction = _editorState.transaction;
    final path = node.path;
    if (path.isNotEmpty) {
      transaction.insertNode(path, paragraphNode());
      unawaited(_editorState.apply(transaction));
    }
  }

  void _insertBlockBelow(Node node) {
    final transaction = _editorState.transaction;
    final path = node.path;
    if (path.isNotEmpty) {
      transaction.insertNode(path.next, paragraphNode());
      unawaited(_editorState.apply(transaction));
    }
  }

  void _copyBlock(Node node) {
    final transaction = _editorState.transaction;
    final path = node.path;
    if (path.isNotEmpty) {
      final copiedNode = node.copyWith();
      transaction.insertNode(path.next, copiedNode);
      unawaited(_editorState.apply(transaction));
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已复制'), duration: Duration(seconds: 1)),
      );
    }
  }

  void _deleteBlock(Node node) {
    final transaction = _editorState.transaction..deleteNode(node);
    unawaited(_editorState.apply(transaction));
  }

  EditorStyle _buildEditorStyle() {
    final theme = Theme.of(context);
    return EditorStyle.mobile(
      cursorColor: theme.colorScheme.primary,
      selectionColor: theme.colorScheme.primary.withValues(alpha: 0.3),
      dragHandleColor: theme.colorScheme.primary,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      textStyleConfiguration: TextStyleConfiguration(
        text: TextStyle(
          fontSize: 16,
          color: theme.colorScheme.onSurface,
          height: 1.5,
        ),
      ),
      magnifierSize: const Size(144, 96),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasCover = _coverImagePath != null || _coverColor != null;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _autoSaveTimer?.cancel();
          unawaited(_saveDoc());
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          actions: [
            if (_accessEncrypted)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Icon(Icons.lock, size: 18, color: Colors.orange),
              ),
            if (_storageEncrypted)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(Icons.shield, size: 18, color: Colors.blue[400]),
              ),
            if (!hasCover) ...[
              IconButton(
                icon: const Icon(Icons.image_outlined, size: 22),
                onPressed: _showCoverOptions,
                tooltip: '添加封面',
              ),
              IconButton(
                icon: const Icon(Icons.emoji_emotions_outlined, size: 22),
                onPressed: _showIconPicker,
                tooltip: '添加图标',
              ),
            ],
            IconButton(
              icon: const Icon(Icons.more_horiz),
              onPressed: _showMoreOptions,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomMobileToolbar(
                editorState: _editorState,
                child: MobileFloatingToolbar(
                  editorState: _editorState,
                  editorScrollController: _editorScrollController,
                  floatingToolbarHeight: 32,
                  toolbarBuilder: (context, anchor, closeToolbar) {
                    return AdaptiveTextSelectionToolbar.editable(
                      clipboardStatus: ClipboardStatus.pasteable,
                      onCopy: () {
                        copyCommand.execute(_editorState);
                        closeToolbar();
                      },
                      onCut: () => cutCommand.execute(_editorState),
                      onPaste: () => pasteCommand.execute(_editorState),
                      onSelectAll: () => selectAllCommand.execute(_editorState),
                      onLiveTextInput: null,
                      onLookUp: null,
                      onSearchWeb: null,
                      onShare: null,
                      anchors: TextSelectionToolbarAnchors(
                        primaryAnchor: anchor,
                      ),
                    );
                  },
                  child: AppFlowyEditor(
                    editorStyle: _buildEditorStyle(),
                    editorState: _editorState,
                    editorScrollController: _editorScrollController,
                    blockComponentBuilders: _blockComponentBuilders,
                    characterShortcutEvents: [
                      ...codeBlockCharacterEvents,
                      ...standardCharacterShortcutEvents,
                    ],
                    commandShortcutEvents: [
                      ...codeBlockCommands(),
                      ...standardCommandShortcutEvents,
                    ],
                    header: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: _titleController,
                        focusNode: _titleFocusNode,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                        ),
                        decoration: const InputDecoration(
                          hintText: '未命名页面',
                          hintStyle: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.only(top: 8, bottom: 4),
                        ),
                        maxLines: null,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) {
                          // 按回车跳到编辑器正文
                          _editorState.updateSelectionWithReason(
                            Selection.collapsed(
                              Position(path: [0], offset: 0),
                            ),
                            reason: SelectionUpdateReason.uiEvent,
                          );
                        },
                      ),
                    ),
                    footer: const SizedBox(height: 200),
                  ),
                ),
              ),
      ),
    );
  }

  void _showMoreOptions() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (sheetContext, setSheetState) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.sync),
                  title: const Text('自动保存'),
                  subtitle: Text(
                    _autoSaveEnabled ? '编辑后 3 秒自动保存' : '已关闭，需手动保存',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  value: _autoSaveEnabled,
                  onChanged: (value) {
                    setState(() => _autoSaveEnabled = value);
                    setSheetState(() {});
                    if (value && _hasUnsavedChanges) {
                      _autoSaveTimer?.cancel();
                      _autoSaveTimer = Timer(
                        const Duration(seconds: 1),
                        _saveDoc,
                      );
                    }
                  },
                ),
                SwitchListTile(
                  secondary: Icon(
                    _accessEncrypted ? Icons.lock : Icons.lock_open,
                    color: _accessEncrypted ? Colors.orange : null,
                  ),
                  title: const Text('访问加密'),
                  subtitle: Text(
                    _accessEncrypted ? '需密码才能查看内容' : '未开启',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  value: _accessEncrypted,
                  onChanged: (value) async {
                    if (value) {
                      // 开启访问加密：设置密码
                      if (!sheetContext.mounted) return;
                      Navigator.pop(sheetContext);
                      final password = await _showPasswordDialog(
                        isDecrypt: false,
                      );
                      if (password != null && password.isNotEmpty) {
                        try {
                          await _repo.updateDoc(
                            widget.docId!,
                            accessEncrypted: true,
                            accessPassword: password,
                          );
                          setState(() => _accessEncrypted = true);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(content: Text('已开启访问加密')),
                            );
                          }
                        } on Exception catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              SnackBar(content: Text('操作失败: $e')),
                            );
                          }
                        }
                      }
                    } else {
                      // 关闭访问加密：验证当前密码
                      Navigator.pop(sheetContext);
                      final password = await _showPasswordDialog(
                        isDecrypt: true,
                      );
                      if (password != null && password.isNotEmpty) {
                        try {
                          // 通过 verify-access 验证密码
                          await _repo.verifyDocAccess(
                            widget.docId!,
                            password,
                          );
                          // 验证通过，关闭访问加密
                          await _repo.updateDoc(
                            widget.docId!,
                            accessEncrypted: false,
                          );
                          setState(() => _accessEncrypted = false);
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(content: Text('已关闭访问加密')),
                            );
                          }
                        } on Exception catch (_) {
                          if (mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(content: Text('密码错误')),
                            );
                          }
                        }
                      }
                    }
                  },
                ),
                SwitchListTile(
                  secondary: Icon(
                    Icons.shield,
                    color: _storageEncrypted ? Colors.blue[400] : null,
                  ),
                  title: const Text('存储加密'),
                  subtitle: Text(
                    _storageEncrypted ? '服务端加密存储' : '未开启',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  value: _storageEncrypted,
                  onChanged: (value) async {
                    if (!sheetContext.mounted) return;
                    Navigator.pop(sheetContext);
                    try {
                      await _repo.updateDoc(
                        widget.docId!,
                        storageEncrypted: value,
                      );
                      setState(() => _storageEncrypted = value);
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(value ? '已开启存储加密' : '已关闭存储加密'),
                          ),
                        );
                      }
                    } on Exception catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text('操作失败: $e')),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.save),
                  title: const Text('保存'),
                  onTap: () async {
                    if (!sheetContext.mounted) return;
                    Navigator.pop(sheetContext);
                    await _saveDoc();
                    if (mounted) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('已保存'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share),
                  title: const Text('分享'),
                  onTap: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 显示密码输入对话框
  ///
  /// [isDecrypt] true 表示解密/验证密码，false 表示设置新密码
  Future<String?> _showPasswordDialog({required bool isDecrypt}) {
    final controller = TextEditingController();
    final confirmController = TextEditingController();
    final focusNode = FocusNode();
    var obscure = true;

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        // 确保键盘弹出
        WidgetsBinding.instance.addPostFrameCallback((_) {
          focusNode.requestFocus();
        });
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(isDecrypt ? '输入密码' : '设置加密密码'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  focusNode: focusNode,
                  obscureText: obscure,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: '密码',
                    hintText: isDecrypt ? '输入文档密码' : '设置密码（至少4位）',
                    suffixIcon: IconButton(
                      icon: Icon(
                        obscure ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () =>
                          setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
              if (!isDecrypt) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: confirmController,
                  obscureText: obscure,
                  decoration: const InputDecoration(
                    labelText: '确认密码',
                    hintText: '再次输入密码',
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                final password = controller.text;
                if (password.length < 4) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('密码至少4位')),
                  );
                  return;
                }
                if (!isDecrypt && password != confirmController.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('两次密码不一致')),
                  );
                  return;
                }
                Navigator.pop(context, password);
              },
              child: const Text('确定'),
            ),
          ],
        ),
      );
      },
    );
  }

  void _showCoverOptions() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  '选择封面',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.image),
                title: const Text('从相册选择'),
                onTap: () async {
                  Navigator.pop(context);
                  final picker = ImagePicker();
                  final image = await picker.pickImage(
                    source: ImageSource.gallery,
                  );
                  if (image != null) {
                    setState(() => _coverImagePath = image.path);
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.palette),
                title: const Text('纯色背景'),
                onTap: () {
                  Navigator.pop(context);
                  _showColorPicker();
                },
              ),
              if (_coverImagePath != null || _coverColor != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    '移除封面',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _coverImagePath = null;
                      _coverColor = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showColorPicker() {
    final colors = [
      Colors.blue.shade200,
      Colors.green.shade200,
      Colors.orange.shade200,
      Colors.purple.shade200,
      Colors.pink.shade200,
      Colors.teal.shade200,
    ];

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '选择颜色',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: colors.map((color) {
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        setState(() {
                          _coverColor = color;
                          _coverImagePath = null;
                        });
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showIconPicker() {
    final emojis = [
      '📝',
      '📚',
      '💡',
      '🎯',
      '🚀',
      '⭐',
      '🔥',
      '💪',
      '🎨',
      '🎵',
      '📷',
      '💻',
    ];

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '选择图标',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (_pageIcon != null)
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                          setState(() => _pageIcon = null);
                        },
                        child: const Text(
                          '移除',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: emojis.map((emoji) {
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        setState(() => _pageIcon = emoji);
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
