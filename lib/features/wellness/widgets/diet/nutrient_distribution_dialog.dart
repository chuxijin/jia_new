import 'package:flutter/material.dart';
import 'package:jia/core/theme/app_colors.dart';

/// 营养素食材贡献条目
class NutrientSourceItem {
  final int foodId;
  final String foodName;
  final double qty;
  final String unit;
  final double amount;

  NutrientSourceItem({
    required this.foodId,
    required this.foodName,
    required this.qty,
    required this.unit,
    required this.amount,
  });
}

/// 营养素摄入分布与来源排行对话框 (支持热量/蛋白质/碳水/脂肪)
class NutrientDistributionDialog extends StatelessWidget {
  final String nutrientType;
  final String title;
  final String unit;
  final double actualValue;
  final double targetValue;
  final Color themeColor;
  final Map<String, double> mealActuals;
  final Map<String, double> mealPlans;
  final List<NutrientSourceItem> sources;

  const NutrientDistributionDialog({
    super.key,
    required this.nutrientType,
    required this.title,
    required this.unit,
    required this.actualValue,
    required this.targetValue,
    required this.themeColor,
    required this.mealActuals,
    required this.mealPlans,
    required this.sources,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double pct = targetValue > 0
        ? (actualValue / targetValue).clamp(0.0, 1.0)
        : 0.0;
    final double diff = targetValue - actualValue;
    final bool isDeficit = diff >= 0;

    return Dialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 头部
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: themeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.pie_chart_rounded,
                          color: themeColor,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.grey.shade900,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. 总览卡片
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? [
                                  themeColor.withValues(alpha: 0.25),
                                  themeColor.withValues(alpha: 0.1),
                                ]
                              : [
                                  themeColor.withValues(alpha: 0.12),
                                  themeColor.withValues(alpha: 0.04),
                                ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: themeColor.withValues(
                            alpha: isDark ? 0.4 : 0.3,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '已摄入总量',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? Colors.white60
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        '${actualValue.round()}',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: themeColor,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        ' / ${targetValue.round()} $unit',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark
                                              ? Colors.white54
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isDeficit
                                      ? (isDark
                                            ? Colors.green.shade900.withValues(
                                                alpha: 0.35,
                                              )
                                            : Colors.green.shade50)
                                      : (isDark
                                            ? Colors.orange.shade900.withValues(
                                                alpha: 0.35,
                                              )
                                            : Colors.orange.shade50),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isDeficit
                                        ? (isDark
                                              ? Colors.green.shade700
                                              : Colors.green.shade200)
                                        : (isDark
                                              ? Colors.orange.shade700
                                              : Colors.orange.shade200),
                                  ),
                                ),
                                child: Text(
                                  isDeficit
                                      ? '还差 ${diff.round()} $unit'
                                      : '已超标 +${(-diff).round()} $unit',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isDeficit
                                        ? (isDark
                                              ? Colors.green.shade300
                                              : Colors.green.shade700)
                                        : (isDark
                                              ? Colors.orange.shade300
                                              : Colors.orange.shade700),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct,
                              backgroundColor: isDark
                                  ? Colors.grey.shade800
                                  : Colors.grey.shade200,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                themeColor,
                              ),
                              minHeight: 6,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 2. 四餐摄入分布
                    const Text(
                      '🍱 四餐摄入贡献分布',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.grey.shade900.withValues(alpha: 0.5)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: ['早餐', '午餐', '晚餐', '加餐'].map((mTitle) {
                          final double actualM = mealActuals[mTitle] ?? 0.0;
                          final double planM = mealPlans[mTitle] ?? 0.0;
                          final double mealPct = actualValue > 0
                              ? (actualM / actualValue)
                              : 0.0;

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 44,
                                  child: Text(
                                    mTitle,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: mealPct,
                                      backgroundColor: isDark
                                          ? Colors.grey.shade800
                                          : Colors.grey.shade200,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        themeColor,
                                      ),
                                      minHeight: 5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  width: 80,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    actualM > 0
                                        ? '${actualM.round()}$unit (${(mealPct * 100).round()}%)'
                                        : (planM > 0
                                              ? '预设 ${planM.round()}$unit'
                                              : '0$unit'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: actualM > 0
                                          ? (isDark
                                                ? Colors.white70
                                                : Colors.grey.shade800)
                                          : (isDark
                                                ? Colors.white30
                                                : Colors.grey.shade400),
                                      fontWeight: actualM > 0
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 3. 食材贡献排行榜
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '🥗 主要食材来源排行',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '共 ${sources.length} 种食材',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? Colors.white38
                                : Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (sources.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            '今日暂无食物摄入记录',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white38
                                  : Colors.grey.shade400,
                            ),
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: sources.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final item = sources[idx];
                          final double itemPct = actualValue > 0
                              ? (item.amount / actualValue).clamp(0.0, 1.0)
                              : (sources.isNotEmpty && sources.first.amount > 0
                                    ? (item.amount / sources.first.amount)
                                          .clamp(0.0, 1.0)
                                    : 0.0);

                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 6,
                              horizontal: 2,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: idx < 3
                                        ? themeColor.withValues(alpha: 0.18)
                                        : (isDark
                                              ? Colors.grey.shade800
                                              : Colors.grey.shade200),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${idx + 1}',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: idx < 3
                                          ? themeColor
                                          : (isDark
                                                ? Colors.white54
                                                : Colors.grey.shade600),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            item.foodName,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text(
                                            '+${item.amount.toStringAsFixed(1)} $unit',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: themeColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            '${item.qty.round()}${item.unit}',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: isDark
                                                  ? Colors.white38
                                                  : Colors.grey.shade500,
                                            ),
                                          ),
                                          Text(
                                            '占比 ${(itemPct * 100).round()}%',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: isDark
                                                  ? Colors.white38
                                                  : Colors.grey.shade500,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(2),
                                        child: LinearProgressIndicator(
                                          value: itemPct,
                                          backgroundColor: isDark
                                              ? Colors.grey.shade800
                                              : Colors.grey.shade100,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                idx < 3
                                                    ? themeColor
                                                    : themeColor.withValues(
                                                        alpha: 0.5,
                                                      ),
                                              ),
                                          minHeight: 3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: SizedBox(
                width: double.infinity,
                height: 40,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: themeColor,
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
            ),
          ],
        ),
      ),
    );
  }
}
