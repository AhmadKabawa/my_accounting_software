part of 'data_table.dart';

class _ObservedTableValue<T> extends StatefulWidget {
  const _ObservedTableValue({
    required this.listenable,
    required this.read,
    required this.builder,
  });

  final Listenable listenable;
  final T Function() read;
  final Widget Function(T value) builder;

  @override
  State<_ObservedTableValue<T>> createState() => _ObservedTableValueState<T>();
}

class _ObservedTableValueState<T> extends State<_ObservedTableValue<T>> {
  late T _value;

  @override
  void initState() {
    super.initState();
    _value = widget.read();
    widget.listenable.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant _ObservedTableValue<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable.removeListener(_changed);
      widget.listenable.addListener(_changed);
    }
    _value = widget.read();
  }

  void _changed() {
    final next = widget.read();
    if (next != _value) setState(() => _value = next);
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_value);
}
