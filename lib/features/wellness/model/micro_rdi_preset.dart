/// 微量元素 RDI (推荐摄入量) 配置模型
class MicroRDIPreset {
  final String label;
  final String unit;
  final double rdi;
  final String category; // 'vitamin' | 'mineral' | 'fatty_acid' | 'other'
  final String apiKey; // json 中的 key

  const MicroRDIPreset({
    required this.label,
    required this.unit,
    required this.rdi,
    required this.category,
    required this.apiKey,
  });
}

const List<MicroRDIPreset> rdiPresets = [
  MicroRDIPreset(
    label: '维A',
    unit: 'μg',
    rdi: 800,
    category: 'vitamin',
    apiKey: 'A',
  ),
  MicroRDIPreset(
    label: 'B1',
    unit: 'mg',
    rdi: 1.4,
    category: 'vitamin',
    apiKey: 'B1',
  ),
  MicroRDIPreset(
    label: 'B2',
    unit: 'mg',
    rdi: 1.4,
    category: 'vitamin',
    apiKey: 'B2',
  ),
  MicroRDIPreset(
    label: 'B6',
    unit: 'mg',
    rdi: 1.4,
    category: 'vitamin',
    apiKey: 'B6',
  ),
  MicroRDIPreset(
    label: 'B12',
    unit: 'μg',
    rdi: 2.4,
    category: 'vitamin',
    apiKey: 'B12',
  ),
  MicroRDIPreset(
    label: '维C',
    unit: 'mg',
    rdi: 200,
    category: 'vitamin',
    apiKey: 'C',
  ),
  MicroRDIPreset(
    label: '维D',
    unit: 'μg',
    rdi: 20,
    category: 'vitamin',
    apiKey: 'D',
  ),
  MicroRDIPreset(
    label: '维E',
    unit: 'mg',
    rdi: 14,
    category: 'vitamin',
    apiKey: 'E',
  ),
  MicroRDIPreset(
    label: '钙',
    unit: 'mg',
    rdi: 800,
    category: 'mineral',
    apiKey: '钙',
  ),
  MicroRDIPreset(
    label: '铁',
    unit: 'mg',
    rdi: 12,
    category: 'mineral',
    apiKey: '铁',
  ),
  MicroRDIPreset(
    label: '锌',
    unit: 'mg',
    rdi: 15,
    category: 'mineral',
    apiKey: '锌',
  ),
  MicroRDIPreset(
    label: '镁',
    unit: 'mg',
    rdi: 420,
    category: 'mineral',
    apiKey: '镁',
  ),
  MicroRDIPreset(
    label: '钾',
    unit: 'mg',
    rdi: 3500,
    category: 'mineral',
    apiKey: '钾',
  ),
  MicroRDIPreset(
    label: '钠',
    unit: 'mg',
    rdi: 3500,
    category: 'mineral',
    apiKey: '钠',
  ),
  MicroRDIPreset(
    label: 'Ω3',
    unit: 'mg',
    rdi: 2500,
    category: 'fatty_acid',
    apiKey: 'omega3',
  ),
  MicroRDIPreset(
    label: 'Ω6',
    unit: 'mg',
    rdi: 17000,
    category: 'fatty_acid',
    apiKey: 'omega6',
  ),
  MicroRDIPreset(
    label: '纤维',
    unit: 'g',
    rdi: 25,
    category: 'other',
    apiKey: 'fiber',
  ),
  MicroRDIPreset(
    label: '磷',
    unit: 'mg',
    rdi: 720,
    category: 'mineral',
    apiKey: '磷',
  ),
  MicroRDIPreset(
    label: '硒',
    unit: 'μg',
    rdi: 60,
    category: 'mineral',
    apiKey: '硒',
  ),
  MicroRDIPreset(
    label: '锰',
    unit: 'mg',
    rdi: 2.3,
    category: 'mineral',
    apiKey: '锰',
  ),
];
