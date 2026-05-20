import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:jia/gen/assets.gen.dart';

/// 肌肉图展示组件
class MuscleMap extends StatelessWidget {
  const MuscleMap({
    super.key,
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
  });

  /// 主肌群
  final List<String> primaryMuscles;

  /// 副肌群
  final List<String> secondaryMuscles;

  /// 肌肉名称到 SVG ID 的映射
  static const Map<String, List<String>> _muscleMapping = {
    '胸部': ['chest'],
    '胸大肌': ['chest'],
    '腹肌': ['abs'],
    '腹部': ['abs'],
    '腹外斜肌': ['abs'],
    '股四头肌': ['quads'],
    '大腿前侧': ['quads'],
    '肩部': ['shoulders'],
    '三角肌': ['shoulders'],
    '肱二头肌': ['biceps'],
    '二头肌': ['biceps'],
    '前臂': ['forearms'],
    '内收肌': ['adductors'],
    '颈部': ['neck'],
    '斜方肌': ['traps'],
    '肱三头肌': ['triceps'],
    '三头肌': ['triceps'],
    '背阔肌': ['lats'],
    '下背部': ['lower_back'],
    '竖脊肌': ['lower_back'],
    '中背部': ['middle_back'],
    '臀部': ['glutes'],
    '臀大肌': ['glutes'],
    '腘绳肌': ['hamstrings'],
    '大腿后侧': ['hamstrings'],
    '小腿': ['calves'],
    '腓肠肌': ['calves'],
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '重点训练肌肉',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _buildBodySide(context, isFront: true)),
              Container(
                width: 1,
                height: 120,
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
              Expanded(child: _buildBodySide(context, isFront: false)),
            ],
          ),
          const SizedBox(height: 20),
          _buildLegend(colorScheme),
        ],
      ),
    );
  }

  Widget _buildBodySide(BuildContext context, {required bool isFront}) {
    final theme = Theme.of(context);
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: FutureBuilder<String>(
            future: _loadAndProcessSvg(context, isFront),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                return SvgPicture.string(
                  snapshot.data!,
                );
              }
              return const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isFront ? '正面' : '背面',
          style: theme.textTheme.labelSmall,
        ),
      ],
    );
  }

  Widget _buildLegend(ColorScheme colorScheme) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        _buildLegendItem('主肌群', colorScheme.primary, colorScheme),
        _buildLegendItem(
          '副肌群',
          colorScheme.primary.withValues(alpha: 0.4),
          colorScheme,
        ),
        _buildLegendItem('未涉及', const Color(0xFFE0E0E0), colorScheme),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, ColorScheme colorScheme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Future<String> _loadAndProcessSvg(BuildContext context, bool isFront) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 根据是正面还是背面选择资源
    final svgAsset = isFront
        ? Assets.muscles.bodyFront
        : Assets.muscles.bodyBack;

    // 加载 SVG 字符串内容
    final data = await rootBundle.loadString(svgAsset.path);

    var processedSvg = data;

    // 获取所有需要高亮的 ID
    final activeIds = <String, Color>{};

    for (final muscle in primaryMuscles) {
      final ids = _muscleMapping[muscle] ?? [];
      for (final id in ids) {
        activeIds[id] = colorScheme.primary;
      }
    }

    for (final muscle in secondaryMuscles) {
      final ids = _muscleMapping[muscle] ?? [];
      for (final id in ids) {
        // 主肌群优先级更高
        if (!activeIds.containsKey(id)) {
          activeIds[id] = colorScheme.primary.withValues(alpha: 0.4);
        }
      }
    }

    // 替换 fill 颜色
    activeIds.forEach((id, color) {
      final hexColor =
          '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
      final opacity = color.a;

      // 匹配 id="id" 及其后的 fill="..."
      // 我们的 SVG 默认 fill 是 #444455
      final pattern = 'id="$id" fill="#444455"';
      final replacement = 'id="$id" fill="$hexColor" fill-opacity="$opacity"';
      processedSvg = processedSvg.replaceFirst(pattern, replacement);
    });

    return processedSvg;
  }
}
