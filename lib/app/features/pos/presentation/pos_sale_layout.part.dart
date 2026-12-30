part of 'pos_sale.dart';

extension _PosSaleLayout on _PosSaleState {
  Widget _buildLayout(BuildContext context) {
    final basket = c.basket!;
    final pending = basket.pending != null;
    final showingInvoice = _compact && _invoiceOpen && !pending;
    final paymentOpen = _payment != null;
    final locked = paymentOpen || _preparingPayment;
    Widget guard(Widget child) => ExcludeFocus(
      excluding: locked,
      child: IgnorePointer(ignoring: locked, child: child),
    );
    final catalog = pending
        ? null
        : KeyedSubtree(
            key: _catalogKey,
            child: PosCatalog(
              key: ValueKey((
                c.session,
                c.shift!.terminalId,
                basket.listId,
                basket.currency,
              )),
              controller: c,
              focus: searchFocus,
              scanService: widget.scanService,
              scanEnabled: !showingInvoice && !locked,
              onScan: _scan,
              onAdded: _focus,
            ),
          );
    final cart = PosCart(
      controller: c,
      selected: selected,
      onSelected: (i) {
        _updateUi(() => selected = i);
        _focus();
      },
      editor: _lineEditor,
      onQuantity: (i) => _edit(i, PosLineEdit.quantity),
      onDiscount: (i) => _edit(i, PosLineEdit.discount),
      onStock: _stock,
      onRemove: _remove,
      onVariant: (i) => _edit(i, PosLineEdit.variant),
    );
    return CallbackShortcuts(
      bindings: locked ? const {} : {
        const SingleActivator(LogicalKeyboardKey.f2): _search,
        const SingleActivator(LogicalKeyboardKey.f4, includeRepeats: false): _quickCash,
        const SingleActivator(LogicalKeyboardKey.f7, includeRepeats: false): () =>
            _dialog(() => showPosCustomer(context, c)),
        const SingleActivator(LogicalKeyboardKey.f6): _showDiscount,
        const SingleActivator(LogicalKeyboardKey.f8): () {
          if (!paymentOpen) _pay();
        },
        const SingleActivator(LogicalKeyboardKey.f9): _hold,
        if (!_textEditing && !modal && !_browsing) ...{
          const SingleActivator(LogicalKeyboardKey.numpadAdd): () =>
              _adjust(true),
          const SingleActivator(LogicalKeyboardKey.numpadSubtract): () =>
              _adjust(false),
          const SingleActivator(LogicalKeyboardKey.delete): () {
            if (!_textEditing &&
                !modal &&
                c.editable &&
                selected >= 0 &&
                selected < c.basket!.lines.length) {
              _remove(selected);
            }
          },
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_editingMode != null) {
            _endEdit();
          } else if (showingInvoice) {
            _updateUi(() => _invoiceOpen = false);
          }
        },
      },
      child: Focus(
        focusNode: _workspaceFocus,
        autofocus: true,
        child: PopScope(
          canPop: !showingInvoice,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && showingInvoice) {
              _updateUi(() => _invoiceOpen = false);
            }
          },
          child: PosLayout(
            catalogFirst: true,
            scrollHeader: !pending,
            compactMode: _compact,
            header: guard(_buildHeader(context)),
            cartHeader: pending || _browsing || paymentOpen
                ? null
                : guard(_buildCartHeader(context)),
            catalog: _compact || catalog == null ? null : guard(catalog),
            mobileCatalogAction: showingInvoice && !locked
                ? AppButton(
                    PosKeys.search,
                    icon: AppIcons.back,
                    expand: true,
                    onPressed: () => _updateUi(() => _invoiceOpen = false),
                    size: AppButtonSize.small,
                    variant: AppButtonVariant.outlined,
                  )
                : null,
            cart: paymentOpen ? _payment! : guard(_compact && catalog != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Visibility(
                        visible: _browsing,
                        maintainState: true,
                        child: catalog,
                      ),
                      if (showingInvoice) cart,
                    ],
                  )
                : cart),
            summary: paymentOpen
                ? const SizedBox.shrink()
                : guard(_browsing
                    ? _invoiceButton(context, basket)
                    : _buildSummary(context, basket)),
          ),
        ),
      ),
    );
  }

  Widget _invoiceButton(BuildContext context, PosBasket basket) {
    final count = basket.lines.fold<Decimal>(
      Decimal.zero,
      (sum, line) => sum + line.quantity,
    );
    final total = AmountFormatter.format(
      this._visibleTotal(basket),
      currency: posCurrency(c, basket.currency),
    );
    return Align(
      alignment: AlignmentDirectional.bottomEnd,
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppButtonStyle(context).radius,
          boxShadow: context.ui.shadow.shadows(AppElevation.md),
        ),
        child: AppButton.raw(
          PosWorkspaceKeys.invoiceTotal.tr(
            context: context,
            namedArgs: {'count': count.toString(), 'total': total},
          ),
          key: const ValueKey('pos.invoice.open'),
          icon: AppIcons.sale,
          onPressed: _openInvoice,
          size: AppButtonSize.large,
        ),
      ),
    );
  }
}
