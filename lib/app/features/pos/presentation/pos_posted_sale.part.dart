part of 'pos_receipt.dart';

/// Only a fresh, accepted checkout may advance automatically. Restored receipts
/// have no intent and stay available for explicit reprint.
class PosPostedSale extends StatefulWidget {
  const PosPostedSale({
    super.key,
    required this.controller,
    required this.printer,
  });
  final PosController controller;
  final PrintDocumentService printer;
  @override
  State<PosPostedSale> createState() => _PosPostedSaleState();
}

class _PosPostedSaleState extends State<PosPostedSale> {
  bool failed = false, processing = false;

  @override
  void initState() {
    super.initState();
    final c = widget.controller;
    final intent = c.printIntent;
    final basket = c.basket!;
    final receipt = basket.receipt;
    if (receipt == null ||
        receipt['status'] != 'POSTED' ||
        intent == null ||
        intent.uuid != basket.uuid ||
        !c.inScope)
      return;
    c.printIntent = null;
    processing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      bool current() => mounted && c.inScope && identical(c.basket, basket);
      if (!current()) return;
      try {
        if (intent.enabled &&
            !await printPosSnapshot(
              context,
              c,
              widget.printer,
              receipt,
              width: intent.width,
              gift: intent.gift,
            )) {
          if (current())
            setState(() {
              failed = true;
              processing = false;
            });
          return;
        }
        if (current()) await c.newSale();
      } catch (e) {
        if (current()) {
          setState(() {
            failed = true;
            processing = false;
          });
        } else if (mounted) {
          c.report(e);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => processing
      ? const Center(child: AppLoadingIndicator())
      : PosReceipt(
          controller: widget.controller,
          printer: widget.printer,
          failed: failed,
        );
}
