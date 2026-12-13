import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/mapa.dart';
import '../models/mapa_planograma.dart';
import '../services/account_service.dart';
import '../services/mapa_planograma_service.dart';
import '../services/mapa_service.dart';
import '../services/planograma_pdfs.dart';
import '../services/server_clock.dart';
import '../theme.dart';
import 'planograma_pages_screen.dart';
import 'planograma_screen.dart';
import 'widgets/person_picker.dart';
import 'widgets/wide_layout.dart';

part 'mapa_item/sheet.dart';

/// One item of the Mapa da loja (a gôndola, arca...): its planogramas
/// (anyone marks them done, with who), expositores, paletes, meias paletes
/// and notes. Level 3+ also renames it here.
class MapaItemScreen extends StatefulWidget {
  const MapaItemScreen({super.key, required this.uuid});

  /// The item's `syncUuid`.
  final String uuid;

  @override
  State<MapaItemScreen> createState() => _MapaItemScreenState();
}

class _MapaItemScreenState extends State<MapaItemScreen> {
  MapaItem? _item;

  /// The PDF planogramas this item is in.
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
    if (!mounted) return;
    setState(() {
      _item = z;
      _pdf = pdf;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    final z = _item;
    if (z == null) return;
    setState(() {});
    await MapaService.instance.saveItem(z);
  }

  Future<String?> _askText(
    String title,
    String label, {
    String initial = '',
    bool multiline = false,
  }) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: title,
        label: label,
        initial: initial,
        multiline: multiline,
      ),
    );
    return text?.trim();
  }

  Future<bool> _confirm(String title, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ==
      true;

  Future<void> _addPlanograma() async {
    final name = await _askText('Novo planograma', 'Nome');
    if (name == null || name.isEmpty) return;
    _item!.planogramas = [..._item!.planogramas, Planograma(name: name)];
    await _save();
  }

  Future<void> _togglePlanograma(Planograma p) async {
    if (p.done) {
      if (!await _confirm('Voltar a pôr ${p.name} por fazer?', 'Por fazer')) {
        return;
      }
      p
        ..done = false
        ..doneByNames = const []
        ..doneAt = null;
    } else {
      final who = await pickPeople(
        context,
        title: 'Quem fez o planograma?',
        subtitle: p.name,
      );
      if (who == null || who.isEmpty) return;
      p
        ..done = true
        ..doneByNames = [for (final person in who) person.fullName]
        ..doneAt = DateTime.now();
    }
    await _save();
  }

  Future<void> _removePlanograma(Planograma p) async {
    if (!await _confirm('Remover o planograma ${p.name}?', 'Remover')) return;
    _item!.planogramas = [
      for (final q in _item!.planogramas)
        if (!identical(q, p)) q,
    ];
    await _save();
  }

  Future<void> _addExpositor() async {
    final name = await _askText(
      'Novo expositor',
      'Descrição (ex.: Expositor Coca-Cola)',
    );
    if (name == null || name.isEmpty) return;
    _item!.expositores = [..._item!.expositores, name];
    await _save();
  }

  Future<void> _removeExpositor(int index) async {
    final name = _item!.expositores[index];
    if (!await _confirm('Remover $name?', 'Remover')) return;
    _item!.expositores = [..._item!.expositores]..removeAt(index);
    await _save();
  }

  Future<void> _rename() async {
    final name = await _askText(
      'Nome',
      'Nome (ex.: Corredor 5 · Bebidas)',
      initial: _item!.name,
    );
    if (name == null) return;
    _item!.name = name;
    await _save();
  }

  Future<void> _editContents() async {
    final contents = await _askText(
      'O que tem a ${_item!.kind.label.toLowerCase()}?',
      'Conteúdo (ex.: Águas Luso 1,5 L)',
      initial: _item!.contents ?? '',
      multiline: true,
    );
    if (contents == null) return;
    _item!.contents = contents.isEmpty ? null : contents;
    await _save();
  }

  Future<void> _editNotes() async {
    final notes = await _askText(
      'Notas',
      'Notas',
      initial: _item!.notes ?? '',
      multiline: true,
    );
    if (notes == null) return;
    _item!.notes = notes.isEmpty ? null : notes;
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final z = _item;
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (z == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Este item foi removido do mapa.')),
      );
    }
    final canEdit = AccountService.instance.access.canEditMapa;
    final dateFmt = DateFormat("d/M 'às' HH:mm");
    return Scaffold(
      appBar: AppBar(
        title: Text(z.title),
        actions: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.drive_file_rename_outline),
              tooltip: 'Mudar o nome',
              onPressed: _rename,
            ),
        ],
      ),
      body: SafeArea(
        child: ReadableWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                child: Text(
                  '${z.kind.label} · ${itemSizeText(z)}',
                  style: TextStyle(color: context.muted),
                ),
              ),
              if (holdsContents(z.kind))
                _Section(
                  title: 'Conteúdo',
                  action: TextButton.icon(
                    onPressed: _editContents,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                  children: [
                    if (z.contents case final contents?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Text(contents),
                      )
                    else
                      const _Empty('Ainda não foi dito o que tem.'),
                  ],
                ),
              if (_pdf.isNotEmpty)
                _Section(
                  title: 'Planogramas em PDF',
                  children: [
                    for (final p in _pdf)
                      ListTile(
                        leading: Icon(
                          gondolaDone(p, z.syncUuid)
                              ? Icons.check_circle
                              : Icons.description_outlined,
                          color: gondolaDone(p, z.syncUuid)
                              ? Colors.green
                              : context.warningText,
                        ),
                        title: Text(p.name),
                        subtitle: Text(
                          [
                            gondolaDone(p, z.syncUuid) ? 'Feito' : 'Por fazer',
                            pagesText(pagesFor(p, z.syncUuid)),
                          ].join(' · '),
                          style: TextStyle(color: context.muted),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.info_outline),
                          tooltip: 'Abrir o planograma',
                          onPressed: () => openPlanograma(context, p.syncUuid),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PlanogramaPagesScreen(
                              uuid: p.syncUuid,
                              itemUuid: z.syncUuid,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              _Section(
                title: 'Planogramas',
                action: TextButton.icon(
                  onPressed: _addPlanograma,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar'),
                ),
                children: [
                  if (z.planogramas.isEmpty)
                    const _Empty('Nenhum planograma registado.'),
                  for (final p in z.planogramas)
                    ListTile(
                      leading: Checkbox(
                        value: p.done,
                        onChanged: (_) => _togglePlanograma(p),
                      ),
                      title: Text(p.name),
                      subtitle: Text(
                        p.done
                            ? [
                                'Feito',
                                if (p.doneByNames.isNotEmpty)
                                  'por ${joinNames(p.doneByNames)}',
                                if (p.doneAt case final at?) dateFmt.format(at),
                              ].join(' ')
                            : 'Por fazer',
                        style: TextStyle(
                          color: p.done ? context.muted : context.warningText,
                          fontWeight: p.done ? null : FontWeight.w600,
                        ),
                      ),
                      trailing: canEdit
                          ? IconButton(
                              icon: const Icon(Icons.delete_outline),
                              tooltip: 'Remover planograma',
                              onPressed: () => _removePlanograma(p),
                            )
                          : null,
                      onTap: () => _togglePlanograma(p),
                    ),
                ],
              ),
              _Section(
                title: 'Paletes',
                children: [
                  _Counter(
                    label: 'Paletes',
                    value: z.paletes,
                    onChanged: (v) {
                      z.paletes = v;
                      _save();
                    },
                  ),
                  _Counter(
                    label: 'Meias paletes',
                    value: z.meiasPaletes,
                    onChanged: (v) {
                      z.meiasPaletes = v;
                      _save();
                    },
                  ),
                ],
              ),
              _Section(
                title: 'Expositores',
                action: TextButton.icon(
                  onPressed: _addExpositor,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar'),
                ),
                children: [
                  if (z.expositores.isEmpty)
                    const _Empty('Nenhum expositor registado.'),
                  for (final (i, e) in z.expositores.indexed)
                    ListTile(
                      leading: const Icon(Icons.storefront_outlined),
                      title: Text(e),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Remover expositor',
                        onPressed: () => _removeExpositor(i),
                      ),
                    ),
                ],
              ),
              _Section(
                title: 'Notas',
                action: TextButton.icon(
                  onPressed: _editNotes,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar'),
                ),
                children: [
                  if (z.notes case final notes?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Text(notes),
                    )
                  else
                    const _Empty('Sem notas.'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.action});

  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ?action,
            ],
          ),
        ),
        ...children,
        const SizedBox(height: 4),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
    child: Text(text, style: TextStyle(color: context.muted)),
  );
}

class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
        IconButton.outlined(
          icon: const Icon(Icons.remove),
          tooltip: 'Menos $label',
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 48,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton.outlined(
          icon: const Icon(Icons.add),
          tooltip: 'Mais $label',
          onPressed: () => onChanged(value + 1),
        ),
      ],
    ),
  );
}

/// Asks for one text; the controller lives as long as the dialog does.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.label,
    required this.initial,
    required this.multiline,
  });

  final String title;
  final String label;
  final String initial;
  final bool multiline;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _ctrl,
      autofocus: true,
      minLines: 1,
      maxLines: widget.multiline ? 5 : 1,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        labelText: widget.label,
        border: const OutlineInputBorder(),
      ),
      onSubmitted: widget.multiline ? null : (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _ctrl.text),
        child: const Text('Guardar'),
      ),
    ],
  );
}
