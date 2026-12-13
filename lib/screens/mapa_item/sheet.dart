part of '../mapa_item_screen.dart';

/// What tapping [item] on the Mapa da loja opens: a short sheet for a
/// gôndola (its planograma pages, the whole PDF, whether its part is done,
/// notes) or a palete (what it holds); the full [MapaItemScreen] for the
/// rest.
Future<void> openMapaItem(BuildContext context, MapaItem item) async {
  if (!usesItemSheet(item.kind) &&
      planogramasOf(
        item.syncUuid,
        await MapaPlanogramaService.instance.all(),
      ).isEmpty) {
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MapaItemScreen(uuid: item.syncUuid),
      ),
    );
    return;
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => MapaItemSheet(uuid: item.syncUuid),
  );
}

/// The kinds that always open the short sheet: gôndolas and paletes.
bool usesItemSheet(MapaItemKind kind) =>
    holdsContents(kind) ||
    kind == MapaItemKind.gondola ||
    kind == MapaItemKind.meiaGondola;

/// The short sheet of one item: see [openMapaItem].
class MapaItemSheet extends StatefulWidget {
  const MapaItemSheet({super.key, required this.uuid});

  final String uuid;

  @override
  State<MapaItemSheet> createState() => _MapaItemSheetState();
}

class _MapaItemSheetState extends State<MapaItemSheet> {
  MapaItem? _item;
  List<MapaPlanograma> _pdf = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
    MapaService.instance.addListener(_load);
    MapaPlanogramaService.instance.addListener(_load);
  }

  @override
  void dispose() {
    MapaService.instance.removeListener(_load);
    MapaPlanogramaService.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final z = await MapaService.instance.byUuid(widget.uuid);
    final pdf = planogramasOf(
      widget.uuid,
      await MapaPlanogramaService.instance.all(),
    );
    // Read and opened while the sheet is up: the buttons open it at once.
    for (final p in pdf) {
      PlanogramaPdfs.instance.warm(p);
    }
    if (!mounted) return;
    setState(() {
      _item = z;
      _pdf = pdf;
      _loaded = true;
    });
  }

  Future<void> _editText({
    required String title,
    required String label,
    required String? current,
    required void Function(MapaItem, String?) apply,
  }) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: title,
        label: label,
        initial: current ?? '',
        multiline: true,
      ),
    );
    final z = _item;
    if (text == null || z == null) return;
    final t = text.trim();
    apply(z, t.isEmpty ? null : t);
    setState(() {});
    await MapaService.instance.saveItem(z);
  }

  Future<void> _toggleDone(MapaPlanograma p) async {
    final z = _item!;
    if (gondolaDone(p, z.syncUuid)) {
      markGondola(p, z.syncUuid, false, const [], ServerClock.now());
    } else {
      final who = await pickPeople(
        context,
        title: 'Quem fez o planograma?',
        subtitle: '${p.name} · ${z.title}',
      );
      if (who == null || who.isEmpty) return;
      markGondola(p, z.syncUuid, true, [
        for (final person in who) person.fullName,
      ], ServerClock.now());
    }
    await MapaPlanogramaService.instance.save(p);
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final z = _item;
    final Widget body;
    if (!_loaded) {
      body = const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (z == null) {
      body = const Padding(
        padding: EdgeInsets.all(24),
        child: Text('Este item foi removido do mapa.'),
      );
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(z.title, style: Theme.of(context).textTheme.titleLarge),
          if (z.name.isNotEmpty)
            Text(z.kind.label, style: TextStyle(color: context.muted)),
          const SizedBox(height: 12),
          if (holdsContents(z.kind))
            ..._contents(z)
          else ...[
            if (_pdf.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Ainda não está em nenhum planograma em PDF.',
                  style: TextStyle(color: context.muted),
                ),
              ),
            for (final p in _pdf) _planograma(z, p),
            _notes(z),
          ],
          const SizedBox(height: 4),
          if (holdsContents(z.kind))
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _push(MapaItemScreen(uuid: z.syncUuid)),
                child: const Text('Mais detalhes'),
              ),
            ),
        ],
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: ReadableWidth(child: body),
      ),
    );
  }

  Widget _planograma(MapaItem z, MapaPlanograma p) {
    final done = gondolaDone(p, z.syncUuid);
    final pages = pagesFor(p, z.syncUuid);
    final g = p.gondolas.firstWhere((g) => g.item == z.syncUuid);
    final names = p.done ? p.doneByNames : g.doneByNames;
    final at = p.done ? p.doneAt : g.doneAt;
    final dateFmt = DateFormat("d/M 'às' HH:mm");
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              p.name,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              done
                  ? [
                      'Feito',
                      if (names.isNotEmpty) 'por ${joinNames(names)}',
                      if (at != null) dateFmt.format(at),
                    ].join(' ')
                  : 'Por fazer',
              style: TextStyle(
                color: done ? Colors.green.shade700 : context.warningText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () => _push(
                    PlanogramaPagesScreen(
                      uuid: p.syncUuid,
                      itemUuid: z.syncUuid,
                    ),
                  ),
                  icon: const Icon(Icons.description_outlined),
                  label: Text('Abrir ${pagesText(pages)}'),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      _push(PlanogramaPagesScreen(uuid: p.syncUuid)),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('PDF inteiro'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _toggleDone(p),
                  icon: Icon(done ? Icons.undo : Icons.check),
                  label: Text(done ? 'Pôr por fazer' : 'Marcar feito'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _notes(MapaItem z) => _TextBlock(
    title: 'Notas',
    text: z.notes,
    empty: 'Sem notas.',
    onEdit: () => _editText(
      title: 'Notas',
      label: 'Notas',
      current: z.notes,
      apply: (i, t) => i.notes = t,
    ),
  );

  List<Widget> _contents(MapaItem z) => [
    _TextBlock(
      title: 'Conteúdo',
      text: z.contents,
      empty: 'Ainda não foi dito o que tem.',
      onEdit: () => _editText(
        title: 'O que tem a ${z.kind.label.toLowerCase()}?',
        label: 'Conteúdo (ex.: Águas Luso 1,5 L)',
        current: z.contents,
        apply: (i, t) => i.contents = t,
      ),
    ),
  ];
}

/// A titled text with Editar, or [empty] in grey.
class _TextBlock extends StatelessWidget {
  const _TextBlock({
    required this.title,
    required this.text,
    required this.empty,
    required this.onEdit,
  });

  final String title;
  final String? text;
  final String empty;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          TextButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar'),
          ),
        ],
      ),
      Text(
        text ?? empty,
        style: TextStyle(color: text == null ? context.muted : null),
      ),
    ],
  );
}
