import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_mind_map/mind_map.dart';
import 'package:flutter_mind_map/mind_map_node.dart';

class MindMapBlockKeys {
  const MindMapBlockKeys._();

  static const String type = 'mind_map';
  static const String data = 'data';
}

/// 创建默认思维导图数据
Map<String, dynamic> _defaultMindMapData() {
  final mindMap = MindMap();
  final root = MindMapNode();
  root.setTitle('中心主题');
  mindMap.setRootNode(root);

  final child1 = MindMapNode();
  child1.setTitle('分支 1');
  root.addRightItem(child1);

  final child2 = MindMapNode();
  child2.setTitle('分支 2');
  root.addLeftItem(child2);

  return mindMap.toJson();
}

Node mindMapNode({Map<String, dynamic>? data}) {
  return Node(
    type: MindMapBlockKeys.type,
    attributes: {
      MindMapBlockKeys.data: data ?? _defaultMindMapData(),
    },
  );
}
