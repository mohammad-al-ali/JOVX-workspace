import 'package:flutter/material.dart';

import '../../../core/utils/admin_utils.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/card_stock.dart';
import 'card_strings.dart';

/// One printed card of the stock: its code, batch, dates and status.
class CardStockRow extends StatelessWidget {
  const CardStockRow({super.key, required this.card});

  final StockCard card;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(
      leading: const CircleAvatar(child: Icon(Icons.credit_card_outlined)),
      title: _CardCode(value: card.code),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (card.batchLabel.isNotEmpty)
            Text(CardStrings.batch(card.batchLabel)),
          if (card.registeredAt != null)
            Text(CardStrings.registeredAt(dateText(card.registeredAt))),
          if (card.assignedAt != null)
            Text(CardStrings.assignedAt(dateText(card.assignedAt))),
          if (card.suspendedAt != null)
            Text(CardStrings.suspendedAt(dateText(card.suspendedAt))),
        ],
      ),
      trailing: AdminStatusChip(switch (card.status) {
        CardStatus.inStock => 'ready',
        CardStatus.assigned => 'claimed',
        CardStatus.suspended => 'blocked',
        CardStatus.unknown => 'unknown',
      }, label: CardStrings.status(card.status)),
    ),
  );
}

/// The code on one line, shrunk to fit: a wrapped code is misread.
class _CardCode extends StatelessWidget {
  const _CardCode({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SizedBox(
      width: constraints.maxWidth,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          value,
          maxLines: 1,
          softWrap: false,
          textDirection: TextDirection.ltr,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    ),
  );
}
