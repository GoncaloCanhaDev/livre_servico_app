import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/mapa.dart';
import '../services/account_service.dart';
import '../services/mapa_service.dart';
import '../theme.dart';
import 'mapa_zona_screen.dart';
import 'widgets/wide_layout.dart';

/// One grid cell, in the map's own pixels (before zooming).
const _cell = 28.0;
const _canvas = Size(mapaCols * _cell, mapaRows * _cell);

/// The background and border of a zone in [state].
(Color, Color) zonaColors(BuildContext context, ZonaState state) =>
    switch (state) {
      ZonaState.empty => (
        context.tint(Colors.blueGrey, 100),
        context.isDark ? Colors.blueGrey.shade300 : Colors.blueGrey.shade400,
      ),
      ZonaState.porFazer => (
        context.tint(Colors.orange, 200),
        context.isDark ? Colors.orange.shade300 : Colors.orange.shade800,
      ),
      ZonaState.feito => (
        context.tint(Colors.green, 200),
        context.isDark ? Colors.green.shade300 : Colors.green.shade700,
      ),
    };

enum _Drag { draw, move, resize }

/// Mapa da loja: the store drawn on a grid, each zone coloured by its
/// planogramas (orange with some to do, green with all done). Tapping a
/// zone opens it ([MapaZonaScreen]). Level 3+ draws the map in "Editar
/// planta": hold and drag on an empty spot to add a zone, hold a zone to
/// move it, hold its corner to resize it, tap it to rename or remove it.
class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  List<MapaZona>? _zones;
  bool _editing = false;
  bool _asList = false;
  final _view = TransformationController();
  bool _fitted = false;

  // The drag in progress while editing.
  _Drag? _drag;
  MapaZona? _dragZone;
  (int, int)? _dragStart;
  CellRect? _preview;

  @override
  void initState() {
    super.initState();
    _load();
    MapaService.instance.addListener(_load);
  }

  @override
  void dispose() {
    MapaService.instance.removeListener(_load);
    _view.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final zones = await MapaService.instance.zones();
    if (mounted) setState(() => _zones = zones);
  }

  bool get _canEdit => AccountService.instance.access.canEditMapa;

  (int, int) _cellAt(Offset p) => (
    (p.dx / _cell).floor().clamp(0, mapaCols - 1),
    (p.dy / _cell).floor().clamp(0, mapaRows - 1),
  );

  MapaZona? _zoneAt(int x, int y) {
    for (final z in _zones ?? const <MapaZona>[]) {
      if (x >= z.x && x < z.x + z.w && y >= z.y && y < z.y + z.h) return z;
    }
    return null;
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _open(MapaZona z) => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => MapaZonaScreen(uuid: z.syncUuid)));

  Future<void> _onTap(TapUpDetails d) async {
    final (x, y) = _cellAt(d.localPosition);
    final z = _zoneAt(x, y);
    if (z == null) {
      if (_editing) {
        _snack('Mantenha o dedo num sítio vazio e arraste para desenhar.');
      }
      return;
    }
    if (!_editing) return _open(z);
    final result = await showZonaDialog(context, zona: z);
    if (result == null) return;
    if (result.delete) {
      await MapaService.instance.delete(z.id);
      return;
    }
    z
      ..name = result.name
      ..kind = result.kind;
    await MapaService.instance.save(z);
  }

  void _onLongPressStart(LongPressStartDetails d) {
    final (x, y) = _cellAt(d.localPosition);
    final z = _zoneAt(x, y);
    HapticFeedback.selectionClick();
    setState(() {
      _dragStart = (x, y);
      _dragZone = z;
      if (z == null) {
        _drag = _Drag.draw;
        _preview = cellRectBetween(x, y, x, y);
      } else {
        _drag = x == z.x + z.w - 1 && y == z.y + z.h - 1
            ? _Drag.resize
            : _Drag.move;
        _preview = z.rect;
      }
    });
  }

  void _onLongPressMove(LongPressMoveUpdateDetails d) {
    final start = _dragStart;
    if (start == null) return;
    final (x, y) = _cellAt(d.localPosition);
    final z = _dragZone;
    final next = switch (_drag) {
      _Drag.draw => cellRectBetween(start.$1, start.$2, x, y),
      _Drag.move => movedRect(z!.rect, x - start.$1, y - start.$2),
      _Drag.resize => resizedRect(z!.rect, x, y),
      null => null,
    };
    if (next != _preview) setState(() => _preview = next);
  }

  Future<void> _onLongPressEnd(LongPressEndDetails _) async {
    final drag = _drag, zone = _dragZone, rect = _preview;
    setState(() {
      _drag = null;
      _dragZone = null;
      _dragStart = null;
      _preview = null;
    });
    if (drag == null || rect == null) return;
    final zones = _zones ?? const <MapaZona>[];
    if (overlapsZone(rect, zones, except: zone)) {
      _snack('Fica por cima de outra zona.');
      return;
    }
    if (drag == _Drag.draw) {
      final result = await showZonaDialog(context);
      if (result == null) return;
      await MapaService.instance.save(
        MapaZona()
          ..name = result.name
          ..kind = result.kind
          ..rect = rect
          ..createdAt = DateTime.now(),
      );
    } else if (zone != null && zone.rect != rect) {
      zone.rect = rect;
      await MapaService.instance.save(zone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zones = _zones;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Editar planta' : 'Mapa da loja'),
        actions: [
          if (!_editing)
            IconButton(
              icon: Icon(_asList ? Icons.map_outlined : Icons.view_list),
              tooltip: _asList ? 'Ver mapa' : 'Ver lista',
              onPressed: () => setState(() => _asList = !_asList),
            ),
          if (_canEdit && !_asList)
            IconButton(
              icon: Icon(_editing ? Icons.check : Icons.edit_outlined),
              tooltip: _editing ? 'Concluir' : 'Editar planta',
              onPressed: () => setState(() => _editing = !_editing),
            ),
        ],
      ),
      body: SafeArea(
        child: zones == null
            ? const Center(child: CircularProgressIndicator())
            : _asList
            ? _ZoneList(zones: zones, onOpen: _open)
            : Column(
                children: [
                  if (_editing)
                    _Hint(
                      'Mantenha o dedo num sítio vazio e arraste para '
                      'desenhar uma zona. Mantenha numa zona para a mover, '
                      'ou no canto ◢ para mudar o tamanho. Toque numa zona '
                      'para mudar o nome ou a remover.',
                    )
                  else if (zones.isEmpty)
                    _Hint(
                      _canEdit
                          ? 'A planta ainda está vazia: toque em ✎ para '
                                'desenhar os corredores e as zonas.'
                          : 'A planta ainda está vazia: um chefe desenha-a '
                                'em Editar planta.',
                    ),
                  Expanded(child: _map(zones)),
                  _Summary(zones: zones),
                ],
              ),
      ),
    );
  }

  Widget _map(List<MapaZona> zones) {
    return LayoutBuilder(
      builder: (context, box) {
        if (!_fitted && box.maxWidth > 0) {
          _fitted = true;
          final s = (box.maxWidth / _canvas.width).clamp(0.2, 1.0);
          _view.value = Matrix4.diagonal3Values(s, s, 1);
        }
        return ClipRect(
          child: InteractiveViewer(
            transformationController: _view,
            constrained: false,
            minScale: 0.2,
            maxScale: 3,
            boundaryMargin: const EdgeInsets.all(200),
            child: GestureDetector(
              key: const Key('mapaCanvas'),
              onTapUp: _onTap,
              onLongPressStart: _editing ? _onLongPressStart : null,
              onLongPressMoveUpdate: _editing ? _onLongPressMove : null,
              onLongPressEnd: _editing ? _onLongPressEnd : null,
              child: SizedBox.fromSize(
                size: _canvas,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _GridPainter(
                          line: context.hairline,
                          background: context.colors.surface,
                        ),
                      ),
                    ),
                    for (final z in zones)
                      if (!identical(z, _dragZone))
                        _ZoneBox(zona: z, rect: z.rect, editing: _editing),
                    if (_preview case final r?)
                      _dragZone == null
                          ? Positioned(
                              left: r.x * _cell,
                              top: r.y * _cell,
                              width: r.w * _cell,
                              height: r.h * _cell,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: context.colors.primary.withValues(
                                    alpha: 0.2,
                                  ),
                                  border: Border.all(
                                    color: context.colors.primary,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            )
                          : _ZoneBox(
                              zona: _dragZone!,
                              rect: r,
                              editing: true,
                              lifted: true,
                            ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: context.tint(Colors.blue),
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
    child: Text(text, style: const TextStyle(fontSize: 13)),
  );
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.line, required this.background});
  final Color line;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    final paint = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (var c = 0; c <= mapaCols; c++) {
      canvas.drawLine(
        Offset(c * _cell, 0),
        Offset(c * _cell, size.height),
        paint,
      );
    }
    for (var r = 0; r <= mapaRows; r++) {
      canvas.drawLine(
        Offset(0, r * _cell),
        Offset(size.width, r * _cell),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.line != line || old.background != background;
}

class _ZoneBox extends StatelessWidget {
  const _ZoneBox({
    required this.zona,
    required this.rect,
    required this.editing,
    this.lifted = false,
  });

  final MapaZona zona;
  final CellRect rect;
  final bool editing;

  /// Being moved or resized.
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    final (bg, edge) = zonaColors(context, zonaState(zona));
    final porFazer = zona.planogramasPorFazer;
    return Positioned(
      left: rect.x * _cell + 1,
      top: rect.y * _cell + 1,
      width: rect.w * _cell - 2,
      height: rect.h * _cell - 2,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: edge, width: lifted ? 3 : 1.5),
          borderRadius: BorderRadius.circular(4),
          boxShadow: lifted
              ? const [BoxShadow(blurRadius: 8, color: Colors.black26)]
              : null,
        ),
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Text(
                  porFazer > 0
                      ? '${zona.name}\n$porFazer por fazer'
                      : zona.name,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.fade,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: context.colors.onSurface,
                  ),
                ),
              ),
            ),
            if (editing)
              Positioned(
                right: 0,
                bottom: 0,
                child: Icon(Icons.south_east, size: 14, color: edge),
              ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.zones});
  final List<MapaZona> zones;

  @override
  Widget build(BuildContext context) {
    final s = mapaSummary(zones);
    Widget item(String text, {bool warn = false}) => Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: warn ? FontWeight.w600 : null,
        color: warn ? context.warningText : context.muted,
      ),
    );
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          item(
            '${s.porFazer} planograma${s.porFazer == 1 ? '' : 's'} por fazer',
            warn: s.porFazer > 0,
          ),
          item('${s.feitos} feito${s.feitos == 1 ? '' : 's'}'),
          item('${s.expositores} expositor${s.expositores == 1 ? '' : 'es'}'),
          item('${s.paletes} palete${s.paletes == 1 ? '' : 's'}'),
          item(
            '${s.meiasPaletes} meia${s.meiasPaletes == 1 ? '' : 's'} '
            'palete${s.meiasPaletes == 1 ? '' : 's'}',
          ),
        ],
      ),
    );
  }
}

/// The zones as a list, easier to read on a small phone.
class _ZoneList extends StatelessWidget {
  const _ZoneList({required this.zones, required this.onOpen});
  final List<MapaZona> zones;
  final ValueChanged<MapaZona> onOpen;

  @override
  Widget build(BuildContext context) {
    if (zones.isEmpty) {
      return Center(
        child: Text(
          'Ainda não há zonas.',
          style: TextStyle(color: context.muted),
        ),
      );
    }
    return ReadableWidth(
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final z in zones)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: zonaColors(context, zonaState(z)).$1,
                  child: Icon(switch (zonaState(z)) {
                    ZonaState.empty => Icons.crop_square,
                    ZonaState.porFazer => Icons.pending_outlined,
                    ZonaState.feito => Icons.check,
                  }, color: zonaColors(context, zonaState(z)).$2),
                ),
                title: Text(
                  z.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(zonaLine(z)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onOpen(z),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Corredor · 2 planogramas por fazer · 3 paletes".
String zonaLine(MapaZona z) => [
  z.kind.label,
  if (z.planogramas.isNotEmpty)
    z.planogramasPorFazer > 0
        ? '${z.planogramasPorFazer} por fazer'
        : 'planogramas feitos',
  if (z.expositores.isNotEmpty)
    '${z.expositores.length} expositor${z.expositores.length == 1 ? '' : 'es'}',
  if (z.paletes > 0) '${z.paletes} palete${z.paletes == 1 ? '' : 's'}',
  if (z.meiasPaletes > 0)
    '${z.meiasPaletes} meia${z.meiasPaletes == 1 ? '' : 's'} '
        'palete${z.meiasPaletes == 1 ? '' : 's'}',
].join(' · ');

/// The name and kind for a new zone, or a change to [zona] (or its removal).
Future<({String name, ZonaKind kind, bool delete})?> showZonaDialog(
  BuildContext context, {
  MapaZona? zona,
}) => showDialog(
  context: context,
  builder: (_) => _ZonaDialog(zona: zona),
);

class _ZonaDialog extends StatefulWidget {
  const _ZonaDialog({this.zona});
  final MapaZona? zona;

  @override
  State<_ZonaDialog> createState() => _ZonaDialogState();
}

class _ZonaDialogState extends State<_ZonaDialog> {
  late final _name = TextEditingController(text: widget.zona?.name ?? '');
  late var _kind = widget.zona?.kind ?? ZonaKind.corredor;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, (name: name, kind: _kind, delete: false));
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.zona != null;
    return AlertDialog(
      title: Text(editing ? 'Zona' : 'Nova zona'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: !editing,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Nome',
              hintText: 'Ex.: Corredor 5 · Bebidas',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final k in ZonaKind.values)
                ChoiceChip(
                  label: Text(k.label),
                  selected: k == _kind,
                  onSelected: (_) => setState(() => _kind = k),
                ),
            ],
          ),
        ],
      ),
      actions: [
        if (editing)
          TextButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text('Remover ${widget.zona!.name}?'),
                  content: const Text(
                    'A zona sai do mapa, com os planogramas, expositores e '
                    'paletes registados nela.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancelar'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text(
                        'Remover',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
              if (ok == true && context.mounted) {
                Navigator.pop(context, (
                  name: widget.zona!.name,
                  kind: _kind,
                  delete: true,
                ));
              }
            },
            child: const Text('Remover', style: TextStyle(color: Colors.red)),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _name.text.trim().isEmpty ? null : _save,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
