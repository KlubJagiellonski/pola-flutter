import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:pola_flutter/models/company_choice.dart';

part 'product_search_response.g.dart';

@JsonSerializable(explicitToJson: true)
class ProductSearchResponse extends Equatable {
  final String? nextPageToken;
  final List<ProductSearchItem> products;
  final int totalItems;

  const ProductSearchResponse({
    required this.nextPageToken,
    required this.products,
    required this.totalItems,
  });

  factory ProductSearchResponse.fromJson(Map<String, dynamic> json) =>
      _$ProductSearchResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ProductSearchResponseToJson(this);

  @override
  List<Object?> get props => [nextPageToken, products, totalItems];
}

@JsonSerializable(explicitToJson: true)
class ProductSearchItem extends Equatable {
  final String name;
  final String code;
  final ProductSearchCompany? company;
  final ProductSearchBrand? brand;
  final List<String> additionalCompanyNames;

  const ProductSearchItem({
    required this.name,
    required this.code,
    this.company,
    this.brand,
    this.additionalCompanyNames = const [],
  });

  factory ProductSearchItem.fromJson(Map<String, dynamic> json) =>
      _$ProductSearchItemFromJson(json);

  Map<String, dynamic> toJson() => _$ProductSearchItemToJson(this);

  Iterable<String> get companyNames sync* {
    if (company case final primary?) yield primary.name;
    yield* additionalCompanyNames;
  }

  ProductSearchItem withCompanyNames(Iterable<String?> names) {
    final additional = {
      for (final name in names.nonNulls)
        if (name.trim().isNotEmpty) companyKey(name): name,
    }..remove(companyKey(company?.name ?? ''));
    return ProductSearchItem(
      name: name,
      code: code,
      company: company,
      brand: brand,
      additionalCompanyNames: additional.values.toList(growable: false),
    );
  }

  String get subtitle {
    if (additionalCompanyNames.isNotEmpty) {
      return companyNames.where((name) => name.trim().isNotEmpty).join(' · ');
    }
    final companyName = company?.name;
    if (companyName != null && companyName.isNotEmpty) {
      return companyName;
    }

    final brandName = brand?.name;
    if (brandName != null && brandName.isNotEmpty) {
      return brandName;
    }

    return code;
  }

  int? get score => company?.score;

  @override
  List<Object?> get props => [
    name,
    code,
    company,
    brand,
    additionalCompanyNames,
  ];
}

@JsonSerializable()
class ProductSearchCompany extends Equatable {
  final String name;
  final int? score;

  const ProductSearchCompany({required this.name, required this.score});

  factory ProductSearchCompany.fromJson(Map<String, dynamic> json) =>
      _$ProductSearchCompanyFromJson(json);

  Map<String, dynamic> toJson() => _$ProductSearchCompanyToJson(this);

  @override
  List<Object?> get props => [name, score];
}

@JsonSerializable()
class ProductSearchBrand extends Equatable {
  final String name;

  const ProductSearchBrand({required this.name});

  factory ProductSearchBrand.fromJson(Map<String, dynamic> json) =>
      _$ProductSearchBrandFromJson(json);

  Map<String, dynamic> toJson() => _$ProductSearchBrandToJson(this);

  @override
  List<Object?> get props => [name];
}
