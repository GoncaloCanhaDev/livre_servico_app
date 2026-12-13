part of '../mapa_screen.dart';

/// The tools of Editar planta, and Desfazer.
class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.tool,
    required this.canUndo,
    required this.onTool,
    required this.onUndo,
  });

  final _Tool tool;
  final bool canUndo;
  final ValueChanged<_Tool> onTool;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    Widget button({
      required IconData icon,
      required String label,
      required bool selected,
      VoidCallback? onTap,
    }) {
      final fg = onTap == null
          ? context.faint
          : selected
          ? context.colors.onPrimary
          : context.colors.onSurface;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Material(
            color: selected ? context.colors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onTap,
              child: Tooltip(
                message: label,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, color: fg, size: 22),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: TextStyle(fontSize: 11, color: fg),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(bottom: BorderSide(color: context.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      child: Row(
        children: [
          for (final t in _Tool.values)
            button(
              icon: t.icon,
              label: t.label,
              selected: t == tool,
              onTap: () => onTool(t),
            ),
          button(
            icon: Icons.undo,
            label: 'Desfazer',
            selected: false,
            onTap: canUndo ? onUndo : null,
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: context.tint(Colors.blue),
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Text(text, style: const TextStyle(fontSize: 13)),
  );
}

/// The items to place, each with its symbol, and the size of the next one
/// (turned with Rodar, over the plan).
class _Palette extends StatelessWidget {
  const _Palette({
    required this.selected,
    required this.turns,
    required this.fitsGrid,
    required this.colors,
    required this.onPick,
  });

  final MapaItemKind selected;
  final int turns;
  final bool fitsGrid;
  final _PlanColors colors;
  final ValueChanged<MapaItemKind> onPick;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.hairline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 74,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              children: [
                for (final k in MapaItemKind.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _PaletteTile(
                      kind: k,
                      selected: k == selected,
                      colors: colors,
                      onTap: () => onPick(k),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${selected.label} · '
                    '${kindSizeText(selected, turns, fitsGrid)}',
                    style: TextStyle(color: context.muted, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaletteTile extends StatelessWidget {
  const _PaletteTile({
    required this.kind,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  final MapaItemKind kind;
  final bool selected;
  final _PlanColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: colors.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(
        color: selected ? context.colors.primary : context.hairline,
        width: selected ? 2.5 : 1,
      ),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: SizedBox(
        width: 78,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _KindIcon(kind, colors: colors),
            const SizedBox(height: 4),
            Text(
              kind.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: colors.ink,
                fontWeight: selected ? FontWeight.bold : null,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// What Mover does to the item picked: rename, open, delete (Rodar floats
/// over the plan).
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.item,
    this.groupCount = 0,
    this.onDeleteGroup,
    required this.onRename,
    required this.onOpen,
    required this.onDelete,
  });

  final MapaItem? item;

  /// Items picked together with a box (two or more), with their Apagar.
  final int groupCount;
  final VoidCallback? onDeleteGroup;
  final ValueChanged<MapaItem> onRename;
  final ValueChanged<MapaItem> onOpen;
  final ValueChanged<MapaItem> onDelete;

  @override
  Widget build(BuildContext context) {
    final i = item;
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 56),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border(top: BorderSide(color: context.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: groupCount > 1
          ? Row(
              children: [
                Expanded(
                  child: Text(
                    '$groupCount itens escolhidos · arraste um para os '
                    'mover juntos',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Apagar os itens',
                  onPressed: onDeleteGroup,
                ),
              ],
            )
          : i == null
          ? Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Nenhum item escolhido.',
                style: TextStyle(color: context.muted),
              ),
            )
          : Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        i.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        itemSizeText(i),
                        style: TextStyle(color: context.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.drive_file_rename_outline),
                  tooltip: 'Mudar o nome',
                  onPressed: () => onRename(i),
                ),
                if (i.kind.details)
                  IconButton(
                    icon: const Icon(Icons.open_in_new),
                    tooltip: 'Abrir',
                    onPressed: () => onOpen(i),
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Apagar item',
                  onPressed: () => onDelete(i),
                ),
              ],
            ),
    );
  }
}

/// Asks for an item's name (empty: shown by its kind).
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial, required this.kind});
  final String initial;
  final MapaItemKind kind;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.kind.label),
    content: TextField(
      controller: _ctrl,
      autofocus: true,
      textCapitalization: TextCapitalization.sentences,
      decoration: const InputDecoration(
        labelText: 'Nome',
        hintText: 'Ex.: Corredor 5 · Bebidas',
        border: OutlineInputBorder(),
      ),
      onSubmitted: (v) => Navigator.pop(context, v.trim()),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
        child: const Text('Guardar'),
      ),
    ],
  );
}

class _Summary extends StatelessWidget {
  const _Summary({required this.items, required this.pdf});
  final List<MapaItem> items;
  final List<MapaPlanograma> pdf;

  @override
  Widget build(BuildContext context) {
    final s = mapaSummary(items, pdf: pdf);
    Widget item(String text, {bool warn = false}) => Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: warn ? FontWeight.w600 : null,
        color: warn ? context.warningText : context.muted,
      ),
    );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          item(
            '${s.porFazer} planograma${s.porFazer == 1 ? '' : 's'} por fazer',
            warn: s.porFazer > 0,
          ),
          item('${s.feitos} feito${s.feitos == 1 ? '' : 's'}'),
          item('${s.expositores} expositor${s.expositores == 1 ? '' : 'es'}'),
          item('${s.paletes} palete${s.paletes == 1 ? '' : 's'}'),
          item(
            '${s.meiasPaletes} meia${s.meiasPaletes == 1 ? '' : 's'} '
            'palete${s.meiasPaletes == 1 ? '' : 's'}',
          ),
        ],
      ),
    );
  }
}

/// The background and border of an item's badge in the list, by its
/// planogramas.
(Color, Color) itemStateColors(BuildContext context, ItemState state) =>
    switch (state) {
      ItemState.empty => (
        context.tint(Colors.blueGrey, 100),
        context.isDark ? Colors.blueGrey.shade300 : Colors.blueGrey.shade400,
      ),
      ItemState.porFazer => (
        context.tint(Colors.orange, 200),
        context.isDark ? Colors.orange.shade300 : Colors.orange.shade800,
      ),
      ItemState.feito => (
        context.tint(Colors.green, 200),
        context.isDark ? Colors.green.shade300 : Colors.green.shade700,
      ),
    };

/// The items that hold planogramas, as a list: easier on a small phone.
class _ItemList extends StatelessWidget {
  const _ItemList({
    required this.items,
    required this.pdfOf,
    required this.onOpen,
  });
  final List<MapaPlanograma> Function(String uuid) pdfOf;
  final List<MapaItem> items;
  final ValueChanged<MapaItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final i in items)
        if (i.kind.details) i,
    ]..sort((a, b) => a.title.compareTo(b.title));
    if (shown.isEmpty) {
      return Center(
        child: Text(
          'Ainda não há itens na planta.',
          style: TextStyle(color: context.muted),
        ),
      );
    }
    return ReadableWidth(
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final i in shown)
            if (itemState(i, pdf: pdfOf(i.syncUuid)) case final state)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: itemStateColors(context, state).$1,
                    child: Icon(switch (state) {
                      ItemState.empty => Icons.crop_square,
                      ItemState.porFazer => Icons.pending_outlined,
                      ItemState.feito => Icons.check,
                    }, color: itemStateColors(context, state).$2),
                  ),
                  title: Text(
                    i.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(itemLine(i)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onOpen(i),
                ),
              ),
        ],
      ),
    );
  }
}

/// "Gôndola · 2 por fazer · 3 paletes".
String itemLine(MapaItem i) => [
  if (i.name.isNotEmpty) i.kind.label,
  if (i.contents case final c?) c.split('\n').first,
  if (i.planogramas.isNotEmpty)
    i.planogramasPorFazer > 0
        ? '${i.planogramasPorFazer} por fazer'
        : 'planogramas feitos',
  if (i.expositores.isNotEmpty)
    '${i.expositores.length} expositor${i.expositores.length == 1 ? '' : 'es'}',
  if (i.paletes > 0) '${i.paletes} palete${i.paletes == 1 ? '' : 's'}',
  if (i.meiasPaletes > 0)
    '${i.meiasPaletes} meia${i.meiasPaletes == 1 ? '' : 's'} '
        'palete${i.meiasPaletes == 1 ? '' : 's'}',
  if (i.name.isEmpty && i.planogramas.isEmpty) itemSizeText(i),
].join(' · ');

/// Under the plan while picking a planograma's gôndolas: the pages they
/// take against the PDF's, each gôndola in order with its pages, Guardar.
class _AssignBar extends StatelessWidget {
  const _AssignBar({
    required this.planograma,
    required this.items,
    required this.onPages,
    required this.onRemove,
    required this.onCancel,
    required this.onSave,
  });

  final MapaPlanograma planograma;
  final Map<String, MapaItem> items;
  final void Function(String uuid, int pages) onPages;
  final ValueChanged<String> onRemove;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final p = planograma;
    final fits = assignedPages(p) == availablePages(p);
    return Material(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    pagesAssignedText(p),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: fits
                          ? context.colors.onSurface
                          : context.warningText,
                    ),
                  ),
                ),
                TextButton(onPressed: onCancel, child: const Text('Cancelar')),
                const SizedBox(width: 4),
                FilledButton(onPressed: onSave, child: const Text('Guardar')),
              ],
            ),
            if (p.gondolas.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final (n, g) in p.gondolas.indexed)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InputChip(
                          avatar: CircleAvatar(child: Text('${n + 1}')),
                          label: Text(
                            '${items[g.item]?.title ?? 'Gôndola removida'} · '
                            '${g.pages} pág.',
                          ),
                          onPressed: () async {
                            final pages = await showDialog<int>(
                              context: context,
                              builder: (_) => _PagesDialog(
                                title: items[g.item]?.title ?? 'Gôndola',
                                pages: g.pages,
                              ),
                            );
                            if (pages != null) onPages(g.item, pages);
                          },
                          tooltip: 'Tocar para mudar as páginas',
                          onDeleted: () => onRemove(g.item),
                          deleteButtonTooltipMessage: 'Tirar',
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// How many PDF pages one gôndola takes: − and +, from 1.
class _PagesDialog extends StatefulWidget {
  const _PagesDialog({required this.title, required this.pages});

  final String title;
  final int pages;

  @override
  State<_PagesDialog> createState() => _PagesDialogState();
}

class _PagesDialogState extends State<_PagesDialog> {
  late int _pages = widget.pages;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Páginas de ${widget.title}'),
      content: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.outlined(
            tooltip: 'Menos uma página',
            onPressed: _pages > 1 ? () => setState(() => _pages--) : null,
            icon: const Icon(Icons.remove),
          ),
          SizedBox(
            width: 96,
            child: Text(
              '$_pages pág.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton.outlined(
            tooltip: 'Mais uma página',
            onPressed: () => setState(() => _pages++),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_pages),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
