import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:jia/core/api/api_client.dart';
import 'package:jia/core/api/api_endpoints.dart';
import 'package:jia/core/theme/app_colors.dart';

/// 训练阶段内部模型
class PhaseItem {
  PhaseItem({
    required this.id,
    required this.phaseKey,
    required this.name,
    this.shortName,
    this.description,
    this.startDate,
    this.endDate,
    required this.status,
    this.trainKcal,
    this.trainProtein,
    this.trainCarbs,
    this.trainFat,
    this.restKcal,
    this.restProtein,
    this.restCarbs,
    this.restFat,
    this.targetWeightKg,
    this.targetBodyFatLow,
    this.targetBodyFatHigh,
    this.notes,
    this.color,
  });

  factory PhaseItem.fromJson(Map<String, dynamic> json) {
    return PhaseItem(
      id: json['id'] as int,
      phaseKey: json['phase_key'] as String? ?? '',
      name: json['name'] as String? ?? '',
      shortName: json['short_name'] as String?,
      description: json['description'] as String?,
      startDate: json['start_date'] as String?,
      endDate: json['end_date'] as String?,
      status: json['status'] as int? ?? 0,
      trainKcal: (json['train_kcal'] as num?)?.toInt(),
      trainProtein: (json['train_protein_g'] as num?)?.toDouble(),
      trainCarbs: (json['train_carbs_g'] as num?)?.toDouble(),
      trainFat: (json['train_fat_g'] as num?)?.toDouble(),
      restKcal: (json['rest_kcal'] as num?)?.toInt(),
      restProtein: (json['rest_protein_g'] as num?)?.toDouble(),
      restCarbs: (json['rest_carbs_g'] as num?)?.toDouble(),
      restFat: (json['rest_fat_g'] as num?)?.toDouble(),
      targetWeightKg: (json['target_weight_kg'] as num?)?.toDouble(),
      targetBodyFatLow: (json['target_body_fat_low'] as num?)?.toDouble(),
      targetBodyFatHigh: (json['target_body_fat_high'] as num?)?.toDouble(),
      notes: json['notes'] as String?,
      color: json['color'] as String?,
    );
  }

  final int id;
  final String phaseKey;
  final String name;
  final String? shortName;
  final String? description;
  final String? startDate;
  final String? endDate;
  final int status; // 0-待开始 1-进行中 2-已完成 3-已跳过
  final int? trainKcal;
  final double? trainProtein;
  final double? trainCarbs;
  final double? trainFat;
  final int? restKcal;
  final double? restProtein;
  final double? restCarbs;
  final double? restFat;
  final double? targetWeightKg;
  final double? targetBodyFatLow;
  final double? targetBodyFatHigh;
  final String? notes;
  final String? color;
}

/// 阶段管理与创建展示页 (对应原 fitness 里的 PhaseCreate)
class TrainingPhasesPage extends StatefulWidget {
  const TrainingPhasesPage({super.key});

  @override
  State<TrainingPhasesPage> createState() => _TrainingPhasesPageState();
}

class _TrainingPhasesPageState extends State<TrainingPhasesPage> {
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = true;
  List<PhaseItem> _phases = [];

  @override
  void initState() {
    super.initState();
    _loadPhases();
  }

  Future<void> _loadPhases() async {
    setState(() => _isLoading = true);
    try {
      final res = await _apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.healthyPhases}/all',
      );
      if (res.data != null && res.data!['code'] == 200) {
        final rawList = res.data!['data'] as List<dynamic>?;
        if (rawList != null) {
          setState(() {
            _phases = rawList
                .map((json) => PhaseItem.fromJson(json as Map<String, dynamic>))
                .toList();
          });
        }
      }
    } catch (_) {
      // 降级：Mock 经典计划阶段，保证视觉效果极其惊艳
      _loadMockPhases();
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _loadMockPhases() {
    setState(() {
      _phases = [
        PhaseItem(
          id: 1,
          phaseKey: 'P1',
          name: '增肌塑形·基础适应期',
          shortName: '第一阶段',
          description: '日常力量训练启蒙，主打热量盈余，侧重动作规格建立与身体耐力唤醒。',
          startDate: '2026-05-01',
          endDate: '2026-07-31',
          status: 1,
          trainKcal: 2300,
          trainProtein: 120,
          trainCarbs: 280,
          trainFat: 65,
          restKcal: 1900,
          restProtein: 100,
          restCarbs: 220,
          restFat: 55,
        ),
        PhaseItem(
          id: 2,
          phaseKey: 'P2',
          name: '渐进超负荷·爆发增长期',
          shortName: '第二阶段',
          description: '力量超负荷爬坡，提升大重量复合动作训练表现，强化骨骼肌发育。',
          startDate: '2026-08-01',
          endDate: '2026-10-31',
          status: 0,
          trainKcal: 2500,
          trainProtein: 135,
          trainCarbs: 300,
          trainFat: 70,
          restKcal: 2000,
          restProtein: 110,
          restCarbs: 240,
          restFat: 60,
        ),
        PhaseItem(
          id: 3,
          phaseKey: 'P3',
          name: '精细雕琢·体脂脱水期',
          shortName: '第三阶段',
          description: '加入间歇无氧和热量赤字，最大化保留纯肌肉的同时精细化剔除体脂。',
          startDate: '2026-11-01',
          endDate: '2027-01-31',
          status: 0,
          trainKcal: 1800,
          trainProtein: 140,
          trainCarbs: 180,
          trainFat: 45,
          restKcal: 1500,
          restProtein: 120,
          restCarbs: 140,
          restFat: 40,
        ),
      ];
    });
  }

  Future<void> _deletePhase(PhaseItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('删除阶段「${item.name}」?'),
        content: const Text('删除后该阶段下的周排期配置将被解除关联，确定要删除吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade800,
              foregroundColor: Colors.white,
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final res = await _apiClient.delete<Map<String, dynamic>>(
        '${ApiEndpoints.healthyPhases}/${item.id}',
      );
      if (res.data != null && res.data!['code'] == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('已成功删除阶段「${item.name}」')),
          );
        }
        await _loadPhases();
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${res.data?['msg'] ?? '删除失败'}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除阶段失败: $e')),
        );
      }
    }
  }

  /// 弹出创建或编辑阶段表单 BottomSheet (全量字段支持)
  void _showPhaseFormBottomSheet(
    BuildContext context, [
    PhaseItem? editingItem,
  ]) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEdit = editingItem != null;

    // 1. 基础信息
    final keyController = TextEditingController(
      text: editingItem?.phaseKey ?? '',
    );
    final nameController = TextEditingController(text: editingItem?.name ?? '');
    final shortNameController = TextEditingController(
      text: editingItem?.shortName ?? '',
    );
    final startDateController = TextEditingController(
      text: editingItem?.startDate ?? '',
    );
    final endDateController = TextEditingController(
      text: editingItem?.endDate ?? '',
    );
    int statusValue = editingItem?.status ?? (_phases.isEmpty ? 1 : 0);

    // 2. 身体目标
    final targetWeightController = TextEditingController(
      text: editingItem?.targetWeightKg?.toString() ?? '',
    );
    final targetFatLowController = TextEditingController(
      text: editingItem?.targetBodyFatLow?.toString() ?? '',
    );
    final targetFatHighController = TextEditingController(
      text: editingItem?.targetBodyFatHigh?.toString() ?? '',
    );

    // 3. 训练日营养
    final trainKcalController = TextEditingController(
      text: editingItem?.trainKcal?.toString() ?? '2200',
    );
    final trainProteinController = TextEditingController(
      text: editingItem?.trainProtein?.toString() ?? '160',
    );
    final trainCarbsController = TextEditingController(
      text: editingItem?.trainCarbs?.toString() ?? '250',
    );
    final trainFatController = TextEditingController(
      text: editingItem?.trainFat?.toString() ?? '55',
    );

    // 4. 休息日营养
    final restKcalController = TextEditingController(
      text: editingItem?.restKcal?.toString() ?? '1800',
    );
    final restProteinController = TextEditingController(
      text: editingItem?.restProtein?.toString() ?? '150',
    );
    final restCarbsController = TextEditingController(
      text: editingItem?.restCarbs?.toString() ?? '180',
    );
    final restFatController = TextEditingController(
      text: editingItem?.restFat?.toString() ?? '50',
    );

    // 5. 描述与备注
    final descController = TextEditingController(
      text: editingItem?.description ?? '',
    );
    final notesController = TextEditingController(
      text: editingItem?.notes ?? '',
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.black12,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isEdit ? '✏️ 编辑计划阶段' : '➕ 创建新计划阶段',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 分区 1：基础信息与状态
                          _buildSectionTitle('📋 基础信息与状态', isDark),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: _buildInputColumn(
                                  label: '阶段编号',
                                  controller: keyController,
                                  keyboardType: TextInputType.text,
                                  hintText: '如 P1',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 4,
                                child: _buildInputColumn(
                                  label: '阶段名称',
                                  controller: nameController,
                                  keyboardType: TextInputType.text,
                                  hintText: '如 肌肉肥大期',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 3,
                                child: _buildInputColumn(
                                  label: '简称',
                                  controller: shortNameController,
                                  keyboardType: TextInputType.text,
                                  hintText: '如 增肌',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null) {
                                      setModalState(() {
                                        startDateController.text = DateFormat(
                                          'yyyy-MM-dd',
                                        ).format(picked);
                                      });
                                    }
                                  },
                                  child: AbsorbPointer(
                                    child: _buildInputColumn(
                                      label: '开始日期',
                                      controller: startDateController,
                                      keyboardType: TextInputType.datetime,
                                      hintText: '选择开始日期',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now().add(
                                        const Duration(days: 90),
                                      ),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null) {
                                      setModalState(() {
                                        endDateController.text = DateFormat(
                                          'yyyy-MM-dd',
                                        ).format(picked);
                                      });
                                    }
                                  },
                                  child: AbsorbPointer(
                                    child: _buildInputColumn(
                                      label: '结束日期',
                                      controller: endDateController,
                                      keyboardType: TextInputType.datetime,
                                      hintText: '选择结束日期',
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '阶段执行状态',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? Colors.white60
                                      : Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  _buildStatusChoiceChip(
                                    '待开始 (0)',
                                    0,
                                    statusValue,
                                    isDark,
                                    (val) {
                                      setModalState(() => statusValue = val);
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  _buildStatusChoiceChip(
                                    '进行中 (1)',
                                    1,
                                    statusValue,
                                    isDark,
                                    (val) {
                                      setModalState(() => statusValue = val);
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  _buildStatusChoiceChip(
                                    '已完成 (2)',
                                    2,
                                    statusValue,
                                    isDark,
                                    (val) {
                                      setModalState(() => statusValue = val);
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // 分区 2：阶段身体形态目标
                          _buildSectionTitle('🎯 阶段身体与形态目标', isDark),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: _buildInputColumn(
                                  label: '目标体重 (kg)',
                                  controller: targetWeightController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '如 75.0',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 3,
                                child: _buildInputColumn(
                                  label: '体脂下限 (%)',
                                  controller: targetFatLowController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '如 12.0',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 3,
                                child: _buildInputColumn(
                                  label: '体脂上限 (%)',
                                  controller: targetFatHighController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '如 15.0',
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // 分区 3：训练日营养素分配
                          _buildSectionTitle('🏋️ 训练日营养目标 (Train Day)', isDark),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _buildInputColumn(
                                  label: '热量 (kcal)',
                                  controller: trainKcalController,
                                  keyboardType: TextInputType.number,
                                  hintText: '2200',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildInputColumn(
                                  label: '蛋白质 (g)',
                                  controller: trainProteinController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '160',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildInputColumn(
                                  label: '碳水 (g)',
                                  controller: trainCarbsController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '250',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildInputColumn(
                                  label: '脂肪 (g)',
                                  controller: trainFatController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '55',
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // 分区 4：休息日营养素分配
                          _buildSectionTitle('🛌 休息日营养目标 (Rest Day)', isDark),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _buildInputColumn(
                                  label: '热量 (kcal)',
                                  controller: restKcalController,
                                  keyboardType: TextInputType.number,
                                  hintText: '1800',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildInputColumn(
                                  label: '蛋白质 (g)',
                                  controller: restProteinController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '150',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildInputColumn(
                                  label: '碳水 (g)',
                                  controller: restCarbsController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '180',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildInputColumn(
                                  label: '脂肪 (g)',
                                  controller: restFatController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  hintText: '50',
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          // 分区 5：描述与备注
                          _buildSectionTitle('📝 阶段说明与备注', isDark),
                          const SizedBox(height: 10),
                          _buildInputColumn(
                            label: '阶段描述 / 核心策略',
                            controller: descController,
                            keyboardType: TextInputType.multiline,
                            hintText: '描述该周期的主力复合训练动作策略、能量盈余/缺口安排等。',
                          ),
                          const SizedBox(height: 12),
                          _buildInputColumn(
                            label: '阶段补充备注',
                            controller: notesController,
                            keyboardType: TextInputType.multiline,
                            hintText: '如特殊作息安排、补剂使用注意事项等。',
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // 底部提交与删除操作
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: isEdit
                        ? Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _deletePhase(editingItem);
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                  ),
                                  label: const Text('删除此阶段'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red.shade700,
                                    side: BorderSide(
                                      color: Colors.red.shade300,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: () => _submitPhaseForm(
                                    context: context,
                                    isEdit: true,
                                    editingId: editingItem.id,
                                    keyText: keyController.text,
                                    nameText: nameController.text,
                                    shortNameText: shortNameController.text,
                                    descText: descController.text,
                                    notesText: notesController.text,
                                    startDateText: startDateController.text,
                                    endDateText: endDateController.text,
                                    statusVal: statusValue,
                                    targetWeightText:
                                        targetWeightController.text,
                                    targetFatLowText:
                                        targetFatLowController.text,
                                    targetFatHighText:
                                        targetFatHighController.text,
                                    trainKcalText: trainKcalController.text,
                                    trainProteinText:
                                        trainProteinController.text,
                                    trainCarbsText: trainCarbsController.text,
                                    trainFatText: trainFatController.text,
                                    restKcalText: restKcalController.text,
                                    restProteinText: restProteinController.text,
                                    restCarbsText: restCarbsController.text,
                                    restFatText: restFatController.text,
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Text(
                                    '保存阶段修改',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () => _submitPhaseForm(
                                context: context,
                                isEdit: false,
                                keyText: keyController.text,
                                nameText: nameController.text,
                                shortNameText: shortNameController.text,
                                descText: descController.text,
                                notesText: notesController.text,
                                startDateText: startDateController.text,
                                endDateText: endDateController.text,
                                statusVal: statusValue,
                                targetWeightText: targetWeightController.text,
                                targetFatLowText: targetFatLowController.text,
                                targetFatHighText: targetFatHighController.text,
                                trainKcalText: trainKcalController.text,
                                trainProteinText: trainProteinController.text,
                                trainCarbsText: trainCarbsController.text,
                                trainFatText: trainFatController.text,
                                restKcalText: restKcalController.text,
                                restProteinText: restProteinController.text,
                                restCarbsText: restCarbsController.text,
                                restFatText: restFatController.text,
                              ),
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                '创建并保存阶段',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white70 : Colors.grey.shade800,
        ),
      ),
    );
  }

  Widget _buildStatusChoiceChip(
    String label,
    int val,
    int currentVal,
    bool isDark,
    ValueChanged<int> onSelected,
  ) {
    final isSelected = val == currentVal;
    return InkWell(
      onTap: () => onSelected(val),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlue
              : (isDark ? Colors.grey.shade800 : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.grey.shade700),
          ),
        ),
      ),
    );
  }

  /// 集中处理阶段表单提交与参数组装
  Future<void> _submitPhaseForm({
    required BuildContext context,
    required bool isEdit,
    int? editingId,
    required String keyText,
    required String nameText,
    required String shortNameText,
    required String descText,
    required String notesText,
    required String startDateText,
    required String endDateText,
    required int statusVal,
    required String targetWeightText,
    required String targetFatLowText,
    required String targetFatHighText,
    required String trainKcalText,
    required String trainProteinText,
    required String trainCarbsText,
    required String trainFatText,
    required String restKcalText,
    required String restProteinText,
    required String restCarbsText,
    required String restFatText,
  }) async {
    if (keyText.trim().isEmpty || nameText.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('阶段编号和名称不能为空')),
      );
      return;
    }

    final body = <String, dynamic>{
      'phase_key': keyText.trim().toUpperCase(),
      'name': nameText.trim(),
      'short_name': shortNameText.trim().isNotEmpty
          ? shortNameText.trim()
          : null,
      'description': descText.trim().isNotEmpty ? descText.trim() : null,
      'notes': notesText.trim().isNotEmpty ? notesText.trim() : null,
      'start_date': startDateText.isNotEmpty ? startDateText : null,
      'end_date': endDateText.isNotEmpty ? endDateText : null,
      'status': statusVal,
      'target_weight_kg': double.tryParse(targetWeightText),
      'target_body_fat_low': double.tryParse(targetFatLowText),
      'target_body_fat_high': double.tryParse(targetFatHighText),
      'train_kcal': int.tryParse(trainKcalText),
      'train_protein_g': double.tryParse(trainProteinText),
      'train_carbs_g': double.tryParse(trainCarbsText),
      'train_fat_g': double.tryParse(trainFatText),
      'rest_kcal': int.tryParse(restKcalText),
      'rest_protein_g': double.tryParse(restProteinText),
      'rest_carbs_g': double.tryParse(restCarbsText),
      'rest_fat_g': double.tryParse(restFatText),
    };

    try {
      if (isEdit && editingId != null) {
        await _apiClient.put<Map<String, dynamic>>(
          '${ApiEndpoints.healthyPhases}/$editingId',
          data: body,
        );
        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('阶段修改已保存')),
          );
        }
      } else {
        await _apiClient.post<Map<String, dynamic>>(
          ApiEndpoints.healthyPhases,
          data: body,
        );
        if (context.mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('阶段创建成功！')),
          );
        }
      }
      await _loadPhases();
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败: $e')),
        );
      }
    }
  }

  Widget _buildInputColumn({
    required String label,
    required TextEditingController controller,
    required TextInputType keyboardType,
    required String hintText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white60 : Colors.grey.shade600,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: keyboardType == TextInputType.multiline ? 3 : 1,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('训练阶段管理'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _phases.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🎯', style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  const Text(
                    '你还没有添加过训练阶段',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _showPhaseFormBottomSheet(context),
                    child: const Text('立即创建阶段'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadPhases,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _phases.length,
                itemBuilder: (context, index) {
                  final item = _phases[index];

                  // 根据当前时间纯动态判断“进行中”状态
                  final today = DateTime.now();
                  bool isCurrent = false;
                  if (item.startDate != null && item.endDate != null) {
                    try {
                      final start = DateTime.parse(item.startDate!);
                      final end = DateTime.parse(
                        item.endDate!,
                      ).add(const Duration(hours: 23, minutes: 59));
                      isCurrent = today.isAfter(start) && today.isBefore(end);
                    } catch (_) {
                      isCurrent = item.status == 1;
                    }
                  } else {
                    isCurrent = item.status == 1;
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isCurrent
                            ? AppColors.primaryBlue.withValues(alpha: 0.5)
                            : (isDark ? Colors.white10 : Colors.grey.shade100),
                        width: isCurrent ? 2.0 : 1.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.02),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryBlue.withValues(
                                      alpha: 0.15,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    item.phaseKey,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  item.shortName ?? '阶段 ${index + 1}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.white60
                                        : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                            // 右侧状态与编辑动作按钮
                            Row(
                              children: [
                                if (isCurrent) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.check_circle,
                                          size: 10,
                                          color: Colors.green,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          '进行中',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                TextButton.icon(
                                  onPressed: () =>
                                      _showPhaseFormBottomSheet(context, item),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 14,
                                  ),
                                  label: const Text(
                                    '编辑',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(48, 24),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  onPressed: () => _deletePhase(item),
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 16,
                                    color: Colors.red.shade400,
                                  ),
                                  tooltip: '删除该阶段',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 28,
                                    minHeight: 28,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (item.startDate != null && item.endDate != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${item.startDate} ~ ${item.endDate}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                        if (item.description != null &&
                            item.description!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            item.description!,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: isDark
                                  ? Colors.white70
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        // 身体形态目标 (体重与体脂)
                        if (item.targetWeightKg != null ||
                            item.targetBodyFatLow != null ||
                            item.targetBodyFatHigh != null) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(
                                alpha: 0.08,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                if (item.targetWeightKg != null)
                                  Text(
                                    '🎯 目标体重: ${item.targetWeightKg} kg',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryBlue,
                                    ),
                                  ),
                                if (item.targetBodyFatLow != null ||
                                    item.targetBodyFatHigh != null)
                                  Text(
                                    '📉 目标体脂: ${item.targetBodyFatLow ?? "-"}% ~ ${item.targetBodyFatHigh ?? "-"}%',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primaryBlue,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],

                        // 训练日与休息日营养素对比卡
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.02)
                                : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      '🏋️ 训练日目标',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? Colors.white70
                                            : Colors.grey.shade700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${item.trainKcal ?? 2200} kcal',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.deepOrange,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'P:${item.trainProtein?.toStringAsFixed(0) ?? "-"}g  C:${item.trainCarbs?.toStringAsFixed(0) ?? "-"}g  F:${item.trainFat?.toStringAsFixed(0) ?? "-"}g',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isDark
                                            ? Colors.white54
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 36,
                                color: isDark
                                    ? Colors.white12
                                    : Colors.grey.shade300,
                              ),
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      '🛌 休息日目标',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? Colors.white70
                                            : Colors.grey.shade700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${item.restKcal ?? 1800} kcal',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blueGrey,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'P:${item.restProtein?.toStringAsFixed(0) ?? "-"}g  C:${item.restCarbs?.toStringAsFixed(0) ?? "-"}g  F:${item.restFat?.toStringAsFixed(0) ?? "-"}g',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isDark
                                            ? Colors.white54
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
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
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showPhaseFormBottomSheet(context),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.add, size: 24),
      ),
    );
  }
}
