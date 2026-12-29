import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/features/sales/domain/sales_line_groups.dart';
import 'package:accounting_software/app/features/sales/presentation/cubit/sales_return_cubit.dart';
import 'sales_product_group.dart';
import 'sales_return_line_card.dart';

List<Widget> salesReturnLines(SalesReturnCubit cubit, SalesReturnState state) {
  final groups = groupSalesLines(
    cubit.context.lines,
    identity: (line) => (line.productId, line.id),
  );

  return [
    for (final lines in groups)
      if (lines.length == 1)
        SalesReturnLineCard(
          key: ValueKey(lines.single.id),
          line: lines.single,
          cubit: cubit,
          state: state,
        )
      else
        SalesProductGroup(
          key: ValueKey(('product', lines.first.productId)),
          name: lines.first.product,
          lineCount: lines.length,
          selectedQuantities: {
            for (final line in lines)
              if (state.items[line.id] case final item?) line.id: item.quantity,
          },
          children: [
            for (final line in lines)
              SalesReturnLineCard(
                key: ValueKey(line.id),
                line: line,
                cubit: cubit,
                state: state,
                insideGroup: true,
              ),
          ],
        ),
  ];
}
