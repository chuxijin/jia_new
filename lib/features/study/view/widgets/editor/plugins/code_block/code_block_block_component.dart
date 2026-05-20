import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:highlight/highlight.dart' as highlight;
import 'package:highlight/languages/all.dart';
import 'package:provider/provider.dart';

import 'code_block_themes.dart';
import '../utils/string_ext.dart';

// ── Keys & Node Helper ──

class CodeBlockKeys {
  const CodeBlockKeys._();

  static const String type = 'code';
  static const String language = 'language';
}

Node codeBlockNode({Delta? delta, String? language}) {
  return Node(
    type: CodeBlockKeys.type,
    attributes: {
      'delta': (delta ?? Delta()).toJson(),
      CodeBlockKeys.language: language,
    },
  );
}

/// 支持的语言列表
final defaultCodeBlockSupportedLanguages = [
  'auto',
  'bash',
  'c',
  'cpp',
  'css',
  'dart',
  'go',
  'html',
  'java',
  'javascript',
  'json',
  'kotlin',
  'lua',
  'markdown',
  'php',
  'python',
  'ruby',
  'rust',
  'shell',
  'sql',
  'swift',
  'typescript',
  'xml',
  'yaml',
];

// ── Builder ──

class CodeBlockComponentBuilder extends BlockComponentBuilder {
  CodeBlockComponentBuilder({super.configuration});

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return CodeBlockComponentWidget(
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
  BlockComponentValidate get validate =>
      (node) => node.delta != null && node.children.isEmpty;
}

// ── Widget ──

class CodeBlockComponentWidget extends BlockComponentStatefulWidget {
  const CodeBlockComponentWidget({
    super.key,
    required super.node,
    super.showActions,
    super.actionBuilder,
    super.actionTrailingBuilder,
    super.configuration = const BlockComponentConfiguration(),
  });

  @override
  State<CodeBlockComponentWidget> createState() =>
      _CodeBlockComponentWidgetState();
}

class _CodeBlockComponentWidgetState extends State<CodeBlockComponentWidget>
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
    final delta = node.delta;
    final codeText = delta?.toPlainText() ?? '';
    final language =
        node.attributes[CodeBlockKeys.language] as String? ?? '';
    final displayLang = language.isEmpty ? 'auto' : language;

    // 语法高亮
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final highlightResult = highlight.highlight.parse(
      codeText,
      language: displayLang == 'auto' ? null : displayLang,
      autoDetection: displayLang == 'auto',
    );
    final codeSpans = highlightResult.nodes != null
        ? _convertHighlightNodes(highlightResult.nodes!, isLightMode: isLightMode)
        : <TextSpan>[TextSpan(text: codeText)];

    Widget child = Container(
      key: _blockKey,
      decoration: BoxDecoration(
        color: isLightMode ? const Color(0xFFF5F5F5) : const Color(0xFF2D2D2D),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 顶栏：语言 + 复制
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isLightMode ? const Color(0xFFEAEAEA) : const Color(0xFF383838),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _showLanguagePicker(editorState),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        displayLang == 'auto'
                            ? '${highlightResult.language ?? 'auto'}'
                            : displayLang.capitalize(),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => _copyCode(codeText),
                  child: Icon(
                    Icons.copy,
                    size: 18,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          // 代码区域
          GestureDetector(
            onTap: () => _editCode(editorState, codeText, displayLang),
            child: codeText.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      '点击输入代码...',
                      style: TextStyle(
                        fontSize: 14,
                        fontFamily: 'monospace',
                        color: Colors.grey[400],
                      ),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.all(12),
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 14,
                          fontFamily: 'monospace',
                          height: 1.5,
                        ),
                        children: codeSpans,
                      ),
                    ),
                  ),
          ),
        ],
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

  // ── 语法高亮转换 ──

  List<TextSpan> _convertHighlightNodes(
    List<highlight.Node> nodes, {
    bool isLightMode = true,
  }) {
    final List<TextSpan> spans = [];
    List<TextSpan> currentSpans = spans;
    final List<List<TextSpan>> stack = [];

    final cbTheme = isLightMode ? lightThemeInCodeblock : darkThemeInCodeBlock;

    void traverse(highlight.Node node) {
      if (node.value != null) {
        currentSpans.add(
          node.className == null
              ? TextSpan(text: node.value)
              : TextSpan(text: node.value, style: cbTheme[node.className!]),
        );
      } else if (node.children != null) {
        final List<TextSpan> tmp = [];
        currentSpans.add(
          TextSpan(children: tmp, style: cbTheme[node.className!]),
        );
        stack.add(currentSpans);
        currentSpans = tmp;

        for (final n in node.children!) {
          traverse(n);
          if (n == node.children!.last) {
            currentSpans = stack.isEmpty ? spans : stack.removeLast();
          }
        }
      }
    }

    for (final node in nodes) {
      traverse(node);
    }

    return spans;
  }

  // ── 复制代码 ──

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('已复制'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  // ── 语言选择器 ──

  void _showLanguagePicker(EditorState editorState) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Text(
                      '选择语言',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(sheetContext),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: defaultCodeBlockSupportedLanguages.length,
                  itemBuilder: (_, index) {
                    final lang = defaultCodeBlockSupportedLanguages[index];
                    final currentLang =
                        node.attributes[CodeBlockKeys.language] as String? ?? '';
                    final isSelected = lang == currentLang ||
                        (lang == 'auto' && currentLang.isEmpty);
                    return ListTile(
                      title: Text(lang == 'auto' ? '自动检测' : lang.capitalize()),
                      trailing:
                          isSelected ? const Icon(Icons.check, size: 18) : null,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        final transaction = editorState.transaction
                          ..updateNode(node, {
                            CodeBlockKeys.language:
                                lang == 'auto' ? null : lang,
                          });
                        unawaited(editorState.apply(transaction));
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 代码编辑 ──

  void _editCode(EditorState editorState, String currentCode, String language) {
    final controller = TextEditingController(text: currentCode);
    unawaited(
      Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (_) => CodeEditorPage(
            controller: controller,
            language: language,
          ),
        ),
      ).then((result) {
        if (result != null) {
          final newDelta = Delta()..insert(result);
          final transaction = editorState.transaction
            ..updateNode(node, {'delta': newDelta.toJson()});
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

// ── 代码编辑页面 ──

class CodeEditorPage extends StatelessWidget {
  const CodeEditorPage({
    required this.controller,
    required this.language,
    super.key,
  });

  final TextEditingController controller;
  final String language;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(language),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('完成'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          controller: controller,
          autofocus: true,
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 14,
            height: 1.5,
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            hintText: '输入代码...',
            hintStyle: TextStyle(
              fontFamily: 'monospace',
              color: Colors.grey,
            ),
          ),
        ),
      ),
    );
  }
}
