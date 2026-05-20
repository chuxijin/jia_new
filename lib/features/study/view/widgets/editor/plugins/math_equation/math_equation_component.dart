import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:image_picker/image_picker.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:provider/provider.dart';

// ── Keys & Node Helper ──

class MathEquationKeys {
  const MathEquationKeys._();

  static const String type = 'math_equation';
  static const String formula = 'formula';
}

Node mathEquationNode({String formula = ''}) {
  return Node(
    type: MathEquationKeys.type,
    attributes: {
      MathEquationKeys.formula: formula,
    },
  );
}

// ── Builder ──

class MathEquationComponentBuilder extends BlockComponentBuilder {
  MathEquationComponentBuilder({super.configuration});

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return MathEquationComponentWidget(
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
      (node) => node.children.isEmpty;
}

// ── Widget ──

class MathEquationComponentWidget extends BlockComponentStatefulWidget {
  const MathEquationComponentWidget({
    super.key,
    required super.node,
    super.showActions,
    super.actionBuilder,
    super.actionTrailingBuilder,
    super.configuration = const BlockComponentConfiguration(),
  });

  @override
  State<MathEquationComponentWidget> createState() =>
      _MathEquationComponentWidgetState();
}

class _MathEquationComponentWidgetState
    extends State<MathEquationComponentWidget>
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
    final formula =
        node.attributes[MathEquationKeys.formula] as String? ?? '';

    Widget child = GestureDetector(
      onTap: () => _editFormula(editorState, formula),
      child: Container(
        key: _blockKey,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE8E8E8)),
        ),
        child: formula.isEmpty
            ? Text(
                '点击输入公式...',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[400],
                  fontStyle: FontStyle.italic,
                ),
              )
            : Center(
                child: Math.tex(
                  formula,
                  textStyle: const TextStyle(fontSize: 18),
                  onErrorFallback: (error) => Text(
                    '公式错误: $formula',
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                    ),
                  ),
                ),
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

  // ── 编辑公式 ──

  void _editFormula(EditorState editorState, String currentFormula) {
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
          final transaction = editorState.transaction
            ..updateNode(node, {MathEquationKeys.formula: result});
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

// ── 公式编辑器 ──

class MathFormulaEditor extends StatefulWidget {
  const MathFormulaEditor({required this.controller, super.key});

  final TextEditingController controller;

  @override
  State<MathFormulaEditor> createState() => _MathFormulaEditorState();
}

class _MathFormulaEditorState extends State<MathFormulaEditor> {
  bool _isRecognizing = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() => setState(() {});

  Future<void> _recognizeFormula(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1080,
      imageQuality: 90,
    );
    if (picked == null) return;

    setState(() => _isRecognizing = true);

    try {
      // 1. 上传图片
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          picked.path,
          filename: picked.path.split('/').last,
        ),
      });

      final uploadResp = await ApiClient().post<Map<String, dynamic>>(
        '${ApiEndpoints.fileUpload}?folder=jia/doc',
        data: formData,
      );

      final uploadData = uploadResp.data!;
      if (uploadData['code'] != 200 || uploadData['data'] == null) {
        throw Exception(uploadData['msg'] ?? '上传失败');
      }

      final fullUrl =
          (uploadData['data'] as Map<String, dynamic>)['url'] as String;

      // 2. 调用 AI 识别
      final recognizeResp = await ApiClient().post<Map<String, dynamic>>(
        '${ApiEndpoints.copilotBase}/recognize-formula',
        data: {'image_url': fullUrl},
      );

      final respData = recognizeResp.data!;
      if (respData['code'] == 200 && respData['data'] != null) {
        final data = respData['data'] as Map<String, dynamic>;
        final formula = data['formula'] as String? ?? '';
        if (formula.isNotEmpty) {
          widget.controller.text = formula;
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('公式识别成功'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 2),
              ),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('未能识别出公式，请手动输入'),
                duration: Duration(seconds: 2),
              ),
            );
          }
        }
      } else {
        throw Exception(respData['msg'] ?? '识别失败');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('识别失败: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRecognizing = false);
    }
  }

  void _showImageSourcePicker() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('拍照识别'),
              onTap: () {
                Navigator.pop(ctx);
                _recognizeFormula(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('相册选择'),
              onTap: () {
                Navigator.pop(ctx);
                _recognizeFormula(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formula = widget.controller.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 标题栏
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
              const Expanded(
                child: Center(
                  child: Text(
                    '编辑公式',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              _isRecognizing
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(Icons.auto_awesome, color: Colors.deepPurple),
                      tooltip: 'AI识别公式',
                      onPressed: _showImageSourcePicker,
                    ),
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, widget.controller.text),
                child: const Text('完成'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // 实时预览
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.all(16),
          color: const Color(0xFFFAFAFA),
          child: Center(
            child: formula.isEmpty
                ? Text(
                    '公式预览',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontStyle: FontStyle.italic,
                    ),
                  )
                : Math.tex(
                    formula,
                    textStyle: const TextStyle(fontSize: 20),
                    onErrorFallback: (error) => Text(
                      '语法错误',
                      style: TextStyle(
                        color: Colors.red[300],
                        fontSize: 14,
                      ),
                    ),
                  ),
          ),
        ),
        const Divider(height: 1),
        // 输入框
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: widget.controller,
            autofocus: true,
            maxLines: 3,
            minLines: 1,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 14,
            ),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: r'输入 LaTeX，如 \frac{a}{b}',
              hintStyle: TextStyle(
                fontFamily: 'monospace',
                color: Colors.grey,
              ),
            ),
          ),
        ),
        // 常用符号快捷栏
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              _symbolChip(r'\frac{a}{b}', 'a/b'),
              _symbolChip(r'\sqrt{x}', '√x'),
              _symbolChip(r'x^{n}', 'xⁿ'),
              _symbolChip(r'x_{n}', 'xₙ'),
              _symbolChip(r'\sum_{i=1}^{n}', '∑'),
              _symbolChip(r'\int_{a}^{b}', '∫'),
              _symbolChip(r'\infty', '∞'),
              _symbolChip(r'\alpha', 'α'),
              _symbolChip(r'\beta', 'β'),
              _symbolChip(r'\pi', 'π'),
              _symbolChip(r'\theta', 'θ'),
              _symbolChip(r'\times', '×'),
              _symbolChip(r'\div', '÷'),
              _symbolChip(r'\pm', '±'),
              _symbolChip(r'\leq', '≤'),
              _symbolChip(r'\geq', '≥'),
              _symbolChip(r'\neq', '≠'),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _symbolChip(String latex, String display) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(display, style: const TextStyle(fontSize: 14)),
        onPressed: () {
          final text = widget.controller.text;
          final selection = widget.controller.selection;
          final offset = selection.baseOffset >= 0 ? selection.baseOffset : text.length;
          final newText = text.substring(0, offset) + latex + text.substring(offset);
          widget.controller.text = newText;
          widget.controller.selection = TextSelection.collapsed(
            offset: offset + latex.length,
          );
        },
      ),
    );
  }
}
