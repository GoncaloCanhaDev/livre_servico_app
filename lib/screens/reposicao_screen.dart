import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/opening_list.dart' show currentServiceDay, groupByServiceDay;
import '../models/reposicao.dart';
import '../models/truck_reception.dart';
import '../services/reposicao_service.dart';
import '../services/truck_service.dart';
import '../theme.dart';
import 'widgets/counter_row.dart';
import 'widgets/person_picker.dart';
import 'widgets/wide_layout.dart';

/// Who restocked what: "Hoje" (totals per departamento beside the paletes
/// the camiões brought, totals per person, and each record) and "Dias
/// anteriores" (the last 30 days, a card per day).
class ReposicaoScreen extends StatefulWidget {
  const ReposicaoScreen({super.key});

  @override
  State<ReposicaoScreen> createState() => _ReposicaoScreenState();
}

typedef _Today = ({List<Reposicao> entries, Map<String, int> arrived});

class _ReposicaoScreenState extends State<ReposicaoScreen> {
  final _service = ReposicaoService.instance;
  late Future<_Today> _today;
  late Future<List<Reposicao>> _before;

  @override
  void initState() {
    super.initState();
    _load();
    _service.addListener(_reload);
    TruckService.instance.addListener(_reload);
  }

  @override
  void dispose() {
    _service.removeListener(_reload);
    TruckService.instance.removeListener(_reload);
    super.dispose();
  }

  void _load() {
    final day = currentServiceDay();
    _today = () async {
      final entries = await _service.forServiceDay(day);
      final trucks = await TruckService.instance.forServiceDay(day);
      return (entries: entries, arrived: palletsArrivedByDepartment(trucks));
    }();
    _before = _service.before(day);
  }

  void _reload() => setState(_load);

  Future<void> _add() async {
    final form = await showReposicaoForm(context);
    if (form == null || !mounted) return;
    final people = await pickPeople(
      context,
      title: 'Quem repôs?',
      subtitle: '${form.departmentLabel} · ${form.totals.text}',
    );
    if (people == null || !mounted) return;
    await _service.save(
      Reposicao()
        ..at = DateTime.now()
        ..names = [for (final p in people) p.fullName]
        ..department = form.department
        ..paletes = form.totals.paletes
        ..meiasPaletes = form.totals.meiasPaletes
        ..carrinhos = form.totals.carrinhos
        ..note = form.note,
    );
  }

  Future<void> _edit(Reposicao r) async {
    final form = await showReposicaoForm(context, editing: r);
    if (form == null || !mounted) return;
    if (form.delete) {
      await _service.delete(r);
      return;
    }
    r
      ..department = form.department
      ..paletes = form.totals.paletes
      ..meiasPaletes = form.totals.meiasPaletes
      ..carrinhos = form.totals.carrinhos
      ..note = form.note;
    await _service.save(r);
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveTabs(
      title: const Text('Reposição'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: context.colors.primary,
        foregroundColor: Colors.white,
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Registar'),
      ),
      tabs: [('Hoje', _todayBody()), ('Dias anteriores', _beforeBody())],
    );
  }

  Widget _todayBody() => FutureBuilder<_Today>(
    future: _today,
    builder: (context, snap) {
      final data = snap.data;
      if (data == null) {
        return const Center(child: CircularProgressIndicator());
      }
      final (:entries, :arrived) = data;
      if (entries.isEmpty && arrived.isEmpty) {
        return const _Empty(
          'Nada reposto hoje.\nToque em Registar depois de repor.',
        );
      }
      final byDept = reposicaoByDepartment(entries);
      // Departamentos the camiões brought but nobody restocked yet, too.
      final depts = [
        for (final d in truckDepartments)
          if (byDept.containsKey(d.id) || arrived.containsKey(d.id)) d.id,
        for (final id in byDept.keys)
          if (!truckDepartments.any((d) => d.id == id)) id,
      ];
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          _SummaryCard(
            title: 'Por departamento',
            rows: [
              for (final id in depts)
                (
                  departmentLabelOf(id),
                  (byDept[id] ?? const ReposicaoTotals()).text,
                  arrived[id] == null
                      ? null
                      : 'Chegaram ${arrived[id]} '
                            '${arrived[id] == 1 ? 'palete' : 'paletes'}',
                ),
            ],
          ),
          if (entries.isNotEmpty) ...[
            _SummaryCard(
              title: 'Por pessoa',
              rows: [
                for (final MapEntry(:key, :value) in reposicaoByPerson(
                  entries,
                ).entries)
                  (key, value.text, null),
              ],
            ),
            const SizedBox(height: 8),
            for (final r in entries)
              _ReposicaoTile(reposicao: r, onTap: () => _edit(r)),
          ],
        ],
      );
    },
  );

  Widget _beforeBody() => FutureBuilder<List<Reposicao>>(
    future: _before,
    builder: (context, snap) {
      final items = snap.data;
      if (items == null) {
        return const Center(child: CircularProgressIndicator());
      }
      if (items.isEmpty) {
        return const _Empty('Nada registado nos últimos 30 dias.');
      }
      final days = groupByServiceDay(items, (r) => r.at);
      final fmt = DateFormat("EEEE, d 'de' MMMM", 'pt_PT');
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          for (final MapEntry(key: day, value: entries) in days.entries)
            _SummaryCard(
              title: _capitalize(fmt.format(day)),
              rows: [
                for (final MapEntry(:key, :value) in reposicaoByDepartment(
                  entries,
                ).entries)
                  (departmentLabelOf(key), value.text, null),
              ],
              footer: [
                for (final MapEntry(:key, :value) in reposicaoByPerson(
                  entries,
                ).entries)
                  '$key: ${value.text}',
              ].join('\n'),
            ),
        ],
      );
    },
  );
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.muted),
      ),
    ),
  );
}

/// A card of (label, value, note under the label) rows, with [footer]
/// text under them.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.title, required this.rows, this.footer});

  final String title;
  final List<(String, String, String?)> rows;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 6),
            for (final (label, value, note) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label),
                          if (note != null)
                            Text(
                              note,
                              style: TextStyle(
                                fontSize: 12,
                                color: context.faint,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        value,
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            if (footer case final footer? when footer.isNotEmpty) ...[
              const Divider(),
              Text(footer, style: TextStyle(color: context.muted)),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReposicaoTile extends StatelessWidget {
  const _ReposicaoTile({required this.reposicao, required this.onTap});

  final Reposicao reposicao;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = reposicao;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: PersonInitialsRow(names: r.names),
        title: Text(
          '${r.departmentLabel} · ${r.totals.text}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          [
            '${DateFormat('HH:mm').format(r.at)} · ${r.names.join(', ')}',
            if (r.note case final note? when note.isNotEmpty) note,
          ].join('\n'),
          style: TextStyle(color: context.muted),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

// ============================================================================
// The form
// ============================================================================

/// What [showReposicaoForm] returns, or [delete] for the one edited.
class ReposicaoFormResult {
  const ReposicaoFormResult({
    required this.department,
    required this.totals,
    this.note,
    this.delete = false,
  });

  final String department;
  final ReposicaoTotals totals;
  final String? note;
  final bool delete;

  String get departmentLabel => departmentLabelOf(department);
}

/// Asks for the departamento, the paletes, meias paletes and carrinhos and
/// a note; with [editing], changes that one (and offers to remove it).
Future<ReposicaoFormResult?> showReposicaoForm(
  BuildContext context, {
  Reposicao? editing,
}) => showDialog<ReposicaoFormResult>(
  context: context,
  builder: (_) => _ReposicaoForm(editing: editing),
);

class _ReposicaoForm extends StatefulWidget {
  const _ReposicaoForm({this.editing});
  final Reposicao? editing;

  @override
  State<_ReposicaoForm> createState() => _ReposicaoFormState();
}

class _ReposicaoFormState extends State<_ReposicaoForm> {
  final _note = TextEditingController();
  String? _department;
  int _paletes = 0;
  int _meias = 0;
  int _carrinhos = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.editing case final r?) {
      _department = r.department;
      _paletes = r.paletes;
      _meias = r.meiasPaletes;
      _carrinhos = r.carrinhos;
      _note.text = r.note ?? '';
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final dept = _department;
    final totals = ReposicaoTotals(
      paletes: _paletes,
      meiasPaletes: _meias,
      carrinhos: _carrinhos,
    );
    final error = dept == null
        ? 'Escolha o departamento.'
        : totals.isEmpty
        ? 'Indique quanto foi reposto.'
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final note = _note.text.trim();
    Navigator.pop(
      context,
      ReposicaoFormResult(
        department: dept!,
        totals: totals,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  void _set(void Function() change) => setState(() {
    change();
    _error = null;
  });

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;
    return AlertDialog(
      title: Text(editing == null ? 'Registar reposição' : 'Reposição'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in truckDepartments)
                  ChoiceChip(
                    label: Text(d.label),
                    selected: _department == d.id,
                    onSelected: (_) => _set(() => _department = d.id),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            CounterRow(
              label: 'Paletes',
              value: _paletes,
              onChanged: (v) => _set(() => _paletes = v),
            ),
            CounterRow(
              label: 'Meias paletes',
              value: _meias,
              onChanged: (v) => _set(() => _meias = v),
            ),
            CounterRow(
              label: 'Carrinhos',
              value: _carrinhos,
              onChanged: (v) => _set(() => _carrinhos = v),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nota (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error,
                  style: TextStyle(color: context.colors.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        if (editing != null)
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              ReposicaoFormResult(
                department: editing.department,
                totals: const ReposicaoTotals(),
                delete: true,
              ),
            ),
            child: Text(
              'Remover',
              style: TextStyle(color: context.colors.error),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(editing == null ? 'Continuar' : 'Guardar'),
        ),
      ],
    );
  }
}
