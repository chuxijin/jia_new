import 'dart:async';
import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';

import 'package:jia/features/study/view/widgets/editor/plugins/plugins.dart';

/// 自定义移动端编辑器工具栏
class CustomMobileToolbar extends StatefulWidget {
  const CustomMobileToolbar({
    required this.editorState,
    required this.child,
    super.key,
    this.toolbarHeight = 48.0,
    this.backgroundColor = Colors.white,
  });

  final EditorState editorState;
  final Widget child;
  final double toolbarHeight;
  final Color backgroundColor;

  // 常量
  static const double _menuMinMargin = 12;
  static const double _menuWidth = 180;

  @override
  State<CustomMobileToolbar> createState() => _CustomMobileToolbarState();
}

class _CustomMobileToolbarState extends State<CustomMobileToolbar> {
  /// 当前展开的菜单索引，null 表示没有展开
  int? _expandedMenuIndex;

  /// 是否显示工具栏（有选区时显示）
  bool _showToolbar = false;

  /// 每个可弹出菜单的图标的 GlobalKey（索引 0~4）
  final List<GlobalKey> _menuIconKeys = List.generate(5, (_) => GlobalKey());

  @override
  void initState() {
    super.initState();
    widget.editorState.selectionNotifier.addListener(_onSelectionChanged);
  }

  @override
  void dispose() {
    widget.editorState.selectionNotifier.removeListener(_onSelectionChanged);
    super.dispose();
  }

  void _onSelectionChanged() {
    final selection = widget.editorState.selection;
    setState(() {
      _showToolbar = selection != null;
      // 选区变化时关闭菜单（点击文档区域、失去焦点等）
      if (_expandedMenuIndex != null) {
        _expandedMenuIndex = null;
      }
    });
  }

  void _toggleMenu(int index) {
    setState(() {
      if (_expandedMenuIndex == index) {
        _expandedMenuIndex = null;
      } else {
        _expandedMenuIndex = index;
      }
    });
  }

  void _closeMenu() {
    setState(() {
      _expandedMenuIndex = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            // 编辑器主体
            Expanded(child: widget.child),

            // 工具栏
            if (_showToolbar) _buildToolbar(),
          ],
        ),

        // 展开的悬浮菜单面板
        if (_expandedMenuIndex != null && _showToolbar)
          Builder(
            builder: (context) {
              // 通过 GlobalKey 获取图标的实际渲染位置
              var iconCenterX = MediaQuery.of(context).size.width / 2;
              final key = _menuIconKeys[_expandedMenuIndex!];
              final renderBox =
                  key.currentContext?.findRenderObject() as RenderBox?;
              if (renderBox != null) {
                final offset = renderBox.localToGlobal(Offset.zero);
                iconCenterX = offset.dx + renderBox.size.width / 2;
              }

              const menuHalfWidth = CustomMobileToolbar._menuWidth / 2;
              final screenWidth = MediaQuery.of(context).size.width;

              return Positioned(
                left: (iconCenterX - menuHalfWidth).clamp(
                  CustomMobileToolbar._menuMinMargin,
                  screenWidth -
                      CustomMobileToolbar._menuWidth -
                      CustomMobileToolbar._menuMinMargin,
                ),
                bottom:
                    widget.toolbarHeight +
                    12 +
                    MediaQuery.of(context).viewInsets.bottom,
                child: _buildExpandedMenu(_expandedMenuIndex!),
              );
            },
          ),
      ],
    );
  }

  /// 构建工具栏
  Widget _buildToolbar() {
    return Container(
      height: widget.toolbarHeight,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        border: Border(
          top: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              children: [
                // 撤销按钮
                _ToolbarIconButton(
                  icon: Icons.undo,
                  tooltip: '撤销',
                  onPressed: () => undoCommand.execute(widget.editorState),
                ),
                // 重做按钮
                _ToolbarIconButton(
                  icon: Icons.redo,
                  tooltip: '重做',
                  onPressed: () => redoCommand.execute(widget.editorState),
                ),
                // 分隔
                const SizedBox(width: 4),
                // 附件按钮 (弹出媒体菜单)
                _ToolbarIconButton(
                  key: _menuIconKeys[0],
                  icon: Icons.attach_file,
                  tooltip: '附件',
                  isSelected: _expandedMenuIndex == 0,
                  onPressed: () => _toggleMenu(0),
                ),
                // 文字样式按钮
                _ToolbarIconButton(
                  key: _menuIconKeys[1],
                  icon: Icons.title,
                  tooltip: '文字样式',
                  isSelected: _expandedMenuIndex == 1,
                  onPressed: () => _toggleMenu(1),
                ),
                // 列表菜单
                _ToolbarIconButton(
                  key: _menuIconKeys[2],
                  icon: Icons.format_list_numbered,
                  tooltip: '列表',
                  isSelected: _expandedMenuIndex == 2,
                  onPressed: () => _toggleMenu(2),
                ),
                // 分隔线按钮（直接插入）
                _ToolbarIconButton(
                  icon: Icons.horizontal_rule,
                  tooltip: '分隔线',
                  onPressed: () {
                    _closeMenu();
                    final selection = widget.editorState.selection;
                    if (selection == null) return;
                    final transaction = widget.editorState.transaction
                      ..insertNode(
                        selection.end.path.next,
                        dividerNode(),
                      );
                    unawaited(widget.editorState.apply(transaction));
                  },
                ),
                // 对齐按钮
                _ToolbarIconButton(
                  key: _menuIconKeys[3],
                  icon: Icons.format_align_left,
                  tooltip: '对齐',
                  isSelected: _expandedMenuIndex == 3,
                  onPressed: () => _toggleMenu(3),
                ),
                // 链接按钮
                _ToolbarIconButton(
                  key: _menuIconKeys[4],
                  icon: Icons.link,
                  tooltip: '链接',
                  isSelected: _expandedMenuIndex == 4,
                  onPressed: () => _toggleMenu(4),
                ),
                // MD 按钮
                _ToolbarTextButton(
                  label: 'MD',
                  tooltip: 'Markdown',
                  onPressed: _showMarkdownHelp,
                ),
              ],
            ),
          ),
          // 关闭键盘按钮
          _ToolbarIconButton(
            icon: Icons.keyboard_arrow_down,
            tooltip: '关闭',
            onPressed: () {
              _closeMenu();
              widget.editorState.selection = null;
              FocusScope.of(context).unfocus();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  /// 构建展开的菜单
  Widget _buildExpandedMenu(int index) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width - 24,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(8),
      child: IntrinsicWidth(
        child: switch (index) {
          0 => _MediaMenu(
            editorState: widget.editorState,
            onClose: _closeMenu,
          ),
          1 => _TextStyleMenu(
            editorState: widget.editorState,
            onClose: _closeMenu,
          ),
          2 => _ListMenu(
            editorState: widget.editorState,
            onClose: _closeMenu,
          ),
          3 => _AlignmentMenu(
            editorState: widget.editorState,
            onClose: _closeMenu,
          ),
          4 => _LinkMenu(
            editorState: widget.editorState,
            onClose: _closeMenu,
            onShowLinkDialog: _showLinkInputDialog,
            onShowLinkPreviewDialog: _showLinkPreviewInputDialog,
          ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }

  // ========== 功能方法 ==========

  /// 显示链接输入对话框
  void _showLinkInputDialog() {
    final textController = TextEditingController();
    final urlController = TextEditingController();

    // 在对话框打开前捕获选区（对话框会夺走焦点导致选区丢失）
    final savedSelection = widget.editorState.selection;
    if (savedSelection != null && !savedSelection.isCollapsed) {
      final text = widget.editorState.getTextInSelection(savedSelection);
      textController.text = text.join();
    }

    _closeMenu();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('插入链接'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: textController,
                decoration: const InputDecoration(
                  labelText: '链接文本',
                  hintText: '显示的文字',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlController,
                decoration: const InputDecoration(
                  labelText: '链接地址',
                  hintText: 'https://',
                ),
                keyboardType: TextInputType.url,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _insertLink(
                  textController.text,
                  urlController.text,
                  savedSelection,
                );
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }

  /// 插入链接
  void _insertLink(String text, String url, Selection? savedSelection) {
    if (url.isEmpty) return;

    final selection = savedSelection ?? widget.editorState.selection;
    if (selection == null) return;

    final transaction = widget.editorState.transaction;

    if (selection.isCollapsed) {
      // 没有选中文本，插入新的链接文本
      final linkText = text.isEmpty ? url : text;
      final node = widget.editorState.getNodeAtPath(selection.start.path);
      if (node == null) return;
      transaction.insertText(
        node,
        selection.start.offset,
        linkText,
        attributes: {AppFlowyRichTextKeys.href: url},
      );
    } else {
      // 有选中文本，给选中文本添加链接
      transaction.formatText(
        widget.editorState.getNodeAtPath(selection.start.path)!,
        selection.start.offset,
        selection.end.offset - selection.start.offset,
        {AppFlowyRichTextKeys.href: url},
      );
    }

    unawaited(widget.editorState.apply(transaction));
  }

  /// 显示链接预览 URL 输入对话框
  void _showLinkPreviewInputDialog() {
    final savedSelection = widget.editorState.selection;
    _closeMenu();

    final controller = TextEditingController();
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
                            '插入链接预览',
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
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: '输入 URL，如 https://...',
                    ),
                    onSubmitted: (value) =>
                        Navigator.pop(sheetContext, value),
                  ),
                ),
              ],
            ),
          ),
        ),
      ).then((url) {
        if (url != null && url.isNotEmpty) {
          final selection = savedSelection ?? widget.editorState.selection;
          if (selection == null) return;
          final transaction = widget.editorState.transaction
            ..insertNode(
              selection.end.path.next,
              linkPreviewNode(url: url),
            )
            ..insertNode(selection.end.path.next.next, paragraphNode());
          unawaited(widget.editorState.apply(transaction));
        }
      }),
    );
  }

  /// 显示 Markdown 帮助
  void _showMarkdownHelp() {
    _closeMenu();
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Markdown 快捷语法',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildMarkdownHint('# 标题1', '一级标题'),
                _buildMarkdownHint('## 标题2', '二级标题'),
                _buildMarkdownHint('- 列表项', '无序列表'),
                _buildMarkdownHint('1. 列表项', '有序列表'),
                _buildMarkdownHint('[ ] 待办', '待办事项'),
                _buildMarkdownHint('> 引用', '引用块'),
                _buildMarkdownHint('---', '分隔线'),
                _buildMarkdownHint('**粗体**', '粗体文字'),
                _buildMarkdownHint('*斜体*', '斜体文字'),
                const SizedBox(height: 8),
                const Text(
                  '在行首输入以上语法后按空格即可触发',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMarkdownHint(String syntax, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 100,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              syntax,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Text(desc, style: TextStyle(color: Colors.grey.shade700)),
        ],
      ),
    );
  }
}

// ========== 通用菜单项组件 ==========

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: Colors.grey.shade700),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }
}

// ========== 工具栏按钮 ==========

class _ToolbarIconButton extends StatelessWidget {
  const _ToolbarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
    this.isSelected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 22),
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      style: IconButton.styleFrom(
        foregroundColor: isSelected ? Colors.blue : Colors.grey.shade600,
        padding: const EdgeInsets.all(6),
      ),
    );
  }
}

class _ToolbarTextButton extends StatelessWidget {
  const _ToolbarTextButton({
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            alignment: Alignment.center,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ========== 链接菜单 ==========

class _LinkMenu extends StatelessWidget {
  const _LinkMenu({
    required this.editorState,
    required this.onClose,
    required this.onShowLinkDialog,
    required this.onShowLinkPreviewDialog,
  });

  final EditorState editorState;
  final VoidCallback onClose;
  final VoidCallback onShowLinkDialog;
  final VoidCallback onShowLinkPreviewDialog;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MenuItem(
          icon: Icons.link,
          label: '网页链接',
          onPressed: onShowLinkDialog,
        ),
        _MenuItem(
          icon: Icons.preview_outlined,
          label: '链接预览',
          onPressed: onShowLinkPreviewDialog,
        ),
        const Divider(height: 16),
        _MenuItem(
          icon: Icons.access_time_outlined,
          label: '插入时间戳',
          onPressed: () {
            _insertTimestamp();
            onClose();
          },
        ),
        _MenuItem(
          icon: Icons.today_outlined,
          label: '插入日期',
          onPressed: () {
            _insertDate();
            onClose();
          },
        ),
      ],
    );
  }

  void _insertTimestamp() {
    final selection = editorState.selection;
    if (selection == null) return;

    final node = editorState.getNodeAtPath(selection.start.path);
    if (node == null) return;

    final now = DateTime.now();
    final timestamp = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);

    final transaction = editorState.transaction
      ..insertText(
        node,
        selection.start.offset,
        timestamp,
      );
    unawaited(editorState.apply(transaction));
  }

  void _insertDate() {
    final selection = editorState.selection;
    if (selection == null) return;

    final node = editorState.getNodeAtPath(selection.start.path);
    if (node == null) return;

    final now = DateTime.now();
    final date = DateFormat('yyyy年MM月dd日').format(now);

    final transaction = editorState.transaction
      ..insertText(
        node,
        selection.start.offset,
        date,
      );
    unawaited(editorState.apply(transaction));
  }
}

// ========== 媒体菜单 ==========

class _MediaMenu extends StatelessWidget {
  const _MediaMenu({
    required this.editorState,
    required this.onClose,
  });

  final EditorState editorState;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MenuItem(
          icon: Icons.image_outlined,
          label: '从相册选择',
          onPressed: () => _pickAndUploadImage(context, ImageSource.gallery),
        ),
        _MenuItem(
          icon: Icons.camera_alt_outlined,
          label: '拍照',
          onPressed: () => _pickAndUploadImage(context, ImageSource.camera),
        ),
      ],
    );
  }

  Future<void> _pickAndUploadImage(
    BuildContext context,
    ImageSource source,
  ) async {
    // 在关闭菜单前捕获选区和 ScaffoldMessenger（关闭后 context 不再 mounted）
    final savedSelection = editorState.selection;
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    onClose();

    final picker = ImagePicker();
    final image = await picker.pickImage(source: source);
    if (image == null) return;

    final selection = savedSelection ?? editorState.selection;
    if (selection == null) return;

    scaffoldMessenger.showSnackBar(
      const SnackBar(
        content: Text('正在上传图片...'),
        duration: Duration(seconds: 30),
      ),
    );

    try {
      final url = await _uploadImage(File(image.path));
      scaffoldMessenger.hideCurrentSnackBar();

      // 插入图片节点 + 后续空段落
      final imagePath = selection.end.path.next;
      final paragraphPath = imagePath.next;
      final transaction = editorState.transaction
        ..insertNode(imagePath, imageNode(url: url))
        ..insertNode(paragraphPath, paragraphNode())
        ..afterSelection = Selection.collapsed(
          Position(path: paragraphPath, offset: 0),
        );
      await editorState.apply(transaction);
    } on Exception catch (e) {
      scaffoldMessenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('图片上传失败: $e')),
        );
    }
  }

  /// 上传图片到服务器，返回完整 URL
  Future<String> _uploadImage(File file) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
    });

    final response = await ApiClient().post<Map<String, dynamic>>(
      '${ApiEndpoints.fileUpload}?folder=jia/doc',
      data: formData,
    );

    final data = response.data;
    if (data == null) throw Exception('上传失败: 返回数据为空');

    if (data['code'] == 200 && data['data'] != null) {
      final resultData = data['data'];
      if (resultData is Map<String, dynamic>) {
        final fullUrl = resultData['url'] as String?;
        if (fullUrl != null) {
          if (fullUrl.startsWith('http')) return fullUrl;
          return '${ApiEndpoints.baseUrl}$fullUrl';
        }
      }
    }
    throw Exception(data['msg'] ?? '上传失败');
  }
}

// ========== 列表菜单 ==========

class _ListMenu extends StatelessWidget {
  const _ListMenu({
    required this.editorState,
    required this.onClose,
  });

  final EditorState editorState;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MenuItem(
          icon: Icons.checklist,
          label: '待办清单',
          onPressed: () {
            _toggleBlock(TodoListBlockKeys.type);
            onClose();
          },
        ),
        _MenuItem(
          icon: Icons.format_list_numbered,
          label: '有序列表',
          onPressed: () {
            _toggleBlock(NumberedListBlockKeys.type);
            onClose();
          },
        ),
        _MenuItem(
          icon: Icons.format_list_bulleted,
          label: '无序列表',
          onPressed: () {
            _toggleBlock(BulletedListBlockKeys.type);
            onClose();
          },
        ),
        _MenuItem(
          icon: Icons.format_quote,
          label: '引用',
          onPressed: () {
            _toggleBlock(QuoteBlockKeys.type);
            onClose();
          },
        ),
        const Divider(height: 16),
        _MenuItem(
          icon: Icons.code,
          label: '代码块',
          onPressed: () {
            final selection = editorState.selection;
            onClose();
            if (selection == null) return;
            final transaction = editorState.transaction
              ..insertNode(selection.end.path.next, codeBlockNode())
              ..insertNode(selection.end.path.next.next, paragraphNode());
            unawaited(editorState.apply(transaction));
          },
        ),
        _MenuItem(
          icon: Icons.functions,
          label: '公式',
          onPressed: () {
            final selection = editorState.selection;
            onClose();
            if (selection == null) return;
            final transaction = editorState.transaction
              ..insertNode(selection.end.path.next, mathEquationNode())
              ..insertNode(selection.end.path.next.next, paragraphNode());
            unawaited(editorState.apply(transaction));
          },
        ),
        _MenuItem(
          icon: Icons.account_tree_outlined,
          label: '思维导图',
          onPressed: () {
            final selection = editorState.selection;
            onClose();
            if (selection == null) return;
            final transaction = editorState.transaction
              ..insertNode(selection.end.path.next, mindMapNode())
              ..insertNode(selection.end.path.next.next, paragraphNode());
            unawaited(editorState.apply(transaction));
          },
        ),
      ],
    );
  }

  void _toggleBlock(String type) {
    final selection = editorState.selection;
    if (selection == null) return;

    unawaited(
      editorState.formatNode(
        selection,
        (node) => node.copyWith(type: type),
      ),
    );
  }

}

// ========== 文字样式菜单 ==========

class _TextStyleMenu extends StatefulWidget {
  const _TextStyleMenu({
    required this.editorState,
    required this.onClose,
  });

  final EditorState editorState;
  final VoidCallback onClose;

  @override
  State<_TextStyleMenu> createState() => _TextStyleMenuState();
}

class _TextStyleMenuState extends State<_TextStyleMenu> {
  bool _showBackgroundColor = false;

  /// 获取当前选中文字的颜色
  Color? _getCurrentTextColor() {
    try {
      final selection = widget.editorState.selection;
      if (selection == null) return null;

      final node = widget.editorState.getNodeAtPath(selection.start.path);
      if (node == null || node.delta == null || node.delta!.isEmpty) {
        return Colors.black;
      }

      // 获取选区起始位置的属性
      final delta = node.delta!;
      if (selection.start.offset >= delta.length) return Colors.black;

      final slice = delta.slice(
        selection.start.offset,
        selection.start.offset + 1,
      );
      if (slice.isEmpty) return Colors.black;

      final attributes = slice.first.attributes;
      if (attributes == null) return Colors.black;

      final colorHex = attributes[AppFlowyRichTextKeys.textColor] as String?;
      if (colorHex == null) return Colors.black;

      return _hexToColor(colorHex) ?? Colors.black;
    } on Exception catch (_) {
      return Colors.black;
    }
  }

  /// 获取当前选中文字的背景色
  Color? _getCurrentBackgroundColor() {
    try {
      final selection = widget.editorState.selection;
      if (selection == null) return null;

      final node = widget.editorState.getNodeAtPath(selection.start.path);
      if (node == null || node.delta == null || node.delta!.isEmpty) {
        return Colors.transparent;
      }

      final delta = node.delta!;
      if (selection.start.offset >= delta.length) return Colors.transparent;

      final slice = delta.slice(
        selection.start.offset,
        selection.start.offset + 1,
      );
      if (slice.isEmpty) return Colors.transparent;

      final attributes = slice.first.attributes;
      if (attributes == null) return Colors.transparent;

      final colorHex =
          attributes[AppFlowyRichTextKeys.backgroundColor] as String?;
      if (colorHex == null) return Colors.transparent;

      return _hexToColor(colorHex) ?? Colors.transparent;
    } on Exception catch (_) {
      return Colors.transparent;
    }
  }

  Color? _hexToColor(String hex) {
    try {
      final hexColor = hex.replaceFirst('#', '');
      return Color(int.parse('FF$hexColor', radix: 16));
    } on Exception catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTextColor = _getCurrentTextColor();
    final currentBgColor = _getCurrentBackgroundColor();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. 格式化按钮区域 (B, I, U, S, 填充)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SizedBox(
            width: 148,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StyleSubButton(
                  icon: Icons.format_bold,
                  tooltip: '粗体',
                  onPressed: () => _toggleAttribute('bold'),
                ),
                _StyleSubButton(
                  icon: Icons.format_italic,
                  tooltip: '斜体',
                  onPressed: () => _toggleAttribute('italic'),
                ),
                _StyleSubButton(
                  icon: Icons.format_underline,
                  tooltip: '下划线',
                  onPressed: () => _toggleAttribute('underline'),
                ),
                _StyleSubButton(
                  icon: Icons.format_strikethrough,
                  tooltip: '删除线',
                  onPressed: () => _toggleAttribute('strikethrough'),
                ),
                _StyleSubButton(
                  icon: Icons.format_color_fill,
                  tooltip: '背景填充',
                  isSelected: _showBackgroundColor,
                  onPressed: () {
                    setState(() {
                      _showBackgroundColor = !_showBackgroundColor;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),

        // 2. 标题切换区域
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: 148,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HeadingToggle(
                  level: 0,
                  label: '正文',
                  onPressed: _convertToParagraph,
                ),
                _HeadingToggle(
                  level: 3,
                  label: '标题3',
                  onPressed: () => _convertToHeading(3),
                ),
                _HeadingToggle(
                  level: 2,
                  label: '标题2',
                  onPressed: () => _convertToHeading(2),
                ),
                _HeadingToggle(
                  level: 1,
                  label: '标题1',
                  onPressed: () => _convertToHeading(1),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),

        // 3. 字体大小区域
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: 220,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _FontSizeToggle(
                  label: '小',
                  fontSize: 12,
                  onPressed: () => _setFontSize(12),
                ),
                _FontSizeToggle(
                  label: '标准',
                  fontSize: 16,
                  onPressed: () => _setFontSize(null),
                ),
                _FontSizeToggle(
                  label: '大',
                  fontSize: 20,
                  onPressed: () => _setFontSize(20),
                ),
                _FontSizeToggle(
                  label: '特大',
                  fontSize: 24,
                  onPressed: () => _setFontSize(24),
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),

        // 3. 文字颜色区域
        const Padding(
          padding: EdgeInsets.only(top: 8, bottom: 6, left: 4),
          child: Text(
            '文字颜色',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ),
        _TextColorGrid(
          selectedColor: currentTextColor,
          onColorSelected: _setTextColor,
        ),

        // 4. 填充颜色区域（点击填充按钮后显示）
        if (_showBackgroundColor) ...[
          const SizedBox(height: 8),
          const Divider(height: 1),
          const Padding(
            padding: EdgeInsets.only(top: 8, bottom: 6, left: 4),
            child: Text(
              '填充颜色',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
          _BackgroundColorGrid(
            selectedColor: currentBgColor,
            onColorSelected: _setBackgroundColor,
          ),
        ],
      ],
    );
  }

  void _toggleAttribute(String attribute) {
    final selection = widget.editorState.selection;
    if (selection == null) return;
    unawaited(widget.editorState.toggleAttribute(attribute));
  }

  void _convertToHeading(int level) {
    final selection = widget.editorState.selection;
    if (selection == null) return;

    final node = widget.editorState.getNodeAtPath(selection.start.path);
    if (node == null) return;

    // 创建新的标题节点，保留原有内容
    final newNode = headingNode(
      level: level,
      delta: node.delta,
    );

    final transaction = widget.editorState.transaction
      ..insertNode(node.path, newNode)
      ..deleteNode(node)
      ..afterSelection = Selection.collapsed(
        Position(path: node.path, offset: selection.start.offset),
      );
    unawaited(widget.editorState.apply(transaction));
  }

  void _convertToParagraph() {
    final selection = widget.editorState.selection;
    if (selection == null) return;

    final node = widget.editorState.getNodeAtPath(selection.start.path);
    if (node == null) return;

    // 创建新的段落节点，保留原有内容
    final newNode = paragraphNode(
      delta: node.delta,
    );

    final transaction = widget.editorState.transaction
      ..insertNode(node.path, newNode)
      ..deleteNode(node)
      ..afterSelection = Selection.collapsed(
        Position(path: node.path, offset: selection.start.offset),
      );
    unawaited(widget.editorState.apply(transaction));
  }

  void _setFontSize(double? size) {
    final selection = widget.editorState.selection;
    if (selection == null) return;

    unawaited(
      widget.editorState.formatDelta(selection, {
        AppFlowyRichTextKeys.fontSize: size,
      }),
    );
  }

  void _setTextColor(Color color) {
    final selection = widget.editorState.selection;
    if (selection == null) return;

    final hex =
        '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    unawaited(
      widget.editorState.formatDelta(selection, {
        AppFlowyRichTextKeys.textColor: hex,
      }),
    );
  }

  void _setBackgroundColor(Color color) {
    final selection = widget.editorState.selection;
    if (selection == null) return;

    String? hex;
    if (color != Colors.transparent) {
      hex =
          '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    }
    unawaited(
      widget.editorState.formatDelta(selection, {
        AppFlowyRichTextKeys.backgroundColor: hex,
      }),
    );
  }
}

class _StyleSubButton extends StatelessWidget {
  const _StyleSubButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isSelected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? Colors.blue.shade50 : null,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(
            icon,
            size: 20,
            color: isSelected ? Colors.blue : Colors.black,
          ),
        ),
      ),
    );
  }
}

class _HeadingToggle extends StatelessWidget {
  const _HeadingToggle({
    required this.level,
    required this.label,
    required this.onPressed,
  });

  final int level;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 34,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              level == 0 ? 'P' : 'H$level',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FontSizeToggle extends StatelessWidget {
  const _FontSizeToggle({
    required this.label,
    required this.fontSize,
    required this.onPressed,
  });

  final String label;
  final double fontSize;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 48,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'A',
              style: TextStyle(
                fontSize: fontSize.clamp(12, 20),
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextColorGrid extends StatelessWidget {
  const _TextColorGrid({
    required this.onColorSelected,
    this.selectedColor,
  });

  final void Function(Color) onColorSelected;
  final Color? selectedColor;

  static const List<Color> _colors = [
    // Row 1
    Colors.black,
    Colors.grey,
    Color(0xFFE0E0E0),
    Color(0xFF8B8B4B),
    Colors.brown,
    Colors.purple,
    // Row 2
    Colors.red,
    Colors.orange,
    Colors.pink,
    Colors.green,
    Colors.lightGreen,
    Colors.cyan,
    // Row 3
    Colors.blue,
    Colors.indigo,
    Colors.lightBlue,
    Colors.amber,
    Colors.yellow,
    Color(0xFFFFEB3B),
  ];

  bool _isColorSelected(Color color) {
    if (selectedColor == null) return color == Colors.black;
    // 比较颜色值（忽略透明度差异）
    return (color.toARGB32() & 0x00FFFFFF) ==
        (selectedColor!.toARGB32() & 0x00FFFFFF);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: SizedBox(
        width: 148,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _colors.map((color) {
            final isSelected = _isColorSelected(color);
            return GestureDetector(
              onTap: () => onColorSelected(color),
              child: Semantics(
                label: '颜色选择',
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.blue : Colors.grey.shade300,
                      width: isSelected ? 2 : 0.5,
                    ),
                  ),
                  child: isSelected
                      ? const Center(
                          child: Icon(
                            Icons.check,
                            size: 12,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _BackgroundColorGrid extends StatelessWidget {
  const _BackgroundColorGrid({
    required this.onColorSelected,
    this.selectedColor,
  });

  final void Function(Color) onColorSelected;
  final Color? selectedColor;

  static const List<Color> _colors = [
    // Row 1 - 无背景 + 浅色
    Colors.transparent,
    Color(0xFFFFE0E0),
    Color(0xFFFFECB3),
    Color(0xFFE8F5E9),
    Color(0xFFE3F2FD),
    Color(0xFFF3E5F5),
    // Row 2 - 中等浅色
    Color(0xFFFFCDD2),
    Color(0xFFFFE0B2),
    Color(0xFFFFF9C4),
    Color(0xFFC8E6C9),
    Color(0xFFBBDEFB),
    Color(0xFFE1BEE7),
    // Row 3 - 稍深一点
    Color(0xFFEF9A9A),
    Color(0xFFFFCC80),
    Color(0xFFFFF59D),
    Color(0xFFA5D6A7),
    Color(0xFF90CAF9),
    Color(0xFFCE93D8),
  ];

  bool _isColorSelected(Color color) {
    if (selectedColor == null || selectedColor == Colors.transparent) {
      return color == Colors.transparent;
    }
    return (color.toARGB32() & 0x00FFFFFF) ==
        (selectedColor!.toARGB32() & 0x00FFFFFF);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: SizedBox(
        width: 148,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _colors.map((color) {
            final isTransparent = color == Colors.transparent;
            final isSelected = _isColorSelected(color);
            return GestureDetector(
              onTap: () => onColorSelected(color),
              child: Semantics(
                label: '背景颜色选择',
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: isTransparent ? Colors.white : color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.blue : Colors.grey.shade300,
                      width: isSelected ? 2 : 0.5,
                    ),
                  ),
                  child: isTransparent
                      ? Icon(
                          isSelected ? Icons.check : Icons.format_color_reset,
                          size: 12,
                          color: isSelected
                              ? Colors.blue
                              : Colors.grey.shade400,
                        )
                      : isSelected
                      ? const Center(
                          child: Icon(
                            Icons.check,
                            size: 12,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ========== 对齐菜单 ==========

class _AlignmentMenu extends StatelessWidget {
  const _AlignmentMenu({
    required this.editorState,
    required this.onClose,
  });

  final EditorState editorState;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MenuItem(
          icon: Icons.format_align_left,
          label: '左对齐',
          onPressed: () {
            _setAlignment('left');
            onClose();
          },
        ),
        _MenuItem(
          icon: Icons.format_align_center,
          label: '居中对齐',
          onPressed: () {
            _setAlignment('center');
            onClose();
          },
        ),
        _MenuItem(
          icon: Icons.format_align_right,
          label: '右对齐',
          onPressed: () {
            _setAlignment('right');
            onClose();
          },
        ),
        const Divider(height: 16),
        _MenuItem(
          icon: Icons.format_indent_increase,
          label: '增加缩进',
          onPressed: () {
            _increaseIndent();
            onClose();
          },
        ),
        _MenuItem(
          icon: Icons.format_indent_decrease,
          label: '减少缩进',
          onPressed: () {
            _decreaseIndent();
            onClose();
          },
        ),
        const Divider(height: 16),
        _MenuItem(
          icon: Icons.keyboard_tab,
          label: '行缩进',
          onPressed: () {
            _increaseLineIndent();
            onClose();
          },
        ),
        _MenuItem(
          icon: Icons.keyboard_tab,
          label: '行减少缩进',
          onPressed: () {
            _decreaseLineIndent();
            onClose();
          },
        ),
      ],
    );
  }

  void _setAlignment(String align) {
    final selection = editorState.selection;
    if (selection == null) return;

    final nodes = editorState.getNodesInSelection(selection);
    if (nodes.isEmpty) return;

    final transaction = editorState.transaction;

    for (final node in nodes) {
      transaction.updateNode(node, {
        blockComponentAlign: align,
      });
    }

    unawaited(editorState.apply(transaction));
  }

  void _increaseIndent() {
    final selection = editorState.selection;
    if (selection == null) return;

    // 使用 appflowy_editor 的缩进命令
    indentCommand.execute(editorState);
  }

  void _decreaseIndent() {
    final selection = editorState.selection;
    if (selection == null) return;

    // 使用 appflowy_editor 的取消缩进命令
    outdentCommand.execute(editorState);
  }

  void _increaseLineIndent() {
    final selection = editorState.selection;
    if (selection == null) return;
    final node = editorState.getNodeAtPath(selection.start.path);
    if (node == null || node.delta == null) return;
    final transaction = editorState.transaction;
    transaction.insertText(node, 0, '    ');
    unawaited(editorState.apply(transaction));
  }

  void _decreaseLineIndent() {
    final selection = editorState.selection;
    if (selection == null) return;
    final node = editorState.getNodeAtPath(selection.start.path);
    if (node == null || node.delta == null) return;
    final text = node.delta!.toPlainText();
    final spaces = text.length - text.trimLeft().length;
    if (spaces == 0) return;
    final removeCount = spaces >= 4 ? 4 : spaces;
    final transaction = editorState.transaction;
    transaction.deleteText(node, 0, removeCount);
    unawaited(editorState.apply(transaction));
  }
}
