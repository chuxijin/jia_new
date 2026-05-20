import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mind_map/i_mind_map_node.dart';
import 'package:flutter_mind_map/mind_map.dart';
import 'package:provider/provider.dart';

import 'mind_map_block_keys.dart';

// ── Builder ──

class MindMapBlockComponentBuilder extends BlockComponentBuilder {
  MindMapBlockComponentBuilder({super.configuration});

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return MindMapBlockComponentWidget(
      key: node.key,
      node: node,
      configuration: configuration,
      showActions: showActions(node),
      actionBuilder: (context, state) => actionBuilder(
        blockComponentContext,
        state,
      ),
      actionTrailingBuilder: (context, state) => actionTrailingBuilder(
        blockComponentContext,
        state,
      ),
    );
  }

  @override
  BlockComponentValidate get validate => (node) => node.children.isEmpty;
}

// ── Widget ──

class MindMapBlockComponentWidget extends BlockComponentStatefulWidget {
  const MindMapBlockComponentWidget({
    super.key,
    required super.node,
    super.showActions,
    super.actionBuilder,
    super.actionTrailingBuilder,
    super.configuration = const BlockComponentConfiguration(),
  });

  @override
  State<MindMapBlockComponentWidget> createState() =>
      _MindMapBlockComponentWidgetState();
}

class _MindMapBlockComponentWidgetState
    extends State<MindMapBlockComponentWidget>
    with SelectableMixin, BlockComponentConfigurable {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final _blockKey = GlobalKey();

  RenderBox? get _renderBox => context.findRenderObject() as RenderBox?;

  @override
  Widget build(BuildContext context) {
    final editorState = context.read<EditorState>();
    final data = node.attributes[MindMapBlockKeys.data];

    Widget child = GestureDetector(
      onTap: () => _openEditor(editorState, data),
      child: Container(
        key: _blockKey,
        width: double.infinity,
        height: 300,
        decoration: BoxDecoration(
          color: const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE8E8E8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: data == null
            ? Center(
                child: Text(
                  '点击编辑思维导图...',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[400],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            : IgnorePointer(
                child: _MindMapPreview(data: data as Map<String, dynamic>),
              ),
      ),
    );

    child = Padding(padding: padding, child: child);

    child = BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: editorState.selectionNotifier,
      remoteSelection: editorState.remoteSelections,
      blockColor: editorState.editorStyle.selectionColor,
      cursorColor: editorState.editorStyle.cursorColor,
      selectionColor: editorState.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: child,
    );

    if (widget.showActions && widget.actionBuilder != null) {
      child = BlockComponentActionWrapper(
        node: node,
        actionBuilder: widget.actionBuilder!,
        actionTrailingBuilder: widget.actionTrailingBuilder,
        child: child,
      );
    }

    return child;
  }

  // ── 编辑思维导图 ──

  void _openEditor(EditorState editorState, dynamic currentData) {
    unawaited(
      Navigator.of(context)
          .push<Map<String, dynamic>>(
        MaterialPageRoute(
          builder: (_) => _MindMapEditorPage(
            initialData: currentData as Map<String, dynamic>?,
          ),
        ),
      )
          .then((result) {
        if (result != null) {
          final transaction = editorState.transaction
            ..updateNode(node, {MindMapBlockKeys.data: result});
          unawaited(editorState.apply(transaction));
        }
      }),
    );
  }

  // ── SelectableMixin ──

  @override
  Position start() => Position(path: node.path, offset: 0);

  @override
  Position end() => Position(path: node.path, offset: 1);

  @override
  Position getPositionInOffset(Offset start) => end();

  @override
  bool get shouldCursorBlink => false;

  @override
  CursorStyle get cursorStyle => CursorStyle.cover;

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) {
    final box = _blockKey.currentContext?.findRenderObject();
    if (box is RenderBox) {
      final parentBox = context.findRenderObject();
      if (parentBox is RenderBox && shiftWithBaseOffset) {
        return box.localToGlobal(Offset.zero, ancestor: parentBox) & box.size;
      }
      return Offset.zero & box.size;
    }
    return Rect.zero;
  }

  @override
  Rect? getCursorRectInPosition(
    Position position, {
    bool shiftWithBaseOffset = false,
  }) {
    return getBlockRect(shiftWithBaseOffset: shiftWithBaseOffset);
  }

  @override
  List<Rect> getRectsInSelection(
    Selection selection, {
    bool shiftWithBaseOffset = false,
  }) {
    return [getBlockRect(shiftWithBaseOffset: shiftWithBaseOffset)];
  }

  @override
  Selection getSelectionInRange(Offset start, Offset end) =>
      Selection.single(path: node.path, startOffset: 0, endOffset: 1);

  @override
  Offset localToGlobal(Offset offset, {bool shiftWithBaseOffset = false}) =>
      _renderBox!.localToGlobal(offset);

  @override
  TextDirection textDirection() => TextDirection.ltr;
}

// ── 只读预览 ──

class _MindMapPreview extends StatefulWidget {
  const _MindMapPreview({required this.data});

  final Map<String, dynamic> data;

  @override
  State<_MindMapPreview> createState() => _MindMapPreviewState();
}

class _MindMapPreviewState extends State<_MindMapPreview> {
  late final MindMap _mindMap;

  @override
  void initState() {
    super.initState();
    _mindMap = MindMap();
    _mindMap.setReadOnly(true);
    _mindMap.setShowZoom(false);
    _mindMap.setShowRecycle(false);
    _mindMap.setCanMove(false);
    _mindMap.setBackgroundColor(const Color(0xFFFAFAFA));
    _mindMap.fromJson(Map<String, dynamic>.from(widget.data));
  }

  @override
  Widget build(BuildContext context) {
    return _mindMap;
  }
}

// ── 全屏编辑页 ──

class _MindMapEditorPage extends StatefulWidget {
  const _MindMapEditorPage({this.initialData});

  final Map<String, dynamic>? initialData;

  @override
  State<_MindMapEditorPage> createState() => _MindMapEditorPageState();
}

class _MindMapEditorPageState extends State<_MindMapEditorPage> {
  late final MindMap _mindMap;

  @override
  void initState() {
    super.initState();
    _mindMap = MindMap();
    _mindMap.setEnabledDoubleTapShowTextField(true);
    _mindMap.setShowRecycle(true);
    _mindMap.setRecycleTitle('拖到此处删除');
    _mindMap.setDeleteNodeString('删除此节点？');
    _mindMap.setCancelString('取消');
    _mindMap.setOkString('确定');

    if (widget.initialData != null) {
      _mindMap.fromJson(Map<String, dynamic>.from(widget.initialData!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          '思维导图',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('完成'),
          ),
        ],
      ),
      body: Column(
        children: [
          const Divider(height: 1),
          Expanded(child: _mindMap),
          const Divider(height: 1),
          _buildToolbar(),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return SafeArea(
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline, size: 22),
              tooltip: '添加子节点',
              onPressed: _addChild,
            ),
            IconButton(
              icon: const Icon(Icons.add_box_outlined, size: 22),
              tooltip: '添加同级节点',
              onPressed: _addSibling,
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 22),
              tooltip: '编辑节点',
              onPressed: _editNode,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 22),
              tooltip: '删除节点',
              onPressed: _deleteNode,
            ),
          ],
        ),
      ),
    );
  }

  void _addChild() {
    final selected = _mindMap.getSelectedNode();
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请先选中一个节点'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    _showNodeTitleDialog('添加子节点').then((title) {
      if (title != null && title.isNotEmpty) {
        final child = _mindMap.createNode('MindMapNode');
        if (child != null) {
          child.setTitle(title);
          selected.addRightItem(child);
          _mindMap.getRootNode().refresh();
          _mindMap.refresh();
          _mindMap.onChanged();
        }
      }
    });
  }

  void _addSibling() {
    final selected = _mindMap.getSelectedNode();
    if (selected == null || selected.getParentNode() == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请先选中一个非根节点'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    _showNodeTitleDialog('添加同级节点').then((title) {
      if (title != null && title.isNotEmpty) {
        final sibling = _mindMap.createNode('MindMapNode');
        if (sibling != null) {
          sibling.setTitle(title);
          final parent = selected.getParentNode()!;
          if (selected.getNodeType() == NodeType.left) {
            parent.addLeftItem(sibling);
          } else {
            parent.addRightItem(sibling);
          }
          _mindMap.getRootNode().refresh();
          _mindMap.refresh();
          _mindMap.onChanged();
        }
      }
    });
  }

  void _editNode() {
    final selected = _mindMap.getSelectedNode();
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请先选中一个节点'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    _showNodeTitleDialog('编辑节点', initialValue: selected.getTitle())
        .then((title) {
      if (title != null && title.isNotEmpty) {
        selected.setTitle(title);
        _mindMap.getRootNode().refresh();
        _mindMap.refresh();
        _mindMap.onChanged();
      }
    });
  }

  void _deleteNode() {
    final selected = _mindMap.getSelectedNode();
    if (selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('请先选中一个节点'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    final parent = selected.getParentNode();
    if (parent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('不能删除根节点'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    if (selected.getNodeType() == NodeType.left) {
      parent.removeLeftItem(selected);
    } else {
      parent.removeRightItem(selected);
    }
    _mindMap.setSelectedNode(null);
    _mindMap.getRootNode().refresh();
    _mindMap.refresh();
    _mindMap.onChanged();
  }

  Future<String?> _showNodeTitleDialog(
    String title, {
    String initialValue = '',
  }) {
    final controller = TextEditingController(text: initialValue);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '输入节点文字',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) => Navigator.pop(ctx, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _save() {
    Navigator.pop(context, _mindMap.toJson());
  }
}
