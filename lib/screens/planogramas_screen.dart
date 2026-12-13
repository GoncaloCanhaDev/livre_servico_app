import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../models/app_document.dart';
import '../models/mapa.dart';
import '../models/mapa_planograma.dart';
import '../services/account_service.dart';
import '../services/mapa_planograma_service.dart';
import '../services/mapa_service.dart';
import '../services/person_service.dart';
import '../theme.dart';
import 'planograma_screen.dart';
import 'widgets/wide_layout.dart';

const _maxBytes = 50 * 1024 * 1024;

/// The pages in [pdf] (pdfrx).
Future<int> _pdfPages(Uint8List pdf) async {
  // pdfrx sets up its engine only here (its viewers do it themselves).
  await pdfrxFlutterInitialize();
  final doc = await PdfDocument.openData(pdf);
  try {
    return doc.pages.length;
  } finally {
    await doc.dispose();
  }
}

/// The name of the person this account is, for "who added it".
Future<String> myName() async {
  final id = AccountService.instance.store?.personId;
  if (id == null) return '';
  return (await PersonService.instance.bySyncUuid(id))?.fullName ?? '';
}

/// Picks a PDF and reads its pages; null when cancelled or refused (with
/// a message on [context]).
Future<({Uint8List bytes, String name, int pages})?> pickPlanogramaPdf(
  BuildContext context,
) async {
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));
  final picked = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['pdf'],
  );
  if (picked == null) return null;
  final bytes = await picked.readAsBytes();
  if (!isPdf(bytes)) {
    say('O ficheiro escolhido não é um PDF.');
    return null;
  }
  if (bytes.length > _maxBytes) {
    say('O PDF é demasiado grande (máximo 50 MB).');
    return null;
  }
  final int pages;
  try {
    pages = await PlanogramasScreen.debugPageCount(bytes);
  } catch (_) {
    say('Não foi possível abrir o PDF.');
    return null;
  }
  final name = picked.name.replaceAll(
    RegExp(r'\.pdf$', caseSensitive: false),
    '',
  );
  return (bytes: bytes, name: name, pages: pages);
}

/// Asks for the planograma's name ([askName]) and the page its gôndolas
/// start on, 1 to [pages].
Future<({String name, int startPage})?> askPlanogramaDetails(
  BuildContext context, {
  required String title,
  required int pages,
  String name = '',
  int startPage = 1,
  bool askName = true,
}) => showDialog(
  context: context,
  builder: (_) => _DetailsDialog(
    title: title,
    pages: pages,
    name: name,
    startPage: startPage,
    askName: askName,
  ),
);

enum _Filter {
  todos('Todos'),
  porFazer('Ainda por fazer'),
  revisao('Precisa de revisão');

  const _Filter(this.label);
  final String label;
}

/// Mapa da loja → Planogramas: the planogramas kept as the store's PDF
/// ([MapaPlanograma]), newest first. Level 3+ adds them here.
class PlanogramasScreen extends StatefulWidget {
  const PlanogramasScreen({super.key});

  /// Reads a PDF's page count; tests replace it (pdfrx doesn't run there).
  @visibleForTesting
  static Future<int> Function(Uint8List pdf) debugPageCount = _pdfPages;

  @override
  State<PlanogramasScreen> createState() => _PlanogramasScreenState();
}

class _PlanogramasScreenState extends State<PlanogramasScreen> {
  List<MapaPlanograma>? _all;
  Set<String> _items = const {};
  _Filter _filter = _Filter.todos;

  @override
  void initState() {
    super.initState();
    _load();
    MapaPlanogramaService.instance.addListener(_load);
    MapaService.instance.addListener(_load);
  }

  @override
  void dispose() {
    MapaPlanogramaService.instance.removeListener(_load);
    MapaService.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final all = await MapaPlanogramaService.instance.all();
    final items = await MapaService.instance.items();
    if (!mounted) return;
    setState(() {
      _all = all;
      _items = {for (final i in items) i.syncUuid};
    });
  }

  Future<void> _add() async {
    final pdf = await pickPlanogramaPdf(context);
    if (pdf == null || !mounted) return;
    final details = await askPlanogramaDetails(
      context,
      title: 'Novo planograma',
      pages: pdf.pages,
      name: pdf.name,
    );
    if (details == null || !mounted) return;
    final p = await MapaPlanogramaService.instance.create(
      name: details.name,
      pdf: pdf.bytes,
      pageCount: pdf.pages,
      startPage: details.startPage,
      by: await myName(),
    );
    if (!mounted) return;
    await openPlanograma(context, p.syncUuid, assign: true);
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    final canEdit = AccountService.instance.access.canEditMapa;
    final shown = [
      for (final p in all ?? const <MapaPlanograma>[])
        if (switch (_filter) {
          _Filter.todos => true,
          _Filter.porFazer => planogramaState(p) != PlanogramaState.feito,
          _Filter.revisao => needsReview(p, _items),
        })
          p,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Planogramas')),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.upload_file),
              label: const Text('Novo planograma'),
            )
          : null,
      body: SafeArea(
        child: all == null
            ? const Center(child: CircularProgressIndicator())
            : ReadableWidth(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final f in _Filter.values)
                          ChoiceChip(
                            label: Text(f.label),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (shown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          all.isEmpty
                              ? 'Ainda não há planogramas em PDF.'
                              : 'Nenhum planograma neste filtro.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.muted),
                        ),
                      ),
                    for (final p in shown)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.description_outlined),
                          title: Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            [
                              planogramaStateText(p),
                              '${p.gondolas.length} gôndolas',
                              if (needsReview(p, _items)) 'Precisa de revisão',
                            ].join(' · '),
                            style: TextStyle(
                              color:
                                  needsReview(p, _items) ||
                                      planogramaState(p) !=
                                          PlanogramaState.feito
                                  ? context.warningText
                                  : context.muted,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => openPlanograma(context, p.syncUuid),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// "Feito", "Por fazer" or "3 de 5 gôndolas".
String planogramaStateText(MapaPlanograma p) => switch (planogramaState(p)) {
  PlanogramaState.feito => 'Feito',
  PlanogramaState.porFazer => 'Por fazer',
  PlanogramaState.parcial => gondolasProgressText(p),
};

/// The label of a gôndola of a run, by its item: its name or kind.
String gondolaTitle(MapaItem? item) => item?.title ?? 'Gôndola removida';

class _DetailsDialog extends StatefulWidget {
  const _DetailsDialog({
    required this.title,
    required this.pages,
    required this.name,
    required this.startPage,
    required this.askName,
  });

  final String title;
  final int pages;
  final String name;
  final int startPage;
  final bool askName;

  @override
  State<_DetailsDialog> createState() => _DetailsDialogState();
}

class _DetailsDialogState extends State<_DetailsDialog> {
  late final _name = TextEditingController(text: widget.name);
  late final _start = TextEditingController(text: '${widget.startPage}');

  @override
  void dispose() {
    _name.dispose();
    _start.dispose();
    super.dispose();
  }

  int? get _startPage {
    final v = int.tryParse(_start.text.trim());
    return v != null && v >= 1 && v <= widget.pages ? v : null;
  }

  bool get _ok =>
      _startPage != null && (!widget.askName || _name.text.trim().isNotEmpty);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.askName) ...[
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _start,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Começa na página',
            helperText:
                'A página da primeira gôndola (o PDF tem ${widget.pages}).',
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _ok
            ? () => Navigator.pop(context, (
                name: _name.text.trim(),
                startPage: _startPage!,
              ))
            : null,
        child: const Text('Continuar'),
      ),
    ],
  );
}
