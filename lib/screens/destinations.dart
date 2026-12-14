import 'package:flutter/material.dart';

import 'avisos_screen.dart';
import '../services/account_service.dart';
import '../services/demo_mode.dart';
import 'dia_loja_screen.dart';
import 'documents_screen.dart';
import 'etiquetas_screen.dart';
import 'feedback_screen.dart';
import 'historico_screen.dart';
import 'horarios_screen.dart';
import 'info_screen.dart';
import 'inventory_screen.dart';
import 'listas2_screen.dart';
import 'mapa_screen.dart';
import 'loja_screen.dart';
import 'pedidos_screen.dart';
import 'people_screen.dart';
import 'replenishment_lists_screen.dart';
import 'reposicao_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'tasks_screen.dart';
import 'truck_form_screen.dart';
import 'tutorial_screen.dart';

/// A page opened from Home's buttons or the computer's side menu.
class Destination {
  const Destination(this.icon, this.label, this.page);

  final IconData icon;
  final String label;
  final Widget Function() page;

  /// The route opening it, named by [label] so the side menu knows which
  /// page is open.
  Route<void> route() => MaterialPageRoute(
    settings: RouteSettings(name: label),
    builder: (_) => page(),
  );
}

/// Home's buttons, in order: the day's work, then Loja (which holds the
/// store's people and reference pages, [lojaDestinations]). Erros e
/// sugestões is left out of the demo, which sends nothing online.
List<Destination> get homeDestinations => [
  Destination(Icons.local_shipping, 'Camiões', () => const TruckFormScreen()),
  Destination(Icons.shelves, 'Reposição', () => const ReposicaoScreen()),
  Destination(Icons.checklist, 'Listas 2.0', () => const Listas2Screen()),
  Destination(Icons.assignment, 'Inventários', () => const InventoryScreen()),
  Destination(Icons.sell_outlined, 'Etiquetas', () => const EtiquetasScreen()),
  Destination(Icons.task_alt, 'Tarefas', () => const TasksScreen()),
  Destination(Icons.receipt_long, 'Pedidos', () => const PedidosScreen()),
  Destination(Icons.history, 'Histórico', () => const HistoricoScreen()),
  lojaDestination,
  if (!DemoMode.active) feedbackDestination,
];

/// The store's management pages, opened from [LojaScreen].
List<Destination> get lojaDestinations => [
  Destination(Icons.people, 'Pessoas', () => const PeopleScreen()),
  Destination(Icons.calendar_month, 'Horários', () => const HorariosScreen()),
  Destination(
    Icons.table_chart_outlined,
    'Dia da loja',
    () => const DiaLojaScreen(),
  ),
  Destination(Icons.map_outlined, 'Mapa da loja', () => const MapaScreen()),
  Destination(Icons.info_outline, 'Informações', () => const InfoScreen()),
  Destination(
    Icons.description_outlined,
    'Documentos',
    () => const DocumentsScreen(),
  ),
  if (AccountService.instance.access.canSeeStats)
    Destination(Icons.insights, 'Estatísticas', () => const StatsScreen()),
];

final lojaDestination = Destination(
  Icons.storefront_outlined,
  'Loja',
  () => const LojaScreen(),
);

final feedbackDestination = Destination(
  Icons.feedback_outlined,
  'Erros e sugestões',
  () => const FeedbackScreen(),
);

/// The old lists, kept for the stores still using them: opened from
/// Definições → Funções antigas, not from Home.
final legacyListsDestination = Destination(
  Icons.archive_outlined,
  'Listas 1.0',
  () => const ReplenishmentListsScreen(),
);

final avisosDestination = Destination(
  Icons.campaign_outlined,
  'Avisos',
  () => const AvisosScreen(),
);

final settingsDestination = Destination(
  Icons.settings,
  'Definições',
  () => const SettingsScreen(),
);

final tutorialDestination = Destination(
  Icons.school_outlined,
  'Tutorial',
  () => const TutorialIndexScreen(),
);
