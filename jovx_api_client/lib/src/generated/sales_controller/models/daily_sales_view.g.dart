// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_sales_view.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DailySalesView _$DailySalesViewFromJson(Map<String, dynamic> json) {
  $checkKeys(json, disallowNullValues: const ['date', 'sales', 'netAmount']);
  return DailySalesView(
    date: json['date'] as String?,
    sales: DailySalesView._read_sales(json['sales']),
    netAmount: DailySalesView._read_netAmount(json['netAmount']),
    additionalProperties:
        DailySalesView._extras(json, 'additionalProperties') == null
        ? const {}
        : DailySalesView._readExtras(
            DailySalesView._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$DailySalesViewToJson(DailySalesView instance) =>
    <String, dynamic>{
      'date': ?instance.date,
      'sales': ?DailySalesView._write_sales(instance.sales),
      'netAmount': ?DailySalesView._write_netAmount(instance.netAmount),
    };
