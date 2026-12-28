// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sales_summary.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SalesSummary _$SalesSummaryFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'days',
      'since',
      'sales',
      'customers',
      'grossAmount',
      'discountAmount',
      'netAmount',
      'points',
      'topProducts',
      'daily',
    ],
  );
  return SalesSummary(
    days: SalesSummary._read_days(json['days']),
    since: SalesSummary._read_since(json['since']),
    sales: SalesSummary._read_sales(json['sales']),
    customers: SalesSummary._read_customers(json['customers']),
    grossAmount: SalesSummary._read_grossAmount(json['grossAmount']),
    discountAmount: SalesSummary._read_discountAmount(json['discountAmount']),
    netAmount: SalesSummary._read_netAmount(json['netAmount']),
    points: SalesSummary._read_points(json['points']),
    topProducts: (json['topProducts'] as List<dynamic>?)
        ?.map((e) => TopProductView.fromJson(e as Map<String, dynamic>))
        .toList(),
    daily: (json['daily'] as List<dynamic>?)
        ?.map((e) => DailySalesView.fromJson(e as Map<String, dynamic>))
        .toList(),
    additionalProperties:
        SalesSummary._extras(json, 'additionalProperties') == null
        ? const {}
        : SalesSummary._readExtras(
            SalesSummary._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$SalesSummaryToJson(SalesSummary instance) =>
    <String, dynamic>{
      'days': ?SalesSummary._write_days(instance.days),
      'since': ?SalesSummary._write_since(instance.since),
      'sales': ?SalesSummary._write_sales(instance.sales),
      'customers': ?SalesSummary._write_customers(instance.customers),
      'grossAmount': ?SalesSummary._write_grossAmount(instance.grossAmount),
      'discountAmount': ?SalesSummary._write_discountAmount(
        instance.discountAmount,
      ),
      'netAmount': ?SalesSummary._write_netAmount(instance.netAmount),
      'points': ?SalesSummary._write_points(instance.points),
      'topProducts': ?instance.topProducts?.map((e) => e.toJson()).toList(),
      'daily': ?instance.daily?.map((e) => e.toJson()).toList(),
    };
