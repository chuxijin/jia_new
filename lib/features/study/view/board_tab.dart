import 'package:appflowy_board/appflowy_board.dart';
import 'package:flutter/material.dart';

class BoardTab extends StatefulWidget {
  const BoardTab({super.key});

  @override
  State<BoardTab> createState() => _BoardTabState();
}

class _BoardTabState extends State<BoardTab> {
  late final AppFlowyBoardController controller;

  @override
  void initState() {
    super.initState();
    controller = AppFlowyBoardController(
      onMoveGroup: (fromGroupId, fromIndex, toGroupId, toIndex) {
        debugPrint('Move group from $fromIndex to $toIndex');
      },
      onMoveGroupItem: (groupId, fromIndex, toIndex) {
        debugPrint('Move $groupId:$fromIndex to $groupId:$toIndex');
      },
      onMoveGroupItemToGroup: (fromGroupId, fromIndex, toGroupId, toIndex) {
        debugPrint('Move $fromGroupId:$fromIndex to $toGroupId:$toIndex');
      },
    );

    _addMockData();
  }

  void _addMockData() {
    final group1 = AppFlowyGroupData<TextItem>(
      id: 'group1',
      name: 'To Do',
      items: [
        TextItem(id: 'item1', title: 'Task 1'),
        TextItem(id: 'item2', title: 'Task 2'),
      ],
    );

    final group2 = AppFlowyGroupData<TextItem>(
      id: 'group2',
      name: 'In Progress',
      items: [
        TextItem(id: 'item3', title: 'Task 3'),
      ],
    );

    final group3 = AppFlowyGroupData<TextItem>(
      id: 'group3',
      name: 'Done',
      items: <TextItem>[],
    );

    controller
      ..addGroup(group1)
      ..addGroup(group2)
      ..addGroup(group3);
  }

  @override
  Widget build(BuildContext context) {
    return AppFlowyBoard(
      controller: controller,
      cardBuilder: (context, group, groupItem) {
        final item = groupItem as TextItem;
        return AppFlowyGroupCard(
          key: ValueKey(item.id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Text(item.title),
          ),
        );
      },
      headerBuilder: (context, group) {
        return AppFlowyGroupHeader(
          title: Text(
            group.headerData.groupName,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          addIcon: const Icon(Icons.add, size: 20),
          height: 50,
        );
      },
      groupConstraints: const BoxConstraints.tightFor(width: 240),
      config: const AppFlowyBoardConfig(
        groupBackgroundColor: Color(0xFFF7F8FC),
      ),
    );
  }
}

/// 自定义 Item 类，继承 AppFlowyGroupItem
class TextItem extends AppFlowyGroupItem {
  TextItem({required this.id, required this.title});
  @override
  final String id;
  final String title;

  String get groupItemId => id;
}
