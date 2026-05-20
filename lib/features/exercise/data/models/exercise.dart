class Exercise {

  const Exercise({
    required this.id,
    required this.nameZh,
    required this.nameEn,
    required this.category,
    this.difficulty,
    this.mechanic,
    this.force,
    this.equipment,
    this.metValue,
    this.primaryMuscles,
    this.secondaryMuscles,
    this.images,
    this.instructions,
    this.instructionsEn,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      id: json['id'] as int,
      nameZh: json['name_zh'] as String,
      nameEn: json['name_en'] as String,
      category: json['category'] as String,
      difficulty: json['difficulty'] as String?,
      mechanic: json['mechanic'] as String?,
      force: json['force'] as String?,
      equipment: json['equipment'] as String?,
      metValue: (json['met_value'] as num?)?.toDouble(),
      primaryMuscles: (json['primary_muscles'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      secondaryMuscles: (json['secondary_muscles'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      images: (json['images'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      instructions: (json['instructions'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      instructionsEn: (json['instructions_en'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );
  }
  final int id;
  final String nameZh;
  final String nameEn;
  final String category;
  final String? difficulty;
  final String? mechanic;
  final String? force;
  final String? equipment;
  final double? metValue;
  final List<String>? primaryMuscles;
  final List<String>? secondaryMuscles;
  final List<String>? images;
  final List<String>? instructions;
  final List<String>? instructionsEn;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_zh': nameZh,
      'name_en': nameEn,
      'category': category,
      'difficulty': difficulty,
      'mechanic': mechanic,
      'force': force,
      'equipment': equipment,
      'met_value': metValue,
      'primary_muscles': primaryMuscles,
      'secondary_muscles': secondaryMuscles,
      'images': images,
      'instructions': instructions,
      'instructions_en': instructionsEn,
    };
  }
}
