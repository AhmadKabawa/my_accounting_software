part of 'print_tab.dart';

class _Preview extends StatefulWidget {
  const _Preview({super.key, required this.document});
  final RenderedPrintDocument document;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  int page = 0;
  late Future<Uint8List> image = widget.document.pages[page].toPng();
  void move(int delta) => setState(() {
    page += delta;
    image = widget.document.pages[page].toPng();
  });
  @override
  Widget build(BuildContext context) => Column(
    children: [
      FutureBuilder<Uint8List>(
        future: image,
        builder: (context, snapshot) => snapshot.hasData
            ? AppImage.memory(snapshot.requireData, fit: BoxFit.contain)
            : const AppText(K.loading),
      ),
      AppText.raw('${page + 1} / ${widget.document.pages.length}'),
      Wrap(
        children: [
          AppButton(K.previous, onPressed: page > 0 ? () => move(-1) : null),
          AppButton(
            K.next,
            onPressed: page + 1 < widget.document.pages.length
                ? () => move(1)
                : null,
          ),
        ],
      ),
    ],
  );
}
