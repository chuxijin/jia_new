class Food {

  const Food({
    required this.id,
    required this.name,
    this.alias,
    this.description,
    this.categoryId,
    this.imagePath,
    this.barcode,
    this.servingSize = 100.0,
    this.servingUnit = 'g',
    this.energy,
    this.protein,
    this.carbohydrate,
    this.fat,
    this.water,
    this.fiber,
    this.ash,
    this.vitaminA,
    this.carotene,
    this.retinolEq,
    this.vitaminB1,
    this.vitaminB2,
    this.niacin,
    this.vitaminC,
    this.vitaminE,
    this.potassium,
    this.sodium,
    this.calcium,
    this.magnesium,
    this.iron,
    this.manganese,
    this.zinc,
    this.copper,
    this.phosphorus,
    this.selenium,
  });

  factory Food.fromJson(Map<String, dynamic> json) {
    return Food(
      id: json['id'] as int,
      name: json['name'] as String,
      alias: json['alias'] as String?,
      description: json['description'] as String?,
      categoryId: json['category_id'] as int?,
      imagePath: json['image_path'] as String?,
      barcode: json['barcode'] as String?,
      servingSize: (json['serving_size'] as num?)?.toDouble() ?? 100.0,
      servingUnit: json['serving_unit'] as String? ?? 'g',
      energy: (json['energy'] as num?)?.toDouble(),
      protein: (json['protein'] as num?)?.toDouble(),
      carbohydrate: (json['carbohydrate'] as num?)?.toDouble(),
      fat: (json['fat'] as num?)?.toDouble(),
      water: (json['water'] as num?)?.toDouble(),
      fiber: (json['fiber'] as num?)?.toDouble(),
      ash: (json['ash'] as num?)?.toDouble(),
      vitaminA: (json['vitamin_a'] as num?)?.toDouble(),
      carotene: (json['carotene'] as num?)?.toDouble(),
      retinolEq: (json['retinol_eq'] as num?)?.toDouble(),
      vitaminB1: (json['vitamin_b1'] as num?)?.toDouble(),
      vitaminB2: (json['vitamin_b2'] as num?)?.toDouble(),
      niacin: (json['niacin'] as num?)?.toDouble(),
      vitaminC: (json['vitamin_c'] as num?)?.toDouble(),
      vitaminE: (json['vitamin_e'] as num?)?.toDouble(),
      potassium: (json['potassium'] as num?)?.toDouble(),
      sodium: (json['sodium'] as num?)?.toDouble(),
      calcium: (json['calcium'] as num?)?.toDouble(),
      magnesium: (json['magnesium'] as num?)?.toDouble(),
      iron: (json['iron'] as num?)?.toDouble(),
      manganese: (json['manganese'] as num?)?.toDouble(),
      zinc: (json['zinc'] as num?)?.toDouble(),
      copper: (json['copper'] as num?)?.toDouble(),
      phosphorus: (json['phosphorus'] as num?)?.toDouble(),
      selenium: (json['selenium'] as num?)?.toDouble(),
    );
  }
  final int id;
  final String name;
  final String? alias;
  final String? description;
  final int? categoryId;
  final String? imagePath;
  final String? barcode;

  // === 规格信息 ===
  final double servingSize;
  final String servingUnit;

  // === 营养素 ===
  final double? energy;
  final double? protein;
  final double? carbohydrate;
  final double? fat;
  final double? water;
  final double? fiber;
  final double? ash;

  // === 维生素 ===
  final double? vitaminA;
  final double? carotene;
  final double? retinolEq;
  final double? vitaminB1;
  final double? vitaminB2;
  final double? niacin;
  final double? vitaminC;
  final double? vitaminE;

  // === 矿物质 ===
  final double? potassium;
  final double? sodium;
  final double? calcium;
  final double? magnesium;
  final double? iron;
  final double? manganese;
  final double? zinc;
  final double? copper;
  final double? phosphorus;
  final double? selenium;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'alias': alias,
      'description': description,
      'category_id': categoryId,
      'image_path': imagePath,
      'barcode': barcode,
      'serving_size': servingSize,
      'serving_unit': servingUnit,
      'energy': energy,
      'protein': protein,
      'carbohydrate': carbohydrate,
      'fat': fat,
      'water': water,
      'fiber': fiber,
      'ash': ash,
      'vitamin_a': vitaminA,
      'carotene': carotene,
      'retinol_eq': retinolEq,
      'vitamin_b1': vitaminB1,
      'vitamin_b2': vitaminB2,
      'niacin': niacin,
      'vitamin_c': vitaminC,
      'vitamin_e': vitaminE,
      'potassium': potassium,
      'sodium': sodium,
      'calcium': calcium,
      'magnesium': magnesium,
      'iron': iron,
      'manganese': manganese,
      'zinc': zinc,
      'copper': copper,
      'phosphorus': phosphorus,
      'selenium': selenium,
    };
  }
}
