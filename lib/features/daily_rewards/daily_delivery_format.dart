String dailyDeliveryError(Object e) {
  final code = ''; // Generic admin errors avoid exposing server details.
  return switch (code) {
    'DELIVERY_FORBIDDEN' => 'تسليم الجوائز متاح لإدارة جوفاكس فقط.',
    'DELIVERY_TOKEN_INVALID' =>
      'رمز الاستلام غير صحيح. استخدم الرمز الجديد من شاشة الجائزة.',
    'DELIVERY_TOKEN_EXPIRED' =>
      'انتهت صلاحية الرمز أو الجائزة. حدّث الرمز من تطبيق الزبون.',
    'DELIVERY_EXPIRED' => 'انتهت مهلة استلام الجائزة. راجع الإدارة.',
    'DELIVERY_ALREADY_DELIVERED' => 'تم استلام هذه الجائزة سابقاً.',
    'DELIVERY_UNASSIGNED' => 'بانتظار تحديد جهة الاستلام من الإدارة.',
    'DELIVERY_PARTNER_INACTIVE' => 'جهة الاستلام متوقفة حالياً. راجع الإدارة.',
    _ => 'تعذر إتمام الطلب. تحقق من الاتصال ثم أعد المحاولة.',
  };
}

String dailyDeliveryState(Map<String, dynamic> item) => switch (item['state']) {
  'delivered' => 'تم الاستلام',
  'expired' => 'انتهت مهلة الاستلام',
  'unassigned' => 'بانتظار تحديد جهة الاستلام',
  _ => 'جاهزة للاستلام',
};
String dailyDeliveryDate(dynamic value) {
  final date = DateTime.tryParse(
    '$value',
  )?.toUtc().add(const Duration(hours: 3));
  if (date == null) return 'لم تُحدد بعد';
  return '${date.year}/${date.month}/${date.day} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} (سوريا)';
}
