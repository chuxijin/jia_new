import 'package:equatable/equatable.dart';

/// API 统一响应模型
/// 对应后端的 ResponseModel
class ApiResponse<T> extends Equatable {

  const ApiResponse({
    required this.code,
    required this.message,
    this.data,
  });

  /// 从 JSON 解析
  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic)? fromJsonT,
  ) {
    return ApiResponse(
      code: json['code'] as int? ?? 0,
      message: json['msg'] as String? ?? '',
      data: json['data'] != null && fromJsonT != null
          ? fromJsonT(json['data'])
          : json['data'] as T?,
    );
  }
  /// 状态码
  final int code;

  /// 消息
  final String message;

  /// 数据
  final T? data;

  /// 是否成功
  bool get isSuccess => code == 200;

  @override
  List<Object?> get props => [code, message, data];
}

/// 分页响应模型
class PaginatedResponse<T> extends Equatable {

  const PaginatedResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.size,
    required this.pages,
  });

  /// 从 JSON 解析
  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonT,
  ) {
    final itemsList =
        (json['items'] as List<dynamic>?)
            ?.map((e) => fromJsonT(e as Map<String, dynamic>))
            .toList() ??
        [];

    return PaginatedResponse(
      items: itemsList,
      total: json['total'] as int? ?? 0,
      page: json['page'] as int? ?? 1,
      size: json['size'] as int? ?? 20,
      pages: json['pages'] as int? ?? 1,
    );
  }
  /// 数据列表
  final List<T> items;

  /// 总数
  final int total;

  /// 当前页
  final int page;

  /// 每页数量
  final int size;

  /// 总页数
  final int pages;

  @override
  List<Object?> get props => [items, total, page, size, pages];
}
