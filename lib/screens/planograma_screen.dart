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
import 'mapa_screen.dart';
import 'planograma_pages_screen.dart';
import 'planogramas_screen.dart';
import 'widgets/person_picker.dart';
import 'widgets/wide_layout.dart';

/// Opens the planograma [uuid]; with [assign] (just added) its gôndolas'
/// assignment on the map first.
Future<void> openPlanograma(
  BuildContext context,
  String uuid, {
  bool assign = false,
}) {
  final nav = Navigator.of(context);
  final page = nav.push(
    MaterialPageRoute<void>(builder: (_) => PlanogramaScreen(uuid: uuid)),
  );
  if (assign) assignGondolas(nav.context, uuid);
  return page;
}

/// The map, to pick the planograma [uuid]'s gôndolas in order.
Future<void> assignGondolas(BuildContext context, String uuid) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => MapaScreen(assigning: uuid)));

/// One planograma in PDF: its gôndolas in order with their pages, done as
/// a whole or gôndola by gôndola (anyone), and for level 3+ "Substituir
/// PDF" and Apagar.
class PlanogramaScreen extends StatefulWidget {
  const PlanogramaScreen({super.key, required this.uuid});

  final String uuid;

  @override
  State<PlanogramaScreen> createState() => _PlanogramaScreenState();
}

class _PlanogramaScreenState extends State<PlanogramaScreen> {
  MapaPlanograma? _p;
  Map<String, MapaItem> _items = const {};
  bool _loaded = false;

  MapaPlanogramaService get _service => MapaPlanogramaService.instance;

  @override
  void initState() {
    super.initState();
    _load();
    _service.addListener(_load);
    MapaService.instance.addListener(_load);
  }

  @override
  void dispose() {
    _service.removeListener(_load);
    MapaService.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final p = await _service.byUuid(widget.uuid);
    // Ready by the time its pages are opened.
    if (p != null) PlanogramaPdfs.instance.warm(p);
    final items = await MapaService.instance.items();
    if (!mounted) return;
    setState(() {
      _p = p;
      _items = {for (final i in items) i.syncUuid: i};
      _loaded = true;
    });
  }

  Future<void> _save() async {
    setState(() {});
    await _service.save(_p!);
  }

  Future<List<String>?> _who(String subtitle) async {
    final who = await pickPeople(
      context,
      title: 'Quem fez o planograma?',
      subtitle: subtitle,
    );
    if (who == null || who.isEmpty) return null;
    return [for (final person in who) person.fullName];
  }

  Future<void> _markWhole() async {
    final names = await _who(_p!.name);
    if (names == null) return;
    markWhole(_p!, names, ServerClock.now());
    await _save();
  }

  Future<void> _clear() async {
    clearDone(_p!);
    await _save();
  }

  Future<void> _startPartial() async {
    _p!.partial = true;
    await _save();
  }

  Future<void> _toggleGondola(PlanogramaGondola g) async {
    final p = _p!;
    if (g.done) {
      markGondola(p, g.item, false, const [], ServerClock.now());
    } else {
      final names = await _who(gondolaTitle(_items[g.item]));
      if (names == null) return;
      markGondola(p, g.item, true, names, ServerClock.now());
    }
    await _save();
  }

  Future<void> _replace() async {
    final p = _p!;
    final pdf = await pickPlanogramaPdf(context);
    if (pdf == null || !mounted) return;
    final details = await askPlanogramaDetails(
      context,
      title: 'Substituir PDF',
      pages: pdf.pages,
      startPage: p.startPage <= pdf.pages ? p.startPage : 1,
      askName: false,
    );
    if (details == null) return;
    await _service.replace(
      p,
      pdf: pdf.bytes,
      pageCount: pdf.pages,
      startPage: details.startPage,
      by: await myName(),
    );
    if (!mounted) return;
    final available = availablePages(p);
    final assigned = assignedPages(p);
    if (available != assigned) {
      final edit = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('As páginas não batem certo'),
          content: Text(
            'O novo PDF tem $available páginas de gôndolas; '
            'estão atribuídas $assigned.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Depois'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Editar gôndolas'),
            ),
          ],
        ),
      );
      if (edit == true && mounted) await assignGondolas(context, p.syncUuid);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Apagar o planograma ${_p!.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Apagar',
              style: TextStyle(color: context.colors.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _service.delete(_p!);
    if (mounted) Navigator.of(context).pop();
  }

  String _stateLine(MapaPlanograma p, DateFormat fmt) =>
      switch (planogramaState(p)) {
        PlanogramaState.feito => [
          'Feito',
          if (p.doneByNames.isNotEmpty) 'por ${joinNames(p.doneByNames)}',
          if (p.doneAt case final at?) fmt.format(at),
        ].join(' '),
        PlanogramaState.parcial => gondolasProgressText(p),
        PlanogramaState.porFazer =>
          p.partial ? gondolasProgressText(p) : 'Ainda por fazer',
      };

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Este planograma foi apagado.')),
      );
    }
    final canEdit = AccountService.instance.access.canEditMapa;
    final fmt = DateFormat("d/M 'às' HH:mm");
    final review = needsReview(p, _items.keys.toSet());
    final state = planogramaState(p);
    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Ver PDF completo',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PlanogramaPagesScreen(uuid: p.syncUuid),
              ),
            ),
          ),
          if (canEdit)
            PopupMenuButton<VoidCallback>(
              tooltip: 'Mais',
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => assignGondolas(context, p.syncUuid),
                  child: const Text('Editar gôndolas'),
                ),
                PopupMenuItem(
                  value: _replace,
                  child: const Text('Substituir PDF'),
                ),
                PopupMenuItem(value: _delete, child: const Text('Apagar')),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ReadableWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            children: [
              Text(
                _stateLine(p, fmt),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: state == PlanogramaState.feito
                      ? context.colors.onSurface
                      : context.warningText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                pagesAssignedText(p),
                style: TextStyle(
                  color: assignedPages(p) == availablePages(p)
                      ? context.muted
                      : context.warningText,
                ),
              ),
              if (review)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Precisa de revisão',
                    style: TextStyle(
                      color: context.warningText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (state != PlanogramaState.feito)
                    FilledButton.icon(
                      onPressed: p.gondolas.isEmpty ? null : _markWhole,
                      icon: const Icon(Icons.check),
                      label: const Text('Feito'),
                    ),
                  if (state != PlanogramaState.porFazer || p.partial)
                    OutlinedButton(
                      onPressed: _clear,
                      child: const Text('Por fazer'),
                    ),
                  if (state == PlanogramaState.porFazer &&
                      !p.partial &&
                      p.gondolas.length > 1)
                    OutlinedButton(
                      onPressed: _startPartial,
                      child: const Text('Parcialmente feito'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Gôndolas', style: Theme.of(context).textTheme.titleMedium),
              if (p.gondolas.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Ainda não tem gôndolas.',
                    style: TextStyle(color: context.muted),
                  ),
                ),
              for (final (i, g) in p.gondolas.indexed)
                Card(
                  margin: const EdgeInsets.only(top: 8),
                  child: ListTile(
                    leading: p.partial
                        ? Checkbox(
                            value: g.done,
                            onChanged: (_) => _toggleGondola(g),
                          )
                        : CircleAvatar(child: Text('${i + 1}')),
                    title: Text('Gôndola ${i + 1} de ${p.gondolas.length}'),
                    subtitle: Text(
                      '${gondolaTitle(_items[g.item])} · '
                      '${pagesText(pagesFor(p, g.item))}',
                      style: TextStyle(
                        color: _items.containsKey(g.item)
                            ? context.muted
                            : context.warningText,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
