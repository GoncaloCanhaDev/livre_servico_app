import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../models/mapa_planograma.dart';
import '../services/mapa_planograma_service.dart';
import '../services/mapa_service.dart';
import '../services/planograma_pdfs.dart';
import '../theme.dart';

/// A planograma's PDF pages: with [itemUuid] only that gôndola's (one or
/// two), otherwise the whole PDF, detail pages included.
class PlanogramaPagesScreen extends StatefulWidget {
  const PlanogramaPagesScreen({super.key, required this.uuid, this.itemUuid});

  final String uuid;
  final String? itemUuid;

  /// Shows [pages] of [pdf]; tests replace it (pdfrx doesn't run there).
  @visibleForTesting
  static Widget Function(MapaPlanograma p, Uint8List pdf, List<int> pages)
  debugPages = (p, pdf, pages) =>
      _PdfPages(pdfRef: p.pdfRef, pdf: pdf, pages: pages);

  @override
  State<PlanogramaPagesScreen> createState() => _PlanogramaPagesScreenState();
}

class _PlanogramaPagesScreenState extends State<PlanogramaPagesScreen> {
  MapaPlanograma? _p;
  String? _itemTitle;
  Uint8List? _pdf;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loaded = false);
    final p = await MapaPlanogramaService.instance.byUuid(widget.uuid);
    // Usually read already (the gôndola's sheet warms it).
    final pdfFuture = p == null ? null : PlanogramaPdfs.instance.bytes(p);
    final item = widget.itemUuid == null
        ? null
        : await MapaService.instance.byUuid(widget.itemUuid!);
    final pdf = await pdfFuture;
    if (!mounted) return;
    setState(() {
      _p = p;
      _itemTitle = item?.title;
      _pdf = pdf;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    final item = widget.itemUuid;
    final index = p == null || item == null
        ? -1
        : p.gondolas.indexWhere((g) => g.item == item);
    final subtitle = index < 0
        ? null
        : [
            'Gôndola ${index + 1} de ${p!.gondolas.length}',
            ?_itemTitle,
          ].join(' · ');
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p?.name ?? 'Planograma'),
            if (subtitle != null)
              Text(subtitle, style: const TextStyle(fontSize: 13)),
          ],
        ),
        actions: [
          if (p != null && item != null)
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlanogramaPagesScreen(uuid: widget.uuid),
                ),
              ),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Ver PDF completo'),
            ),
        ],
      ),
      body: SafeArea(child: _body(p, item)),
    );
  }

  Widget _body(MapaPlanograma? p, String? item) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    if (p == null) {
      return const Center(child: Text('Este planograma foi apagado.'));
    }
    final pdf = _pdf;
    if (pdf == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'PDF por descarregar. Liga-te à internet e tenta de novo.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _load,
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      );
    }
    final pages = item == null
        ? [for (var n = 1; n <= p.pageCount; n++) n]
        : [
            for (final n in pagesFor(p, item))
              if (n <= p.pageCount) n,
          ];
    if (pages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Esta gôndola não tem páginas neste PDF: o planograma precisa de '
            'revisão.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.warningText),
          ),
        ),
      );
    }
    return PlanogramaPagesScreen.debugPages(p, pdf, pages);
  }
}

/// [pages] of [pdf] in pdfrx's viewer, sharp at any zoom: a gôndola's, each
/// fitting the screen, or the whole PDF.
class _PdfPages extends StatefulWidget {
  const _PdfPages({
    required this.pdfRef,
    required this.pdf,
    required this.pages,
  });

  /// The PDF's `photo:` reference, which [PlanogramaPdfs] keeps it by.
  final String pdfRef;
  final Uint8List pdf;
  final List<int> pages;

  @override
  State<_PdfPages> createState() => _PdfPagesState();
}

class _PdfPagesState extends State<_PdfPages> {
  /// What the viewer shows: the shared document, or for a gôndola a
  /// document made of its pages only ([_own]).
  PdfDocument? _doc;

  /// The gôndola's pages, made here and closed with the screen. Its pages
  /// still read from the shared document, held meanwhile.
  PdfDocument? _own;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    // Shared with the other screens showing it, and kept open a while
    // after: never disposed here.
    PlanogramaPdfs.instance.hold(widget.pdfRef);
    try {
      final doc = await PlanogramaPdfs.instance.document(
        widget.pdfRef,
        widget.pdf,
      );
      final shown = [
        for (final n in widget.pages)
          if (n <= doc.pages.length) n,
      ];
      var view = doc;
      if (shown.length < doc.pages.length) {
        // Only the gôndola's pages, still in the viewer, which redraws them
        // sharp at every zoom (a page drawn once as an image blurs).
        final own = await PdfDocument.createNew(
          sourceName: '${widget.pdfRef}#${shown.join(',')}',
        );
        own.pages = [for (final n in shown) doc.pages[n - 1]];
        if (!mounted) {
          await own.dispose();
          return;
        }
        _own = view = own;
      }
      if (mounted) setState(() => _doc = view);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _own?.dispose();
    PlanogramaPdfs.instance.release(widget.pdfRef);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doc = _doc;
    if (_error != null) {
      return const Center(child: Text('Não foi possível abrir o PDF.'));
    }
    if (doc == null) return const Center(child: CircularProgressIndicator());
    // pdfrx's viewer scrolls and zooms, drawing the pages again at each
    // zoom, as sharp as the PDF. Already open, not parsed again. A
    // gôndola's page or two each fit the screen; the whole PDF fits the
    // width.
    return PdfViewer(
      PdfDocumentRefDirect(doc, autoDispose: false),
      params: PdfViewerParams(
        backgroundColor: context.backdrop,
        layoutStrategy: identical(doc, _own)
            ? const SequentialPagesLayout(fitMode: PdfFitMode.fit)
            : const SequentialPagesLayout(),
      ),
    );
  }
}
