part of '../historico_screen.dart';

/// The Listas 1.0 (Abertura, Automáticas, Relatório, Visual) in one tab,
/// one at a time through chips: they are a função antiga now.
class _Listas1Tab extends StatefulWidget {
  const _Listas1Tab();
  @override
  State<_Listas1Tab> createState() => _Listas1TabState();
}

enum _Lista1 {
  abertura('Abertura'),
  automaticas('Automáticas'),
  relatorio('Relatório'),
  visual('Visual');

  const _Lista1(this.label);
  final String label;
}

class _Listas1TabState extends State<_Listas1Tab>
    with AutomaticKeepAliveClientMixin {
  var _shown = _Lista1.abertura;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              for (final l in _Lista1.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(l.label),
                    selected: l == _shown,
                    onSelected: (_) => setState(() => _shown = l),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: switch (_shown) {
            _Lista1.abertura => const _OpeningTab(),
            _Lista1.automaticas => const _AutoTab(),
            _Lista1.relatorio => const _ReportTab(),
            _Lista1.visual => const _VisualTab(),
          },
        ),
      ],
    );
  }
}
