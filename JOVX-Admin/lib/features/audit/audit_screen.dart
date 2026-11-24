import 'package:flutter/material.dart';
import '../../data/admin_repository.dart';
import '../records/record_register_screen.dart';
import '../records/records_model.dart';

class AuditScreen extends StatelessWidget {
  const AuditScreen({super.key, required this.repository});
  final AdminRepository repository;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('سجل التدقيق')),
    body: RecordRegisterScreen(repository: repository, kind: RecordKind.audit),
  );
}
