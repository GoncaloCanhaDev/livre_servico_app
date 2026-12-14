import 'package:flutter/material.dart';

import '../../models/etiqueta.dart';
import '../../services/etiqueta_service.dart';
import '../etiquetas_screen.dart';

/// On Home, the reminder that labels are waiting to be made: how many
/// artigos and labels are por fazer, opening Etiquetas. Nothing when none.
class EtiquetasCard extends StatefulWidget {
  const EtiquetasCard({super.key});

  @override
  State<EtiquetasCard> createState() => _EtiquetasCardState();
}

class _EtiquetasCardState extends State<EtiquetasCard> {
  final _service = EtiquetaService.instance;
  List<Etiqueta> _toDo = const [];

  @override
  void initState() {
    super.initState();
    _service.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _service.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final toDo = await _service.toDo();
    if (mounted) setState(() => _toDo = toDo);
  }

  @override
  Widget build(BuildContext context) {
    if (_toDo.isEmpty) return const SizedBox.shrink();
    final n = _toDo.length;
    final normal = _toDo.fold(0, (s, e) => s + e.normalCount);
    final promo = _toDo.fold(0, (s, e) => s + e.promoCount);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const Icon(Icons.sell_outlined),
        title: Text(
          n == 1
              ? '1 artigo com etiquetas por fazer'
              : '$n artigos com etiquetas por fazer',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(etiquetaCounts(normal, promo)),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            settings: const RouteSettings(name: 'Etiquetas'),
            builder: (_) => const EtiquetasScreen(),
          ),
        ),
      ),
    );
  }
}
