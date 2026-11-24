import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/location/jovx_location.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
void main(){
 test('coordinate validation rejects incomplete and nonfinite fixes',(){
  expect(validCoordinates(36.5,40.7),true);
  expect(validCoordinates(null,40),false);
  expect(validCoordinates(91,40),false);
  expect(validCoordinates(36,double.nan),false);
  expect(validCoordinates(0,0),true);
 });
 test('invalid partner coordinate pair cannot enter distance calculations',(){
  final b=PartnerBranch.fromJson({'latitude':95,'longitude':40});
  expect(b.latitude,isNull);expect(b.longitude,isNull);
 });
}
