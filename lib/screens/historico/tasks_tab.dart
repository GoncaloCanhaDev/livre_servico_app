part of '../historico_screen.dart';

class _TasksTab extends StatefulWidget {
  const _TasksTab();
  @override
  State<_TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends State<_TasksTab>
    with AutomaticKeepAliveClientMixin, _ReloadWhenOpen {
  @override
  HistoricoTab get tab => HistoricoTab.tarefas;

  @override
  bool get wantKeepAlive => true;
  late Future<List<_TasksRow>> _future;

  /// The Diárias and the Listas 2.0 they show.
  List<Listenable> get _sources => [
    DailyTasksService.instance,
    Visivel2Service.instance,
    Auto2Service.instance,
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

  Future<List<_TasksRow>> _load() async {
    final all = await DailyTasksService.instance.history(includeDeleted: true);
    final lists = await _Listas2ByDay.load();
    final rows = [
      for (final t in all)
        _TasksRow(
          tasks: t,
          visiveis: lists.visiveis(t.serviceDay),
          autoCount: lists.autoCount(t.serviceDay),
        ),
    ];
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final query = _HistoricoQuery.of(context);
    final dayFmt = DateFormat("EEEE, d 'de' MMM y", 'pt_PT');
    return FutureBuilder<List<_TasksRow>>(
      future: _future,
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = _searched(
          query,
          snap.data!,
          (r) => dailyTasksSearchText(r.tasks),
        );
        if (items.isEmpty) return _emptyOr(query, 'Sem registos de tarefas.');
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 4),
          itemBuilder: (_, i) {
            final r = items[i];
            final t = r.tasks;

            final allTasks = <_TaskEntry>[
              _TaskEntry(
                'Kiwi Abertura',
                notDone: t.notDone['kiwi_abertura'],
                autoMark: t.autoMarks['kiwi_abertura'],
                t.kiwiAbertura,
                byNames: resolveNames(t.kiwiAberturaByNames, t.kiwiAberturaBy),
                backdated: t.backdatedTaskKeys.contains('kiwi_abertura'),
              ),
              _TaskEntry(
                'Alterações de Preço (${t.alteracoesPrecoCount})',
                notDone: t.notDone['alteracoes_preco'],
                autoMark: t.autoMarks['alteracoes_preco'],
                t.alteracoesPreco,
                byNames: resolveNames(
                  t.alteracoesPrecoByNames,
                  t.alteracoesPrecoBy,
                ),
                backdated: t.backdatedTaskKeys.contains('alteracoes_preco'),
              ),
              _TaskEntry(
                'Verificação de Temperaturas',
                notDone: t.notDone['verificacao_temperaturas'],
                autoMark: t.autoMarks['verificacao_temperaturas'],
                t.verificacaoTemperaturas,
                byNames: resolveNames(
                  t.verificacaoTemperaturasByNames,
                  t.verificacaoTemperaturasBy,
                ),
                backdated: t.backdatedTaskKeys.contains(
                  'verificacao_temperaturas',
                ),
              ),
              _TaskEntry(
                'Preenchimento do Quadro',
                notDone: t.notDone['preenchimento_quadro'],
                autoMark: t.autoMarks['preenchimento_quadro'],
                t.preenchimentoQuadro,
                byNames: resolveNames(
                  t.preenchimentoQuadroByNames,
                  t.preenchimentoQuadroBy,
                ),
                backdated: t.backdatedTaskKeys.contains('preenchimento_quadro'),
              ),
              _TaskEntry(
                r.visiveis.isEmpty
                    ? 'Lista Visível'
                    : 'Lista Visível '
                          '(${r.visiveis.fold(0, (s, v) => s + v.itens)} itens)',
                notDone: t.notDone['lista_visivel'],
                autoMark: t.autoMarks['lista_visivel'],
                t.listaVisivel || r.visiveis.isNotEmpty,
                byNames: t.listaVisivel
                    ? t.listaVisivelByNames
                    : {for (final v in r.visiveis) ...v.byNames}.toList(),
                backdated: t.listaVisivel
                    ? t.backdatedTaskKeys.contains('lista_visivel')
                    : r.visiveis.isNotEmpty &&
                          r.visiveis.every((v) => v.backdated),
              ),
              _TaskEntry(
                r.autoCount == 0
                    ? 'Lista Automática'
                    : 'Lista Automática (${r.autoCount} enviada'
                          '${r.autoCount == 1 ? '' : 's'})',
                notDone: t.notDone['lista_automatica'],
                autoMark: t.autoMarks['lista_automatica'],
                t.listaAutomatica || r.autoCount > 0,
                byNames: t.listaAutomaticaByNames,
                backdated: t.backdatedTaskKeys.contains('lista_automatica'),
              ),
              _TaskEntry(
                '${ValidadesTurno.manha.label} (${t.verificacaoValidadesCount})'
                '${_leftText(t, ValidadesTurno.manha)}',
                notDone: t.notDone['verificacao_validades'],
                autoMark: t.autoMarks['verificacao_validades'],
                t.verificacaoValidades,
                byNames: resolveNames(
                  t.verificacaoValidadesByNames,
                  t.verificacaoValidadesBy,
                ),
                backdated: t.backdatedTaskKeys.contains(
                  'verificacao_validades',
                ),
              ),
              _TaskEntry(
                'Reunião · 14h',
                notDone: t.notDone['reuniao_tarde'],
                autoMark: t.autoMarks['reuniao_tarde'],
                t.reuniaoTarde,
                byNames: t.reuniaoTardeByNames,
                backdated: t.backdatedTaskKeys.contains('reuniao_tarde'),
              ),
              _TaskEntry(
                '${ValidadesTurno.noite.label} (${t.validadesNoiteCount})'
                '${_leftText(t, ValidadesTurno.noite)}',
                notDone: t.notDone['validades_noite'],
                autoMark: t.autoMarks['validades_noite'],
                t.validadesNoite,
                byNames: t.validadesNoiteByNames,
                backdated: t.backdatedTaskKeys.contains('validades_noite'),
              ),
              _TaskEntry(
                'Kiwi Fecho',
                notDone: t.notDone['kiwi_fecho'],
                autoMark: t.autoMarks['kiwi_fecho'],
                t.kiwiFecho,
                byNames: resolveNames(t.kiwiFechoByNames, t.kiwiFechoBy),
                backdated: t.backdatedTaskKeys.contains('kiwi_fecho'),
              ),
              _TaskEntry(
                'Reunião · 22h',
                notDone: t.notDone['reuniao_noite'],
                autoMark: t.autoMarks['reuniao_noite'],
                t.reuniaoNoite,
                byNames: t.reuniaoNoiteByNames,
                backdated: t.backdatedTaskKeys.contains('reuniao_noite'),
              ),
            ];
            final totalTasks = allTasks.length;
            final doneCount = allTasks.where((e) => e.done).length;
            final notDoneCount = allTasks
                .where((e) => !e.done && e.notDone != null)
                .length;

            return _dimmedIfDeleted(
              deleted: t.syncDeletedAt != null,
              child: _HistoryDismissible(
                itemKey: ValueKey(t.id),
                deletePromptName: 'registo de tarefas',
                onDelete: () async {
                  await DailyTasksService.instance.delete(t.id);
                },
                onSendWhatsApp: (ctx) async {
                  String s(_TaskEntry e) => e.done
                      ? '✅ ${e.label}'
                      : e.notDone != null
                      ? '❌ ${e.label} — ${e.notDone!.reason}'
                      : '⬜ ${e.label}';
                  final lines = allTasks.map(s).join('\n');
                  final msg =
                      '📋 Tarefas (${dayFmt.format(t.serviceDay)})\n'
                      '$lines\n'
                      'Total: $doneCount/$totalTasks';
                  await WhatsAppService.sendWithConfirm(ctx, msg);
                },
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    initiallyExpanded: i == 0,
                    shape: const Border(),
                    title: Text(
                      _dayTitle(t.serviceDay, DateTime.now()),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$doneCount/$totalTasks feitas'
                          '${notDoneCount == 0 ? '' : ' · $notDoneCount não feita${notDoneCount == 1 ? '' : 's'}'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: notDoneCount > 0
                                ? context.warningText
                                : context.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: doneCount / totalTasks,
                            minHeight: 6,
                            backgroundColor: context.hairline,
                            color: doneCount == totalTasks
                                ? context.colors.primary
                                : Colors.green.shade400,
                          ),
                        ),
                      ],
                    ),
                    trailing: Icon(
                      doneCount == totalTasks
                          ? Icons.check_circle
                          : Icons.expand_more,
                      color: doneCount == totalTasks
                          ? context.colors.primary
                          : context.faint,
                    ),
                    children: [
                      for (final e in allTasks)
                        _taskTile(
                          context,
                          e.label,
                          e.done,
                          byNames: e.byNames,
                          backdated: e.backdated,
                          notDone: e.done ? null : e.notDone,
                          autoMark: e.done ? e.autoMark : null,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TaskEntry {
  const _TaskEntry(
    this.label,
    this.done, {
    this.byNames = const [],
    this.backdated = false,
    this.notDone,
    this.autoMark,
  });
  final String label;
  final bool done;
  final List<String> byNames;
  final bool backdated;

  /// Set when marked Não feita (and not done after all).
  final NotDone? notDone;

  /// Set when the app marked it by itself.
  final AutoMark? autoMark;
}

class _TasksRow {
  _TasksRow({
    required this.tasks,
    required this.visiveis,
    required this.autoCount,
  });
  final DailyTasks tasks;
  final List<Visivel2Entry> visiveis;
  final int autoCount;
}

Widget _taskTile(
  BuildContext context,
  String label,
  bool done, {
  List<String> byNames = const [],
  bool backdated = false,
  NotDone? notDone,
  AutoMark? autoMark,
}) {
  final names = done ? byNames : notDone?.byNames ?? const <String>[];
  return ListTile(
    dense: true,
    leading: Icon(
      done
          ? Icons.check_circle
          : notDone != null
          ? Icons.cancel
          : Icons.radio_button_unchecked,
      size: 20,
      color: done
          ? context.colors.primary
          : notDone != null
          ? context.colors.error
          : context.greyedFill,
    ),
    title: Text(
      label,
      style: TextStyle(
        decoration: done ? TextDecoration.lineThrough : null,
        color: done || notDone != null ? null : context.faint,
      ),
    ),
    subtitle: notDone != null
        ? Text(
            'Não feita: ${notDone.reason}'
            '${backdated ? ' · Preenchido a posteriori' : ''}',
            style: TextStyle(fontSize: 12, color: context.colors.error),
          )
        : (done && backdated)
        ? Text(
            'Preenchido a posteriori',
            style: TextStyle(fontSize: 11, color: context.faint),
          )
        : autoMark != null
        ? Text(
            autoMark.confirmed
                ? 'Automática · confirmada por ${joinNames(autoMark.confirmedByNames)}'
                : 'Automática · por confirmar',
            style: TextStyle(
              fontSize: 11,
              color: autoMark.confirmed ? context.faint : context.warningText,
            ),
          )
        : null,
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if ((done || notDone != null) && backdated) ...[
          Icon(Icons.history_toggle_off, size: 16, color: context.faint),
          const SizedBox(width: 4),
        ],
        if (names.isNotEmpty) ...[
          const SizedBox(width: 4),
          _HistoryInitials(names: names),
        ],
      ],
    ),
  );
}

/// " · ficaram 5" when [turno] left artigos for the next window.
String _leftText(DailyTasks t, ValidadesTurno turno) {
  final left = t.validadesLeft(turno);
  return left > 0 ? ' · ficaram $left' : '';
}
