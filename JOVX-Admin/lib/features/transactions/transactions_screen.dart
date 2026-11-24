import 'package:flutter/material.dart';
import '../../data/admin_repository.dart';
import '../records/record_register_screen.dart';
import '../records/records_model.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key, required this.repository});
  final AdminRepository repository;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('العمليات المالية')),
    body: RecordRegisterScreen(
      repository: repository,
      kind: RecordKind.transactions,
    ),
  );
}
