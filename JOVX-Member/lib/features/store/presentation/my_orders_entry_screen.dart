import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import 'store_controller.dart';
import 'store_orders_screen.dart';
import '../../grocery/presentation/grocery_orders_screen.dart';

/// Standalone member entry-point for Orders + Fulfillment.
/// It intentionally avoids loading the full Store catalog.
class MyOrdersEntryScreen extends StatefulWidget {
  final JovxController controller;
  final String? initialOrderId;

  const MyOrdersEntryScreen({
    super.key,
    required this.controller,
    this.initialOrderId,
  });

  @override
  State<MyOrdersEntryScreen> createState() => _MyOrdersEntryScreenState();
}

class _MyOrdersEntryScreenState extends State<MyOrdersEntryScreen> {
  late final JovxStoreController store;

  @override
  void initState() {
    super.initState();
    store = JovxStoreController.shared(app: widget.controller);
  }


  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('طلباتي'),
        bottom: const TabBar(tabs: [Tab(text: 'المتجر'), Tab(text: 'دكان الحارة')]),
      ),
      body: TabBarView(children: [
        StoreOrdersScreen(store: store, initialOrderId: widget.initialOrderId, embedded: true),
        const GroceryOrdersScreen(embedded: true),
      ]),
    ),
  );
}
