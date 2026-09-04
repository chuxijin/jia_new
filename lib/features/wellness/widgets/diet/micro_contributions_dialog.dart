import 'package:flutter/material.dart';
import 'package:jia/core/theme/app_colors.dart';
import 'package:jia/features/wellness/model/diet_models.dart';
import 'package:jia/features/wellness/model/micro_rdi_preset.dart';

/// 微量元素摄入达标度与食物贡献排行弹窗
class MicroContributionsDialog extends StatelessWidget {
  final MicroRDIPreset preset;
  final double actualVal;
  final double plannedVal;
  final List<MicroContribution> contribs;

  const MicroContributionsDialog({
    super.key,
    required this.preset,
    required this.actualVal,
    required this.plannedVal,
    required this.contribs,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pctOfRdi = (actualVal / preset.rdi * 100).round();
    final plannedPctOfRdi = (plannedVal / preset.rdi * 100).round();
    final double remainPlanVal = (plannedVal - actualVal).clamp(0.0, 99999.0);

    return AlertDialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '🧬 ${preset.label} 食材贡献明细',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.grey.shade900,
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close, size: 20),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 摄入总计概览 (区分已吃与待吃)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.grey.shade900.withValues(alpha: 0.5)
                    : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? Colors.white10 : Colors.grey.shade200,
                  width: 0.5,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: Colors.green.shade500,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '今日实录已吃: ',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark ? Colors.white70 : Colors.grey.shade700,
                        ),
                      ),
                      Text(
                        '${actualVal < 10 ? actualVal.toStringAsFixed(1) : actualVal.round()} ${preset.unit}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.green.shade400
                              : Colors.green.shade700,
                        ),
                      ),
                      Text(
                        ' (推荐 ${preset.rdi.round()}${preset.unit})',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.grey.shade400,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$pctOfRdi%',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: pctOfRdi >= 100
                              ? Colors.green.shade600
                              : (pctOfRdi > 0
                                    ? Colors.green.shade500
                                    : (isDark
                                          ? Colors.white38
                                          : Colors.grey.shade400)),
                        ),
                      ),
                    ],
                  ),
                  if (remainPlanVal > 0) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.cyan.shade400
                                : Colors.cyan.shade600,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '今日待吃预设: ',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? Colors.white60
                                : Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          '+${remainPlanVal < 10 ? remainPlanVal.toStringAsFixed(1) : remainPlanVal.round()}${preset.unit}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.cyan.shade300
                                : Colors.cyan.shade700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '全天预计 $plannedPctOfRdi%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.cyan.shade300
                                : Colors.cyan.shade700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (contribs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    '今日膳食中尚未包含提供该微量元素的食材',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white38 : Colors.grey.shade400,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: contribs.length,
                    itemBuilder: (context, idx) {
                      final c = contribs[idx];
                      final totalBase = actualVal > 0
                          ? actualVal
                          : (plannedVal > 0 ? plannedVal : 1.0);
                      final int foodPct = (c.amount / totalBase * 100).round();

                      final Color itemThemeColor = c.isEaten
                          ? Colors.green.shade500
                          : (isDark
                                ? Colors.cyan.shade400
                                : Colors.cyan.shade600);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? (c.isEaten
                                      ? Colors.green.shade900.withValues(
                                          alpha: 0.1,
                                        )
                                      : Colors.cyan.shade900.withValues(
                                          alpha: 0.08,
                                        ))
                                : (c.isEaten
                                      ? Colors.green.shade50.withValues(
                                          alpha: 0.5,
                                        )
                                      : Colors.cyan.shade50.withValues(
                                          alpha: 0.5,
                                        )),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: c.isEaten
                                  ? (isDark
                                        ? Colors.green.shade900.withValues(
                                            alpha: 0.3,
                                          )
                                        : Colors.green.shade200)
                                  : (isDark
                                        ? Colors.cyan.shade900.withValues(
                                            alpha: 0.3,
                                          )
                                        : Colors.cyan.shade200),
                              width: 0.6,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          c.isEaten ? '✔' : '◌',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: itemThemeColor,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            c.name,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? Colors.white
                                                  : Colors.black87,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (!c.isEaten)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              left: 4,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? Colors.cyan.shade900
                                                  : Colors.cyan.shade100,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              '待吃',
                                              style: TextStyle(
                                                fontSize: 8.5,
                                                color: isDark
                                                    ? Colors.cyan.shade200
                                                    : Colors.cyan.shade800,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '用量: ${c.qty.toStringAsFixed(0)}${c.unit}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: isDark
                                            ? Colors.white38
                                            : Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(3),
                                  child: LinearProgressIndicator(
                                    value: totalBase > 0
                                        ? (c.amount / totalBase).clamp(0.0, 1.0)
                                        : 0,
                                    backgroundColor: isDark
                                        ? Colors.grey.shade800
                                        : Colors.grey.shade200,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      itemThemeColor,
                                    ),
                                    minHeight: 5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 55,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${c.amount < 10 ? c.amount.toStringAsFixed(1) : c.amount.round()}${preset.unit}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        fontFamily: 'monospace',
                                        color: itemThemeColor,
                                      ),
                                    ),
                                    Text(
                                      '$foodPct%',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        color: isDark
                                            ? Colors.white38
                                            : Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
