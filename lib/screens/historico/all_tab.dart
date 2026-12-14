part of '../historico_screen.dart';

/// What a Tudo line is searched by: its date, texts and who.
String _dayItemText(_DayItem i) =>
    [dateWords(i.time), i.title, i.subtitle, ...i.names].join(' ');

/// "Hoje", "Ontem" or the day's date (the year only when not this one).
String _dayTitle(DateTime day, DateTime now) {
  final today = currentServiceDay(now);
  if (day.isAtSameMomentAs(today)) return 'Hoje';
  if (day.isAtSameMomentAs(currentServiceDay(today.subtract(_aDay)))) {
    return 'Ontem';
  }
  final fmt = day.year == today.year
      ? DateFormat("EEEE, d 'de' MMMM", 'pt_PT')
      : DateFormat("EEEE, d 'de' MMMM y", 'pt_PT');
  final s = fmt.format(day);
  return s[0].toUpperCase() + s.substring(1);
}

/// From a service day's 05:00, back into the day before (whatever the
/// clocks did).
const _aDay = Duration(hours: 20);

class _AllTab extends StatefulWidget {
  const _AllTab();
  @override
  State<_AllTab> createState() => _AllTabState();
}

class _AllTabState extends State<_AllTab>
    with AutomaticKeepAliveClientMixin, _ReloadWhenOpen {
  @override
  HistoricoTab get tab => HistoricoTab.tudo;

  @override
  bool get wantKeepAlive => true;
  late Future<Map<DateTime, List<_DayItem>>> _future;

  /// The filter chip chosen ([_ItemType.filter]); null shows everything.
  String? _filter;

  List<Listenable> get _sources => [
    TruckService.instance,
    OpeningListService.instance,
    AutoListService.instance,
    Auto2Service.instance,
    Visivel2Service.instance,
    ReportListService.instance,
    VisualListService.instance,
    DailyTasksService.instance,
    InventoryService.instance,
    PedidoService.instance,
  ];

  @override
  void initState() {
    super.initState();
    _future = _load();
    for (final s in _sources) {
      s.addListener(_changed);
    }
  }

  @override
  void dispose() {
    for (final s in _sources) {
      s.removeListener(_changed);
    }
    super.dispose();
  }

  @override
  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  /// Every record, deleted ones included, as lines grouped by day. The rows
  /// are the database's shared copies ([LocalCollection.allReadOnly]): only
  /// read here to build the lines, never changed. Between kinds it lets a
  /// frame through, so a year of history doesn't hold the screen still.
  Future<Map<DateTime, List<_DayItem>>> _load() async {
    final db = LocalDb.instance;
    Future<List<T>> read<T extends SyncedRow>(LocalCollection<T> c) async {
      await Future<void>.delayed(Duration.zero);
      return c.allReadOnly(includeDeleted: true);
    }

    final items = <_DayItem>[];

    // Trucks
    final trucks = await read(db.truckReceptions);
    for (final t in trucks) {
      final parts = <String>[
        if (t.licensePlate != null) t.licensePlate!,
        if (t.supplier != null) t.supplier!,
      ];
      items.add(
        _DayItem(
          type: _ItemType.truck,
          time: t.arrivalTime,
          title: truckTitle(t),
          subtitle:
              '${parts.isNotEmpty ? '${parts.join(' · ')} · ' : ''}${t.totalPallets} paletes',
          names: resolveNames(t.createdByNames, t.createdByInitials),
          deleted: t.syncDeletedAt != null,
          warn: t.issues != null,
        ),
      );
    }

    // Opening lists (only finalized)
    final openings = await read(db.openingLists);
    for (final o in openings) {
      if (!o.isFinalized) continue;
      items.add(
        _DayItem(
          type: _ItemType.opening,
          time: o.finalizedAt ?? o.serviceDay,
          title: 'Lista de Abertura',
          subtitle:
              'Cong: ${o.congelados} · OPLS: ${o.opls} · NP: ${o.naoPereciveis} · Total: ${o.total}',
          names: resolveNames(o.createdByNames, o.createdByInitials),
          deleted: o.syncDeletedAt != null,
        ),
      );
    }

    // Auto lists
    final autos = await read(db.autoLists);
    for (final a in autos) {
      items.add(
        _DayItem(
          type: _ItemType.auto,
          time: a.createdAt,
          title: 'Lista Automática (1.0)',
          subtitle:
              'Cong: ${a.congelados} · OPLS: ${a.opls} · NP: ${a.naoPereciveis} · Total: ${a.total}',
          names: resolveNames(a.createdByNames, a.createdByInitials),
          deleted: a.syncDeletedAt != null,
        ),
      );
    }

    // Automáticas 2.0, one line per item sent
    final autos2 = await read(db.auto2Entries);
    for (final a in autos2) {
      items.add(
        _DayItem(
          type: _ItemType.auto2,
          time: a.createdAt,
          title: 'Automáticas · ${a.label}',
          subtitle: a.summary,
          names: a.byNames,
          deleted: a.syncDeletedAt != null,
        ),
      );
    }

    // Reports (only finalized)
    final reports = await read(db.reportLists);
    for (final r in reports) {
      if (!r.isFinalized) continue;
      items.add(
        _DayItem(
          type: _ItemType.report,
          time: r.finalizedAt ?? r.serviceDay,
          title: 'Relatório',
          subtitle:
              'DSV: ${r.diasSemVendas} · Reg: ${r.regularizacoes} · Mas: ${r.massiva} · Rep: ${r.repetidos} · Total: ${r.total}',
          names: resolveNames(r.createdByNames, r.createdByInitials),
          deleted: r.syncDeletedAt != null,
        ),
      );
    }

    // Visual lists
    final visuals = await read(db.visualLists);
    for (final v in visuals) {
      items.add(
        _DayItem(
          type: _ItemType.visual,
          time: v.createdAt,
          title: 'Lista Visual',
          subtitle: '${v.itensPicados} itens picados',
          names: resolveNames(v.createdByNames, v.createdByInitials),
          deleted: v.syncDeletedAt != null,
        ),
      );
    }

    // Visível 2.0
    final visiveis = await read(db.visivel2Entries);
    for (final v in visiveis) {
      items.add(
        _DayItem(
          type: _ItemType.visivel2,
          time: v.createdAt,
          title: 'Visível',
          subtitle: '${v.itens} itens picados',
          names: v.byNames,
          deleted: v.syncDeletedAt != null,
        ),
      );
    }

    // Tasks (same counting as the Tarefas tab)
    final tasks = await read(db.dailyTasks);
    final lists2 = await _Listas2ByDay.load();
    for (final t in tasks) {
      final flags = <bool>[
        t.kiwiAbertura,
        t.alteracoesPreco,
        t.verificacaoTemperaturas,
        t.preenchimentoQuadro,
        t.listaVisivel || lists2.visiveis(t.serviceDay).isNotEmpty,
        t.listaAutomatica || lists2.autoCount(t.serviceDay) > 0,
        t.verificacaoValidades,
        t.reuniaoTarde,
        t.validadesNoite,
        t.kiwiFecho,
        t.reuniaoNoite,
      ];
      final total = flags.length;
      final doneCount = flags.where((v) => v).length;
      items.add(
        _DayItem(
          type: _ItemType.tasks,
          time: t.lastUpdatedAt ?? t.serviceDay,
          title: 'Tarefas Diárias',
          subtitle:
              '$doneCount/$total feitas'
              '${t.notDone.isEmpty ? '' : ' · ${t.notDone.length} não feita${t.notDone.length == 1 ? '' : 's'}'}',
          deleted: t.syncDeletedAt != null,
          warn: t.notDone.isNotEmpty,
        ),
      );
    }

    // Inventories
    final invs = await read(db.inventories);
    for (final inv in invs) {
      if (inv.isToDo) continue; // planned, not done: not history yet
      items.add(
        _DayItem(
          type: _ItemType.inventory,
          time: inv.createdAt,
          title: 'Inventário · ${inv.name}',
          subtitle: '${formatCents(inv.valueCents)} €',
          names: resolveNames(inv.createdByNames, inv.createdByInitials),
          deleted: inv.syncDeletedAt != null,
          warn: inv.valueCents < 0,
        ),
      );
    }

    // Pedidos
    final pedidos = await read(db.pedidos);
    for (final p in pedidos) {
      items.add(
        _DayItem(
          type: _ItemType.pedido,
          time: p.createdAt,
          title: p.numero == null ? 'Pedido' : 'Pedido ${p.numero}',
          subtitle: [
            ?p.supplier,
            p.isFinalized
                ? 'Concluído'
                : p.isOverdue
                ? 'Atrasado'
                : 'A decorrer',
          ].join(' · '),
          deleted: p.syncDeletedAt != null,
          warn: p.isOverdue,
        ),
      );
    }

    final byDay = groupByServiceDay(items, (item) => item.time);
    for (final list in byDay.values) {
      list.sort((a, b) => b.time.compareTo(a.time));
    }
    return byDay;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final query = _HistoricoQuery.of(context);
    return FutureBuilder<Map<DateTime, List<_DayItem>>>(
      future: _future,
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final filters = <String>{
          for (final t in _ItemType.values)
            if (snap.data!.values.any((l) => l.any((i) => i.type == t)))
              t.filter,
        };
        final filter = filters.contains(_filter) ? _filter : null;
        final grouped = {
          for (final e in snap.data!.entries)
            if (_searched(query, [
                  for (final i in e.value)
                    if (filter == null || i.type.filter == filter) i,
                ], _dayItemText)
                case final items when items.isNotEmpty)
              e.key: items,
        };
        final days = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
        final now = DateTime.now();
        return Column(
          children: [
            if (filters.length > 1)
              _FilterChips(
                filters: filters.toList(),
                selected: filter,
                onSelected: (f) => setState(() => _filter = f),
              ),
            Expanded(
              child: days.isEmpty
                  ? (query.trim().isEmpty && filter == null
                        ? _emptyMsg('Sem histórico.')
                        : _emptyMsg('Sem resultados.'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                      itemCount: days.length,
                      itemBuilder: (_, i) => _DayCard(
                        title: _dayTitle(days[i], now),
                        items: grouped[days[i]]!,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.filters,
    required this.selected,
    required this.onSelected,
  });

  final List<String> filters;
  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget chip(String label, String? value) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected == value,
        onSelected: (_) => onSelected(value),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Row(
        children: [chip('Todos', null), for (final f in filters) chip(f, f)],
      ),
    );
  }
}

/// One day of Tudo: its title and how many records, then a line per
/// record, newest first.
class _DayCard extends StatelessWidget {
  const _DayCard({required this.title, required this.items});

  final String title;
  final List<_DayItem> items;

  @override
  Widget build(BuildContext context) {
    final n = items.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
                Text(
                  n == 1 ? '1 registo' : '$n registos',
                  style: TextStyle(fontSize: 12, color: context.muted),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: context.hairline),
          for (final (i, item) in items.indexed)
            _TimelineRow(item: item, last: i == items.length - 1),
        ],
      ),
    );
  }
}

/// A Tudo line: the time, a circle in its kind's colour, what and who.
/// Tapping it opens its tab.
class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.item, required this.last});

  final _DayItem item;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final type = item.type;
    final fg = context.isDark ? type.color.shade200 : type.color.shade800;
    final row = InkWell(
      onTap: () {
        final index = _HistoricoQuery.tabsOf(context).indexOf(type.tab);
        if (index >= 0) DefaultTabController.maybeOf(context)?.animateTo(index);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(
                DateFormat('HH:mm').format(item.time),
                style: TextStyle(
                  fontSize: 12,
                  color: context.muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: context.tint(type.color, 100),
                shape: BoxShape.circle,
              ),
              child: Icon(type.icon, size: 18, color: fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      decoration: item.deleted
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: item.warn ? context.warningText : context.muted,
                      fontWeight: item.warn ? FontWeight.w600 : null,
                    ),
                  ),
                ],
              ),
            ),
            if (item.names.isNotEmpty) ...[
              const SizedBox(width: 8),
              _HistoryInitials(names: item.names),
            ],
          ],
        ),
      ),
    );
    final shown = item.deleted
        ? IgnorePointer(child: Opacity(opacity: 0.4, child: row))
        : row;
    if (last) return shown;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        shown,
        Divider(height: 1, indent: 102, color: context.hairline),
      ],
    );
  }
}
