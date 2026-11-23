import 'package:flutter/material.dart';
import '../../data/admin_repository.dart';
import '../records/record_register_screen.dart';
import '../records/records_model.dart';

class AccountDeletionsScreen extends StatelessWidget {
  const AccountDeletionsScreen({
    super.key,
    required this.repository,
    this.initialStatus = 'pending',
  });
  final AdminRepository repository;
  final String initialStatus;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('طلبات حذف الحساب')),
    body: RecordRegisterScreen(
      repository: repository,
      kind: RecordKind.deletions,
      initialStatus: initialStatus,
    ),
  );
}
