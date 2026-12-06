import 'package:flutter/material.dart';

import '../services/account_service.dart';
import 'destinations.dart';
import 'store_members_screen.dart';
import 'task_windows_screen.dart';
import 'widgets/wide_layout.dart';

/// Loja: the store's people, horários, reference pages and the settings
/// that run it, kept off Home so Home holds the day's work.
class LojaScreen extends StatelessWidget {
  const LojaScreen({super.key});

  /// What each of [lojaDestinations] holds, by label.
  static const _subtitles = {
    'Pessoas': 'A equipa da loja, por secção e turno.',
    'Horários': 'Quem trabalha em cada dia, e a que horas.',
    'Dia da loja': 'O relatório do dia, em imagem.',
    'Mapa da loja': 'A planta, com planogramas, expositores e paletes.',
    'Informações': 'Dados da loja, protocolos, avarias e contactos.',
    'Documentos': 'Os PDFs de consulta.',
    'Estatísticas': 'Como correu a semana ou o mês.',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Loja')),
      body: SafeArea(
        child: ReadableWidth(
          child: ListenableBuilder(
            listenable: AccountService.instance,
            builder: (context, _) {
              final account = AccountService.instance;
              return ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final d in lojaDestinations)
                    _Item(
                      icon: d.icon,
                      title: d.label,
                      subtitle: _subtitles[d.label],
                      onTap: () => Navigator.of(context).push(d.route()),
                    ),
                  if (account.store?.personId != null)
                    _Item(
                      icon: avisosDestination.icon,
                      title: avisosDestination.label,
                      subtitle: 'Os que recebeu e os que enviou.',
                      onTap: () =>
                          Navigator.of(context).push(avisosDestination.route()),
                    ),
                  if (account.store != null)
                    _Item(
                      icon: Icons.group,
                      title: 'Membros',
                      subtitle: account.access.canApprove
                          ? 'Quem pode abrir os dados da loja, e pedidos '
                                'para entrar.'
                          : 'Quem pode abrir os dados da loja.',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const StoreMembersScreen(),
                        ),
                      ),
                    ),
                  if (account.access.canEditTaskWindows)
                    _Item(
                      icon: Icons.schedule,
                      title: 'Horas das tarefas',
                      subtitle:
                          'Quando se faz cada tarefa e se é marcada sozinha.',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const TaskWindowsScreen(),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
