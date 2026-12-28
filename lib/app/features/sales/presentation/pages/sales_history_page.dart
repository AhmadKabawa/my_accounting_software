import 'package:flutter/widgets.dart';

import 'package:accounting_software/app/core/presentation/widgets/crud_list/crud_list_screen.dart';
import 'package:accounting_software/app/features/sales/presentation/sales_list_config.dart';
import 'package:accounting_software/app/features/sales/presentation/routing/sales_routes.dart';

class SalesHistoryPage extends StatefulWidget {
  const SalesHistoryPage({super.key, this.pos});

  final SalesPosEntry? pos;

  @override
  State<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends State<SalesHistoryPage> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) => CrudListScreen(
    key: ValueKey(_selected),
    config: salesListConfig(
      returns: _selected == 1,
      pos: widget.pos,
      selectTab: (index) {
        if (_selected != index) setState(() => _selected = index);
      },
    ),
  );
}
