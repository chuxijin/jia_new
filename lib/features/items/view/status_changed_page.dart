import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:jia/app/router/app_router.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/features/items/data/models/item.dart';
import 'package:jia/features/items/view/widgets/item_card.dart';

/// 状态变更物品页面
class StatusChangedPage extends StatefulWidget {
  const StatusChangedPage({
    required this.itemIds,
    super.key,
  });

  /// 变更的物品 ID 列表
  final List<int> itemIds;

  @override
  State<StatusChangedPage> createState() => _StatusChangedPageState();
}

class _StatusChangedPageState extends State<StatusChangedPage> {
  List<Item>? _items;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_loadItems());
  }

  Future<void> _loadItems() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      final idsParam = widget.itemIds.map((id) => 'ids=$id').join('&');
      final response = await ApiClient().get<Map<String, dynamic>>(
        '${ApiEndpoints.items}?$idsParam',
      );

      final data = response.data!;
      if (data['code'] == 200) {
        final itemsData =
            (data['data'] as Map<String, dynamic>)['items'] as List;
        setState(() {
          _items = itemsData
              .map((json) => Item.fromJson(json as Map<String, dynamic>))
              .toList();
          _loading = false;
        });
      } else {
        setState(() {
          _error = (data['msg'] as String?) ?? '加载失败';
          _loading = false;
        });
      }
    } on Exception catch (e) {
      setState(() {
        _error = '加载失败: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('状态变更提醒'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.go(AppRoutes.home),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadItems,
              child: const Text('重试'),
            ),
          ],
        ),
      );
    }

    if (_items == null || _items!.isEmpty) {
      return const Center(child: Text('暂无数据'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '以下 ${_items!.length} 件物品状态发生变化，请及时处理：',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _items!.length,
            itemBuilder: (context, index) {
              final item = _items![index];
              return ItemCard(
                item: item,
                onTap: () => context.push(
                  '/item/${item.id}',
                  extra: item,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
