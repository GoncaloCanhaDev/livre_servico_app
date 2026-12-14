import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/auto2_entry.dart';
import '../models/auto_list.dart';
import '../models/auto_mark.dart';
import '../models/daily_tasks.dart';
import '../models/fold_text.dart';
import '../models/historico_search.dart';
import '../models/local_row.dart' show SyncedRow;
import '../models/inventory.dart';
import '../models/not_done.dart';
import '../models/opening_list.dart';
import '../models/pedido.dart';
import '../models/report_list.dart';
import '../models/truck_reception.dart';
import '../models/validades.dart';
import '../models/visivel2_entry.dart';
import '../models/visual_list.dart';
import '../services/auto2_service.dart';
import '../services/auto_list_service.dart';
import '../services/local_db.dart';
import '../services/daily_tasks_service.dart';
import '../services/inventory_service.dart';
import '../services/opening_list_service.dart';
import '../services/pedido_service.dart';
import '../services/report_list_service.dart';
import '../services/truck_service.dart';
import '../services/visivel2_service.dart';
import '../services/visual_list_service.dart';
import '../services/whatsapp_service.dart';
import '../theme.dart';
import 'widgets/person_picker.dart';
import 'widgets/wide_layout.dart';
import 'widgets/app_bar_tabs.dart';

part 'historico/common.dart';
part 'historico/all_tab.dart';
part 'historico/trucks_tab.dart';
part 'historico/opening_tab.dart';
part 'historico/auto_tab.dart';
part 'historico/auto2_tab.dart';
part 'historico/report_tab.dart';
part 'historico/visual_tab.dart';
part 'historico/visivel2_tab.dart';
part 'historico/tasks_tab.dart';
part 'historico/inventory_tab.dart';
part 'historico/pedidos_tab.dart';
part 'historico/listas1_tab.dart';

/// The Histórico's tabs. The four Listas 1.0 share one tab, shown only
/// when this store has any of them.
enum HistoricoTab {
  tudo('Tudo'),
  tarefas('Tarefas'),
  automaticas('Automáticas'),
  visivel('Visível'),
  camioes('Camiões'),
  inventarios('Inventários'),
  pedidos('Pedidos'),
  listas1('Listas 1.0');

  const HistoricoTab(this.label);
  final String label;
}

class HistoricoScreen extends StatefulWidget {
  const HistoricoScreen({super.key, this.initialTab = HistoricoTab.tudo});

  final HistoricoTab initialTab;

  @override
  State<HistoricoScreen> createState() => _HistoricoScreenState();
}

class _HistoricoScreenState extends State<HistoricoScreen> {
  /// The search text, shared with the tabs through [_HistoricoQuery].
  final _query = ValueNotifier('');
  final _searchCtrl = TextEditingController();
  bool _searching = false;

  /// The tabs shown, in order (Listas 1.0 only with 1.0 rows).
  late final List<HistoricoTab> _tabs = [
    for (final t in HistoricoTab.values)
      if (t != HistoricoTab.listas1 || _hasListas1) t,
  ];

  static bool get _hasListas1 {
    final db = LocalDb.instance;
    return db.openingLists.count +
            db.autoLists.count +
            db.reportLists.count +
            db.visualLists.count >
        0;
  }

  @override
  void dispose() {
    _query.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _closeSearch() {
    setState(() => _searching = false);
    _searchCtrl.clear();
    _query.value = '';
  }

  Future<void> _clearTab(HistoricoTab tab) async {
    switch (tab) {
      case HistoricoTab.tudo:
        await _clearEverything();
      case HistoricoTab.camioes:
        await TruckService.instance.deleteAll();
      case HistoricoTab.automaticas:
        await Auto2Service.instance.deleteAll();
      case HistoricoTab.visivel:
        await Visivel2Service.instance.deleteAll();
      case HistoricoTab.tarefas:
        await DailyTasksService.instance.deleteAll();
      case HistoricoTab.inventarios:
        await InventoryService.instance.deleteAll();
      case HistoricoTab.pedidos:
        await PedidoService.instance.deleteAll();
      case HistoricoTab.listas1:
        await OpeningListService.instance.deleteAll();
        await AutoListService.instance.deleteAll();
        await ReportListService.instance.deleteAll();
        await VisualListService.instance.deleteAll();
    }
  }

  Future<void> _clearEverything() async {
    await TruckService.instance.deleteAll();
    await OpeningListService.instance.deleteAll();
    await AutoListService.instance.deleteAll();
    await Auto2Service.instance.deleteAll();
    await ReportListService.instance.deleteAll();
    await VisualListService.instance.deleteAll();
    await Visivel2Service.instance.deleteAll();
    await DailyTasksService.instance.deleteAll();
    await InventoryService.instance.deleteAll();
    await PedidoService.instance.deleteAll();
  }

  Widget _body(HistoricoTab tab) => switch (tab) {
    HistoricoTab.tudo => const _AllTab(),
    HistoricoTab.tarefas => const _TasksTab(),
    HistoricoTab.automaticas => const _Auto2Tab(),
    HistoricoTab.visivel => const _Visivel2Tab(),
    HistoricoTab.camioes => const _TrucksTab(),
    HistoricoTab.inventarios => const _InventoryTab(),
    HistoricoTab.pedidos => const _PedidosTab(),
    HistoricoTab.listas1 => const _Listas1Tab(),
  };

  @override
  Widget build(BuildContext context) {
    final tabs = [for (final t in _tabs) Tab(text: t.label)];
    return DefaultTabController(
      length: tabs.length,
      initialIndex: _tabs.indexOf(widget.initialTab).clamp(0, tabs.length - 1),
      child: Builder(
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: _searching
                ? TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    onChanged: (v) => _query.value = v,
                    style: const TextStyle(color: Colors.white),
                    cursorColor: Colors.white,
                    decoration: const InputDecoration(
                      hintText: 'Procurar nome, matrícula, nº, data…',
                      hintStyle: TextStyle(color: Colors.white70),
                      border: InputBorder.none,
                    ),
                  )
                : const Text('Histórico'),
            actions: [
              if (_searching)
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Fechar pesquisa',
                  onPressed: _closeSearch,
                )
              else
                IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: 'Procurar',
                  onPressed: () => setState(() => _searching = true),
                ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (v) async {
                  final controller = DefaultTabController.of(ctx);
                  if (v == 'tab') {
                    final tab = _tabs[controller.index];
                    if (await _confirmHardDelete(
                      ctx,
                      'Apagar histórico de ${tab.label}?',
                    )) {
                      await _clearTab(tab);
                    }
                  } else if (v == 'all') {
                    if (await _confirmHardDelete(
                      ctx,
                      'Apagar TODO o histórico?',
                    )) {
                      await _clearEverything();
                    }
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'tab',
                    child: Text('Apagar separador atual'),
                  ),
                  PopupMenuItem(
                    value: 'all',
                    child: Text(
                      'Apagar todo o histórico',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ],
            bottom: appBarTabs(tabs, scrollable: true),
          ),
          body: ReadableWidth(
            maxWidth: 960,
            child: SafeArea(
              child: _HistoricoQuery(
                query: _query,
                tabs: _tabs,
                child: TabBarView(children: [for (final t in _tabs) _body(t)]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
