import 'package:flutter/material.dart';
import 'package:jia/core/api/api_client.dart';

/// 每周采购与成本预算对话框
class WeeklyBudgetDialog extends StatefulWidget {
  final ApiClient apiClient;
  final int phaseId;
  final String? variant;

  const WeeklyBudgetDialog({
    super.key,
    required this.apiClient,
    required this.phaseId,
    this.variant,
  });

  @override
  State<WeeklyBudgetDialog> createState() => _WeeklyBudgetDialogState();
}

class _WeeklyBudgetDialogState extends State<WeeklyBudgetDialog> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _fetchWeeklyBudget();
  }

  Future<void> _fetchWeeklyBudget() async {
    try {
      final queryStr = widget.variant != null
          ? '?venue=home&variant=${Uri.encodeComponent(widget.variant!)}'
          : '?venue=home';
      final url =
          '/api/v1/healthy/shopping/weekly-budget/${widget.phaseId}$queryStr';
      final res = await widget.apiClient.get<Map<String, dynamic>>(url);
      final dataMap = res.data;
      if (dataMap != null && dataMap['code'] == 200) {
        setState(() {
          _data = dataMap['data'] as Map<String, dynamic>?;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = dataMap?['msg'] as String? ?? '请求失败';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = '网络错误: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 600),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFFFFDF9),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark
                ? Colors.grey.shade800
                : Colors.orange.shade100.withValues(alpha: 0.5),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(isDark),
            Expanded(
              child: _buildContent(isDark),
            ),
            _buildFooter(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: Colors.green,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '每周采购与成本预算',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_data != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${_data!['phase_name'] ?? ""} · 训练日 ${_data!['training_days'] ?? 0}天/休息日 ${_data!['rest_days'] ?? 0}天',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark ? Colors.white60 : Colors.grey.shade500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(bool isDark) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 36),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.red),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _error = null;
                  });
                  _fetchWeeklyBudget();
                },
                child: const Text('重试'),
              ),
            ],
          ),
        ),
      );
    }

    if (_data == null) {
      return const Center(child: Text('无数据'));
    }

    final grandTotal =
        (_data!['total_weekly_cost'] as num?)?.toDouble() ??
        (_data!['grand_total'] as num?)?.toDouble() ??
        0.0;
    final dailyAvg =
        (_data!['daily_avg_cost'] as num?)?.toDouble() ?? (grandTotal / 7.0);
    final categories = _data!['categories'] as List<dynamic>? ?? [];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF2C3E29), const Color(0xFF1E2E1D)]
                  : [
                      Colors.green.shade50,
                      Colors.green.shade50.withValues(alpha: 0.3),
                    ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.green.shade900 : Colors.green.shade100,
            ),
          ),
          child: Column(
            children: [
              Text(
                '周总成本预算',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white60 : Colors.green.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '¥${grandTotal.toStringAsFixed(1)}',
                style: TextStyle(
                  fontSize: 32,
                  color: isDark ? Colors.green.shade300 : Colors.green.shade700,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '日均约 ¥${dailyAvg.toStringAsFixed(1)} / 天 · 阶段排期精准预算',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white60 : Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...categories.map((cat) {
          final catLabel =
              cat['category_label'] as String? ??
              cat['category'] as String? ??
              '其他';
          final catCost =
              (cat['total_cost'] as num?)?.toDouble() ??
              (cat['weekly_cost'] as num?)?.toDouble() ??
              0.0;
          final catPercent =
              (cat['percent'] as num?)?.toDouble() ??
              (grandTotal > 0 ? (catCost / grandTotal * 100) : 0.0);
          final items = cat['items'] as List<dynamic>? ?? [];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.02)
                  : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
              ),
            ),
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            catLabel,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '¥${catCost.toStringAsFixed(1)}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${catPercent.toStringAsFixed(1)}%',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: isDark
                                    ? Colors.white30
                                    : Colors.grey.shade400,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: (catPercent / 100.0).clamp(0.0, 1.0),
                        minHeight: 3.5,
                        backgroundColor: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.grey.shade100,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.green.shade400,
                        ),
                      ),
                    ),
                  ],
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.black.withValues(alpha: 0.15)
                          : Colors.grey.shade50,
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                    ),
                    child: Column(
                      children: items.map<Widget>((item) {
                        final itemName =
                            item['food_name'] as String? ??
                            item['name'] as String? ??
                            '';
                        final itemQty =
                            (item['weekly_qty'] as num?)?.toDouble() ?? 0.0;
                        final itemUnit = item['unit'] as String? ?? 'g';
                        final itemCost =
                            (item['weekly_cost'] as num?)?.toDouble() ?? 0.0;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  itemName,
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              ),
                              Text(
                                '${itemQty.toStringAsFixed(0)}$itemUnit',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.5)
                                      : Colors.grey.shade500,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '¥${itemCost.toStringAsFixed(1)}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildFooter(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 40,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text(
            '我知道了',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
