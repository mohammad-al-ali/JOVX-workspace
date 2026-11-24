// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'abilities.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Abilities _$AbilitiesFromJson(Map<String, dynamic> json) {
  $checkKeys(
    json,
    disallowNullValues: const [
      'scan',
      'sellProducts',
      'freeSale',
      'readOwnSales',
      'readStoreSales',
      'reports',
    ],
  );
  return Abilities(
    scan: json['scan'] as bool?,
    sellProducts: json['sellProducts'] as bool?,
    freeSale: json['freeSale'] as bool?,
    readOwnSales: json['readOwnSales'] as bool?,
    readStoreSales: json['readStoreSales'] as bool?,
    reports: json['reports'] as bool?,
    additionalProperties:
        Abilities._extras(json, 'additionalProperties') == null
        ? const {}
        : Abilities._readExtras(
            Abilities._extras(json, 'additionalProperties'),
          ),
  );
}

Map<String, dynamic> _$AbilitiesToJson(Abilities instance) => <String, dynamic>{
  'scan': ?instance.scan,
  'sellProducts': ?instance.sellProducts,
  'freeSale': ?instance.freeSale,
  'readOwnSales': ?instance.readOwnSales,
  'readStoreSales': ?instance.readStoreSales,
  'reports': ?instance.reports,
};
