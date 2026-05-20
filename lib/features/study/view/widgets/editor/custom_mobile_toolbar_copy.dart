import 'dart:async';
import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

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

  @override
  State<CustomMobileToolbar> createState() => _CustomMobileToolbarState();
}

class _CustomMobileToolbarState extends State<CustomMobileToolbar> {
  /// 当前展开的菜单索引，null 表示没有展开
  int? _expandedMenuIndex;

  /// 是否显示工具栏（有选区时显示）
  bool _showToolbar = false;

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
      // 只有当失去选区时才关闭菜单，选区内部移动不强制关闭
      if (selection == null && _expandedMenuIndex != null) {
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
              // 计算弹出位置
              // 每个图标大概占 48-52px。工具栏左侧 padding 8px。
              // 附件(0),文字(1),有序(2),无序(3),分隔线(4),对齐(5),链接(6),MD(7)
              // 根据点击的 index 估算中心点
              final iconCenterX = 8.0 + _expandedMenuIndex! * 50.0 + 25.0;

              return Positioned(
                left: (iconCenterX - 80).clamp(
                  12.0,
                  MediaQuery.of(context).size.width - 180.0,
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
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                // 附件按钮 (弹出媒体菜单)
                _ToolbarIconButton(
                  icon: Icons.attach_file,
                  tooltip: '附件',
                  isSelected: _expandedMenuIndex == 0,
                  onPressed: () => _toggleMenu(0),
                ),
                // 文字样式按钮
                _ToolbarIconButton(
                  icon: Icons.title,
                  tooltip: '文字样式',
                  isSelected: _expandedMenuIndex == 1,
                  onPressed: () => _toggleMenu(1),
                ),
                // 有序列表 (弹出列表菜单)
                _ToolbarIconButton(
                  icon: Icons.format_list_numbered,
                  tooltip: '列表',
                  isSelected: _expandedMenuIndex == 2,
                  onPressed: () => _toggleMenu(2),
                ),
                // 分隔线按钮 (弹出分隔线菜单)
                _ToolbarIconButton(
                  icon: Icons.drag_handle, // 使用更符合分隔线意识的图标
                  tooltip: '分隔线',
                  isSelected: _expandedMenuIndex == 3,
                  onPressed: () => _toggleMenu(3),
                ),
                // 对齐按钮
                _ToolbarIconButton(
                  icon: Icons.format_align_left,
                  tooltip: '对齐',
                  isSelected: _expandedMenuIndex == 4,
                  onPressed: () => _toggleMenu(4),
                ),
                // 链接按钮 (弹出链接菜单)
                _ToolbarIconButton(
                  icon: Icons.link,
                  tooltip: '链接',
                  isSelected: _expandedMenuIndex == 5,
                  onPressed: () => _toggleMenu(5),
                ),
                // MD 按钮
                _ToolbarTextButton(
                  label: 'MD',
                  tooltip: 'Markdown',
                  onPressed: () {},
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
        // 给卡片一个最大宽度限制，防止自适应布局在某些容器中推导失败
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
          3 => _DividerMenu(
            onClose: _closeMenu,
          ),
          4 => _AlignmentMenu(
            editorState: widget.editorState,
            onClose: _closeMenu,
          ),
          5 => _LinkMenu(
            onInsertLink: _insertLink,
            onClose: _closeMenu,
          ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }

  // ========== 直接操作方法 ==========

  void _insertLink() {
    // TODO(User): 显示链接输入对话框
    _closeMenu();
  }
}

// ========== 工具栏图标按钮 ==========

class _ToolbarIconButton extends StatelessWidget {
  const _ToolbarIconButton({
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: IconButton(
        icon: Icon(icon, size: 22),
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          foregroundColor: isSelected ? Colors.blue : Colors.grey.shade600,
          padding: const EdgeInsets.all(8),
        ),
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
    required this.onInsertLink,
    required this.onClose,
  });

  final VoidCallback onInsertLink;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LinkMenuItem(
          icon: Icons.hub_outlined,
          label: '网页链接',
          onPressed: () {
            onInsertLink();
            onClose();
          },
        ),
        _LinkMenuItem(
          icon: Icons.link,
          label: '关联任务',
          onPressed: onClose,
        ),
        _LinkMenuItem(
          icon: Icons.access_time_outlined,
          label: '时间戳',
          onPressed: onClose,
        ),
      ],
    );
  }
}

class _LinkMenuItem extends StatelessWidget {
  const _LinkMenuItem({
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

// ========== 媒体菜单 ==========

class _MediaMenu extends StatelessWidget {
  const _MediaMenu({
    required this.onClose,
  });

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MediaMenuItem(
          icon: Icons.image_outlined,
          label: '图片',
          onPressed: onClose,
        ),
        _MediaMenuItem(
          icon: Icons.camera_alt_outlined,
          label: '拍照',
          onPressed: onClose,
        ),
        _MediaMenuItem(
          icon: Icons.movie_outlined,
          label: '视频',
          onPressed: onClose,
        ),
        _MediaMenuItem(
          icon: Icons.add_box_outlined,
          label: '其他',
          onPressed: onClose,
        ),
      ],
    );
  }
}

class _MediaMenuItem extends StatelessWidget {
  const _MediaMenuItem({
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

// ========== 分隔线菜单 ==========

class _DividerMenu extends StatelessWidget {
  const _DividerMenu({
    required this.onClose,
  });

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. 类型选择器
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: 148,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _DividerTypeButton(
                  label: '实线',
                  iconWidget: Container(
                    width: 24,
                    height: 2,
                    color: Colors.black,
                  ),
                  onPressed: onClose,
                ),
                _DividerTypeButton(
                  label: '虚线',
                  iconWidget: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      3,
                      (i) => Container(
                        width: 4,
                        height: 2,
                        color: Colors.black,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                      ),
                    ),
                  ),
                  onPressed: onClose,
                ),
                _DividerTypeButton(
                  label: '点线',
                  iconWidget: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      4,
                      (i) => Container(
                        width: 3,
                        height: 3,
                        decoration: const BoxDecoration(
                          color: Colors.black,
                          shape: BoxShape.circle,
                        ),
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                      ),
                    ),
                  ),
                  onPressed: onClose,
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),

        // 2. 线条颜色标题
        const Padding(
          padding: EdgeInsets.only(top: 8, bottom: 6, left: 4),
          child: Text(
            '线条颜色',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ),

        // 3. 颜色选择器 (重用之前样式布局)
        _TextColorGrid(
          onColorSelected: (color) {
            // TODO(User): 设置线条颜色并插入
            onClose();
          },
        ),
      ],
    );
  }
}

class _DividerTypeButton extends StatelessWidget {
  const _DividerTypeButton({
    required this.label,
    required this.iconWidget,
    required this.onPressed,
  });

  final String label;
  final Widget iconWidget;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 44,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 24,
              alignment: Alignment.center,
              child: iconWidget,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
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
        _ListMenuItem(
          icon: Icons.playlist_add_check,
          label: '清单',
          onPressed: () {
            _toggleBlock(TodoListBlockKeys.type);
            onClose();
          },
        ),
        _ListMenuItem(
          icon: Icons.format_list_numbered,
          label: '序号',
          onPressed: () {
            _toggleBlock(NumberedListBlockKeys.type);
            onClose();
          },
        ),
        _ListMenuItem(
          icon: Icons.format_list_bulleted,
          label: '列表',
          onPressed: () {
            _toggleBlock(BulletedListBlockKeys.type);
            onClose();
          },
        ),
        _ListMenuItem(
          icon: Icons.format_quote,
          label: '引用',
          onPressed: () {
            _toggleBlock(QuoteBlockKeys.type);
            onClose();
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

class _ListMenuItem extends StatelessWidget {
  const _ListMenuItem({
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

// ========== 文字样式菜单 ==========

class _TextStyleMenu extends StatelessWidget {
  const _TextStyleMenu({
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
        // 1. 格式化按钮区域 (B, I, U, S, Color)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SizedBox(
            width: 148,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StyleSubButton(
                  icon: Icons.format_bold,
                  onPressed: () => _toggleAttribute('bold'),
                ),
                _StyleSubButton(
                  icon: Icons.format_italic,
                  onPressed: () => _toggleAttribute('italic'),
                ),
                _StyleSubButton(
                  icon: Icons.format_underline,
                  onPressed: () => _toggleAttribute('underline'),
                ),
                _StyleSubButton(
                  icon: Icons.format_strikethrough,
                  onPressed: () => _toggleAttribute('strikethrough'),
                ),
                _StyleSubButton(
                  icon: Icons.format_color_fill_outlined,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),

        // 2. 标题/字号切换区域 (H1-H4)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: SizedBox(
            width: 148,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HeadingToggle(
                  level: 3, // H3
                  label: '小号',
                  onPressed: () => _convertToHeading(3),
                ),
                _HeadingToggle(
                  level: 0, // Paragraph
                  label: '标准',
                  onPressed: _convertToParagraph,
                  isSelected: true,
                ),
                _HeadingToggle(
                  level: 2, // H2
                  label: '大号',
                  onPressed: () => _convertToHeading(2),
                ),
                _HeadingToggle(
                  level: 1, // H1
                  label: '特大',
                  onPressed: () => _convertToHeading(1),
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
          onColorSelected: _setTextColor,
        ),
      ],
    );
  }

  void _toggleAttribute(String attribute) {
    final selection = editorState.selection;
    if (selection == null) return;
    unawaited(editorState.toggleAttribute(attribute));
  }

  void _convertToHeading(int level) {
    final selection = editorState.selection;
    if (selection == null) return;
    unawaited(
      editorState.formatNode(
        selection,
        (node) => node.copyWith(
          type: HeadingBlockKeys.type,
          attributes: {HeadingBlockKeys.level: level},
        ),
      ),
    );
  }

  void _convertToParagraph() {
    final selection = editorState.selection;
    if (selection == null) return;
    unawaited(
      editorState.formatNode(
        selection,
        (node) => node.copyWith(type: ParagraphBlockKeys.type),
      ),
    );
  }

  void _setTextColor(Color color) {
    final selection = editorState.selection;
    if (selection == null) return;

    final hex =
        '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    unawaited(
      editorState.formatDelta(selection, {
        AppFlowyRichTextKeys.textColor: hex,
      }),
    );
  }
}

class _StyleSubButton extends StatelessWidget {
  const _StyleSubButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        child: Icon(icon, size: 20, color: Colors.black),
      ),
    );
  }
}

class _HeadingToggle extends StatelessWidget {
  const _HeadingToggle({
    required this.level,
    required this.label,
    required this.onPressed,
    this.isSelected = false,
  });

  final int level;
  final String label;
  final VoidCallback onPressed;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 34,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.shade50 : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.blue.shade200 : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              level == 0 ? 'P' : 'H$level',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.blue : Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? Colors.blue : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextColorGrid extends StatelessWidget {
  const _TextColorGrid({required this.onColorSelected});

  final void Function(Color) onColorSelected;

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
    Color(0xFFFFFF00),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: SizedBox(
        width: 148, // (18 * 6) + (8 * 5) = 148, 确保每行刚好 6 个
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _colors.map((color) {
            final isBlack = color == Colors.black;
            return GestureDetector(
              onTap: () => onColorSelected(color),
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child:
                    isBlack // 第一个黑色带圈
                    ? Center(
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      )
                    : null,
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
        _AlignmentMenuItem(
          icon: Icons.format_align_left,
          label: '左对齐',
          onPressed: () {
            _setAlignment('left');
            onClose();
          },
        ),
        _AlignmentMenuItem(
          icon: Icons.format_align_center,
          label: '居中对齐',
          onPressed: () {
            _setAlignment('center');
            onClose();
          },
        ),
        _AlignmentMenuItem(
          icon: Icons.format_align_right,
          label: '右对齐',
          onPressed: () {
            _setAlignment('right');
            onClose();
          },
        ),
        _AlignmentMenuItem(
          icon: Icons.format_indent_increase,
          label: '向右缩进',
          onPressed: () {
            _updateIndent(1);
            onClose();
          },
        ),
        _AlignmentMenuItem(
          icon: Icons.format_indent_decrease,
          label: '向左缩进',
          onPressed: () {
            _updateIndent(-1);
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
    final transaction = editorState.transaction;

    for (final node in nodes) {
      transaction.updateNode(node, {
        blockComponentAlign: align,
      });
    }

    unawaited(editorState.apply(transaction));
  }

  void _updateIndent(int delta) {
    final selection = editorState.selection;
    if (selection == null) return;

    final nodes = editorState.getNodesInSelection(selection);
    final transaction = editorState.transaction;

    for (final node in nodes) {
      final currentIndent = node.attributes['indent'] as int? ?? 0;
      final newIndent = (currentIndent + delta).clamp(0, 8); // 限制缩进范围
      transaction.updateNode(node, {
        'indent': newIndent,
      });
    }

    unawaited(editorState.apply(transaction));
  }
}

class _AlignmentMenuItem extends StatelessWidget {
  const _AlignmentMenuItem({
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

// ========== 样式按钮 ==========
