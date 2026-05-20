import 'package:equatable/equatable.dart';

import 'package:jia/core/constants/status_constants.dart';

/// 物品模型
class Item extends Equatable {
  /// 创建物品实例
  Item({
    required this.name,
    this.id,
    this.category,
    this.quantity = 1,
    this.standardQuantity = 1,
    this.consumeDays,
    this.expireDate,
    this.description,
    String? status,
    this.location,
    this.acquiredDate,
    this.price,
    this.disposalMethod,
    this.imagePath,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : status = status ?? StatusConstants.calculate(quantity, standardQuantity),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// 从 API JSON 创建物品
  factory Item.fromJson(Map<String, dynamic> json) {
    // 解析价格（可能是 num、String 或 null）
    double? parsePrice(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value);
      return null;
    }

    // 解析日期时间
    DateTime parseDateTime(dynamic value) {
      if (value == null) return DateTime.now();
      final str = value.toString().replaceFirst(' ', 'T');
      return DateTime.tryParse(str) ?? DateTime.now();
    }

    return Item(
      id: json['id'] as int?,
      name: json['name'] as String,
      category: json['category'] as String?,
      quantity: json['quantity'] as int? ?? 1,
      standardQuantity: json['standard_quantity'] as int? ?? 1,
      consumeDays: json['consume_days'] as int?,
      expireDate: json['expire_date'] as String?,
      description: json['description'] as String?,
      status: json['status'] as String?,
      location: json['location'] as String?,
      acquiredDate: json['acquired_date'] as String?,
      price: parsePrice(json['price']),
      disposalMethod: json['disposal_method'] as String?,
      imagePath: json['image_path'] as String?,
      notes: json['notes'] as String?,
      createdAt: parseDateTime(json['created_time']),
      updatedAt: parseDateTime(json['updated_time']),
    );
  }

  /// 从本地数据库 Map 创建物品（兼容旧代码）
  factory Item.fromMap(Map<String, dynamic> map) {
    final quantity = map['quantity'] as int? ?? 1;
    final standardQuantity = map['standard_quantity'] as int? ?? 1;
    return Item(
      id: map['id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String?,
      quantity: quantity,
      standardQuantity: standardQuantity,
      consumeDays: map['consume_days'] as int?,
      expireDate: map['expire_date'] as String?,
      description: map['description'] as String?,
      status:
          map['status'] as String? ??
          StatusConstants.calculate(quantity, standardQuantity),
      location: map['location'] as String?,
      acquiredDate: map['acquired_date'] as String?,
      price: map['price'] as double?,
      disposalMethod: map['disposal_method'] as String?,
      imagePath: map['image_path'] as String?,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.parse(map['updated_at'] as String)
          : DateTime.now(),
    );
  }

  /// 物品 ID
  final int? id;

  /// 物品名称
  final String name;

  /// 分类
  final String? category;

  /// 当前数量
  final int quantity;

  /// 标准数量
  final int standardQuantity;

  /// 消耗周期（天）
  final int? consumeDays;

  /// 保质期（到期日期）
  final String? expireDate;

  /// 描述
  final String? description;

  /// 状态
  final String status;

  /// 存放位置
  final String? location;

  /// 购入日期
  final String? acquiredDate;

  /// 价格
  final double? price;

  /// 处置方式
  final String? disposalMethod;

  /// 图片路径
  final String? imagePath;

  /// 备注
  final String? notes;

  /// 创建时间
  final DateTime createdAt;

  /// 更新时间
  final DateTime updatedAt;

  /// 转换为 API JSON
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'quantity': quantity,
      'standard_quantity': standardQuantity,
      'consume_days': consumeDays,
      'expire_date': expireDate,
      'description': description,
      'location': location,
      'acquired_date': acquiredDate,
      'price': price,
      'disposal_method': disposalMethod,
      'image_path': imagePath,
      'notes': notes,
    };
  }

  /// 转换为本地数据库 Map（兼容旧代码）
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'quantity': quantity,
      'standard_quantity': standardQuantity,
      'consume_days': consumeDays,
      'expire_date': expireDate,
      'description': description,
      'status': status,
      'location': location,
      'acquired_date': acquiredDate,
      'price': price,
      'disposal_method': disposalMethod,
      'image_path': imagePath,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// 复制并修改
  Item copyWith({
    int? id,
    String? name,
    String? category,
    int? quantity,
    int? standardQuantity,
    int? consumeDays,
    String? expireDate,
    String? description,
    String? status,
    String? location,
    String? acquiredDate,
    double? price,
    String? disposalMethod,
    String? imagePath,
    String? notes,
  }) {
    return Item(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      standardQuantity: standardQuantity ?? this.standardQuantity,
      consumeDays: consumeDays ?? this.consumeDays,
      expireDate: expireDate ?? this.expireDate,
      description: description ?? this.description,
      status: status,
      location: location ?? this.location,
      acquiredDate: acquiredDate ?? this.acquiredDate,
      price: price ?? this.price,
      disposalMethod: disposalMethod ?? this.disposalMethod,
      imagePath: imagePath ?? this.imagePath,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  /// 是否即将过期（7天内）
  bool get isExpiringSoon {
    if (expireDate == null) return false;
    try {
      final date = DateTime.parse(expireDate!);
      final now = DateTime.now();
      final difference = date.difference(now).inDays;
      return difference >= 0 && difference <= 7;
    } on FormatException catch (_) {
      return false;
    }
  }

  /// 是否已过期
  bool get isExpired {
    if (expireDate == null) return false;
    try {
      final date = DateTime.parse(expireDate!);
      final now = DateTime.now();
      // 忽略时分秒，只比较日期
      final today = DateTime(now.year, now.month, now.day);
      final expire = DateTime(date.year, date.month, date.day);
      return expire.isBefore(today);
    } on FormatException catch (_) {
      return false;
    }
  }

  @override
  List<Object?> get props => [
    id,
    name,
    category,
    quantity,
    standardQuantity,
    consumeDays,
    expireDate,
    description,
    status,
    location,
    acquiredDate,
    price,
    disposalMethod,
    imagePath,
    notes,
    createdAt,
    updatedAt,
  ];
}
