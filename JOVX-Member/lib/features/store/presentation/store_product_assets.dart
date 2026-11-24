
String storeDefaultProductAsset(String productCode) {
  const supported = <String>{
    'SIWA-ESPRESSO-001',
    'SIWA-AMERICANO-001',
    'SIWA-CAPPUCCINO-001',
    'SIWA-LATTE-001',
    'SIWA-SPANISH-LATTE-001',
    'SIWA-MOCHA-001',
    'SIWA-ICED-LATTE-001',
    'SIWA-CHEESECAKE-001',
    'SIWA-CHOCOLATE-CAKE-001',
    'SIWA-CROISSANT-001',
  };

  final code = productCode.trim().toUpperCase();
  if (!supported.contains(code)) return '';
  return 'assets/store/siwa/$code.jpg';
}

String partnerProductDefaultAsset(Map<String, dynamic> product) {
  final code = (product['public_code'] ?? '').toString();
  return storeDefaultProductAsset(code);
}
