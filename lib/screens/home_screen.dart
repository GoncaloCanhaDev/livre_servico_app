import 'package:flutter/material.dart';

import '../app_version.dart';
import '../services/account_service.dart';
import '../services/browser_stub.dart'
    if (dart.library.js_interop) '../services/browser_web.dart';
import '../services/demo_mode.dart';
import '../theme.dart';
import 'avisos_screen.dart';
import 'auto_marks_screen.dart';
import 'destinations.dart';
import 'settings_screen.dart';
import 'tabs/automaticas2_tab.dart';
import 'tabs/daily_tasks_tab.dart';
import 'tabs/visivel2_tab.dart';
import 'tutorial_screen.dart';
import 'widgets/app_frame.dart';
import 'widgets/admin_card.dart';
import 'widgets/avisos_card.dart';
import 'widgets/beta_badge.dart';
import 'widgets/etiquetas_card.dart';
import 'widgets/join_requests_card.dart';
import 'widgets/profile_request_card.dart';
import 'widgets/release_notes_dialog.dart';
import 'widgets/sync_status.dart';
import 'widgets/my_horario_card.dart';
import 'widgets/today_card.dart';
import 'widgets/wide_layout.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // The website keeps the store's data in the browser: ask it not to
    // erase it (Safari does after a week away). Not for the demo.
    if (!DemoMode.active) keepBrowserStorage();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => showReleaseNotesIfNew(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'Livre Serviço Companion',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: 6),
            Text(
              'v$appVersion',
              style: TextStyle(fontSize: 12, color: Colors.white70),
            ),
            SizedBox(width: 8),
            BetaBadge(),
          ],
        ),
        actions: [
          const SyncStatusButton(),
          ListenableBuilder(
            listenable: AccountService.instance,
            builder: (context, _) =>
                AccountService.instance.store?.personId == null
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Avisos',
                    icon: const Icon(Icons.campaign_outlined),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AvisosScreen()),
                    ),
                  ),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
        ],
      ),
      body: SafeArea(
        child: hasSideMenu(context)
            ? const _Dashboard()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._cards,
                    // Some buttons depend on the account (Estatísticas).
                    ListenableBuilder(
                      listenable: AccountService.instance,
                      builder: (context, _) => GridView.count(
                        // Four across on a computer's wider column.
                        crossAxisCount: MediaQuery.sizeOf(context).width >= 600
                            ? 4
                            : 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        mainAxisExtent: 76,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (final d in homeDestinations)
                            _NavButton(
                              icon: d.icon,
                              label: d.label,
                              onPressed: () =>
                                  Navigator.of(context).push(d.route()),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Home's cards, from the most urgent: what asks for attention, then the day.
const _cards = [
  AvisosCard(),
  ProfileRequestCard(),
  AdminCard(),
  JoinRequestsCard(),
  AutoMarksCard(),
  EtiquetasCard(),
  TutorialCard(),
  MyHorarioCard(),
  TodayCard(),
];

/// Home beside the computer's side menu (which has the buttons): the cards
/// on the left, and the day's work open beside them to do right there: the
/// Diárias and, with room, Listas 2.0 (Automáticas and Visível).
class _Dashboard extends StatelessWidget {
  const _Dashboard();

  @override
  Widget build(BuildContext context) {
    final listas = MediaQuery.sizeOf(context).width >= 1180;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _cards,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _Panel(
              title: 'Tarefas diárias',
              open: homeDestinations.firstWhere((d) => d.label == 'Tarefas'),
              child: const DailyTasksTab(),
            ),
          ),
          if (listas) ...[
            const SizedBox(width: 16),
            Expanded(
              child: _Panel(
                title: 'Listas 2.0',
                open: homeDestinations.firstWhere(
                  (d) => d.label == 'Listas 2.0',
                ),
                child: const _Listas2Tabs(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Listas 2.0's two lists, as tabs inside a dashboard panel.
class _Listas2Tabs extends StatelessWidget {
  const _Listas2Tabs();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TabBar(
            labelColor: context.colors.onSurface,
            unselectedLabelColor: context.muted,
            tabs: const [
              Tab(text: 'Automáticas'),
              Tab(text: 'Visível'),
            ],
          ),
          const Expanded(
            child: TabBarView(children: [Automaticas2Tab(), Visivel2Tab()]),
          ),
        ],
      ),
    );
  }
}

/// A part of another page shown on the dashboard, with a link to [open] the
/// whole page.
class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.open, required this.child});

  final String title;
  final Destination open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PanelHeading(
            title,
            action: TextButton.icon(
              onPressed: () => Navigator.of(context).push(open.route()),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text('Abrir ${open.label}'),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: Icon(icon),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
      onPressed: onPressed,
    );
  }
}
