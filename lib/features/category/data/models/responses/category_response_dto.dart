class CategoryResponseDto {
  final bool? success;
  final List<CategoryData>? data;

  const CategoryResponseDto({this.success, this.data});

  factory CategoryResponseDto.fromJson(Map<String, dynamic> json) {
    return CategoryResponseDto(
      success: json['success'],
      data: (json['data'] as List?)
          ?.map((e) => CategoryData.fromJson(e))
          .toList(),
    );
  }
}

class CategoryData {
  final String? id;
  final String? tenant;
  final String? parent;
  final String? name;
  final String? description;
  final String? image;
  final String? thumbnailUrl;
  final bool? isActive;
  final int? sortOrder;
  final int? productCount;
  final List<CategoryData>? children;
  final String? createdAt;
  final String? updatedAt;

  /// Dollar pricing: own profit % (null = inherit) and the permanent
  /// "don't follow the rate" switch.
  final String? fxMarginPct;
  final bool fxExcluded;

  const CategoryData({
    this.id,
    this.tenant,
    this.parent,
    this.name,
    this.description,
    this.image,
    this.thumbnailUrl,
    this.isActive,
    this.sortOrder,
    this.productCount,
    this.children,
    this.createdAt,
    this.updatedAt,
    this.fxMarginPct,
    this.fxExcluded = false,
  });

  factory CategoryData.fromJson(Map<String, dynamic> json) {
    return CategoryData(
      id: json['id'],
      tenant: json['tenant'],
      parent: json['parent'],
      name: json['name'],
      description: json['description'],
      image: json['image']?.toString(),
      thumbnailUrl: json['thumbnail_url']?.toString(),
      isActive: json['is_active'],
      sortOrder: json['sort_order'],
      productCount: (json['product_count'] as num?)?.toInt(),
      children: (json['children'] as List?)
          ?.map((e) => CategoryData.fromJson(e))
          .toList(),
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
      fxMarginPct: json['fx_margin_pct']?.toString(),
      fxExcluded: json['fx_excluded'] == true,
    );
  }

  CategoryData copyWith({
    String? name,
    String? description,
    bool? isActive,
    int? sortOrder,
    int? productCount,
    List<CategoryData>? children,
  }) {
    return CategoryData(
      id: id,
      tenant: tenant,
      parent: parent,
      name: name ?? this.name,
      description: description ?? this.description,
      image: image,
      thumbnailUrl: thumbnailUrl,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      productCount: productCount ?? this.productCount,
      children: children ?? this.children,
      createdAt: createdAt,
      updatedAt: updatedAt,
      fxMarginPct: fxMarginPct,
      fxExcluded: fxExcluded,
    );
  }
}
