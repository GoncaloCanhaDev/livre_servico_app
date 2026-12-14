import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/etiqueta.dart';
import '../services/account_service.dart';
import '../services/browser_stub.dart'
    if (dart.library.js_interop) '../services/browser_web.dart';
import '../services/etiqueta_service.dart';
import '../theme.dart';
import 'claim_person_screen.dart' show myPerson;
import 'widgets/wide_layout.dart';

/// The labels to make: "Por fazer" (added by scanning or typing an artigo's
/// code, with how many normal and promoção labels it needs) and "Feitas"
/// (the last 30 days).
class EtiquetasScreen extends StatefulWidget {
  const EtiquetasScreen({super.key});

  @override
  State<EtiquetasScreen> createState() => _EtiquetasScreenState();
}

class _EtiquetasScreenState extends State<EtiquetasScreen> {
  final _service = EtiquetaService.instance;
  late Future<List<Etiqueta>> _toDo;
  late Future<List<Etiqueta>> _done;

  @override
  void initState() {
    super.initState();
    _load();
    _service.addListener(_reload);
  }

  @override
  void dispose() {
    _service.removeListener(_reload);
    super.dispose();
  }

  void _load() {
    _toDo = _service.toDo();
    _done = _service.done();
  }

  void _reload() => setState(_load);

  /// Adding starts with the camera where there is one (closing it goes on
  /// to the form, to type the code), then the counts.
  Future<void> _add() async {
    String? code;
    if (canScanBarcodes) {
      code = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const BarcodeScanScreen()),
      );
      if (!mounted) return;
    }
    final result = await showEtiquetaForm(
      context,
      code: code == null ? null : normalizeEtiquetaCode(code),
    );
    if (result == null || !mounted) return;
    final merged = await _service.add(
      code: result.code,
      normalCount: result.normal,
      promoCount: result.promo,
      note: result.note,
      by: await _myName(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          merged
              ? '${result.code} já estava na lista: somadas.'
              : '${result.code}: por fazer.',
        ),
      ),
    );
  }

  Future<void> _edit(Etiqueta e) async {
    final result = await showEtiquetaForm(context, editing: e);
    if (result == null || !mounted) return;
    if (result.delete) {
      await _service.delete(e);
      return;
    }
    e
      ..code = result.code
      ..normalCount = result.normal
      ..promoCount = result.promo
      ..note = result.note;
    await _service.save(e);
  }

  Future<void> _markDone(List<Etiqueta> etiquetas) async =>
      _service.markDone(etiquetas, by: await _myName());

  Future<void> _markAllDone(List<Etiqueta> etiquetas) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Marcar todas como feitas?'),
        content: Text(
          etiquetas.length == 1
              ? 'A etiqueta por fazer passa para Feitas.'
              : 'As ${etiquetas.length} etiquetas por fazer passam para Feitas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Marcar feitas'),
          ),
        ],
      ),
    );
    if (ok == true) await _markDone(etiquetas);
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveTabs(
      title: const Text('Etiquetas'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: context.colors.primary,
        foregroundColor: Colors.white,
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Adicionar'),
      ),
      tabs: [('Por fazer', _toDoBody()), ('Feitas', _doneBody())],
    );
  }

  Widget _toDoBody() => FutureBuilder<List<Etiqueta>>(
    future: _toDo,
    builder: (context, snap) {
      final items = snap.data;
      if (items == null) {
        return const Center(child: CircularProgressIndicator());
      }
      if (items.isEmpty) {
        return const _Empty(
          'Nenhuma etiqueta por fazer.\n'
          'Toque em Adicionar e leia o código de barras do artigo.',
        );
      }
      final normal = items.fold(0, (s, e) => s + e.normalCount);
      final promo = items.fold(0, (s, e) => s + e.promoCount);
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${items.length} '
                  '${items.length == 1 ? 'artigo' : 'artigos'} · '
                  '${etiquetaCounts(normal, promo)}',
                  style: TextStyle(color: context.muted),
                ),
              ),
              TextButton.icon(
                onPressed: () => _markAllDone(items),
                icon: const Icon(Icons.done_all),
                label: const Text('Todas feitas'),
              ),
            ],
          ),
          for (final e in items)
            _EtiquetaTile(
              etiqueta: e,
              onTap: () => _edit(e),
              trailing: IconButton(
                tooltip: 'Feita',
                icon: Icon(Icons.check_circle_outline, color: context.muted),
                onPressed: () => _markDone([e]),
              ),
            ),
        ],
      );
    },
  );

  Widget _doneBody() => FutureBuilder<List<Etiqueta>>(
    future: _done,
    builder: (context, snap) {
      final items = snap.data;
      if (items == null) {
        return const Center(child: CircularProgressIndicator());
      }
      if (items.isEmpty) {
        return const _Empty('Nenhuma etiqueta feita nos últimos 30 dias.');
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          for (final e in items)
            _EtiquetaTile(
              etiqueta: e,
              trailing: IconButton(
                tooltip: 'Voltar a por fazer',
                icon: const Icon(Icons.undo),
                onPressed: () => _service.undo(e),
              ),
            ),
        ],
      );
    },
  );
}

/// This account's person's name, to say who added or made them.
Future<String?> _myName() async {
  final me = AccountService.instance.store?.personId;
  return me == null ? null : (await myPerson(me))?.fullName;
}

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

class _EtiquetaTile extends StatelessWidget {
  const _EtiquetaTile({required this.etiqueta, this.onTap, this.trailing});

  final Etiqueta etiqueta;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final e = etiqueta;
    final fmt = DateFormat('d/M HH:mm');
    final who = e.isDone
        ? 'Feita ${fmt.format(e.doneAt!)}'
              '${e.doneBy == null ? '' : ' por ${e.doneBy}'}'
        : 'Adicionada ${fmt.format(e.createdAt)}'
              '${e.createdBy == null ? '' : ' por ${e.createdBy}'}';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        title: Text(
          e.code,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (e.normalCount > 0)
                  _CountChip('${e.normalCount} normal', Colors.blueGrey),
                if (e.promoCount > 0)
                  _CountChip('${e.promoCount} promoção', Colors.deepOrange),
              ],
            ),
            if (e.note case final note? when note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(note),
              ),
            Text(who, style: TextStyle(fontSize: 12, color: context.faint)),
          ],
        ),
        trailing: trailing,
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip(this.text, this.color);
  final String text;
  final MaterialColor color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 4),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: context.tint(color),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: context.colors.onSurface,
      ),
    ),
  );
}

// ============================================================================
// The form (add or change one)
// ============================================================================

/// What [showEtiquetaForm] returns: the fields, or [delete] to remove the
/// one edited.
class EtiquetaFormResult {
  const EtiquetaFormResult({
    required this.code,
    required this.normal,
    required this.promo,
    this.note,
    this.delete = false,
  });

  final String code;
  final int normal;
  final int promo;
  final String? note;
  final bool delete;
}

/// Asks for an etiqueta's code, counts and note; with [editing], changes
/// that one (and offers to remove it). Null when cancelled.
Future<EtiquetaFormResult?> showEtiquetaForm(
  BuildContext context, {
  Etiqueta? editing,
  String? code,
}) => showDialog<EtiquetaFormResult>(
  context: context,
  builder: (_) => _EtiquetaForm(editing: editing, code: code),
);

/// Whether this device can read barcodes with its camera: the phone app,
/// or a browser that reads them itself.
bool get canScanBarcodes => kIsWeb
    ? browserHasBarcodeDetector()
    : defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS;

class _EtiquetaForm extends StatefulWidget {
  const _EtiquetaForm({this.editing, this.code});
  final Etiqueta? editing;

  /// The code already read, for a new one.
  final String? code;

  @override
  State<_EtiquetaForm> createState() => _EtiquetaFormState();
}

class _EtiquetaFormState extends State<_EtiquetaForm> {
  final _code = TextEditingController();
  final _note = TextEditingController();
  int _normal = 1;
  int _promo = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.editing case final e?) {
      _code.text = e.code;
      _note.text = e.note ?? '';
      _normal = e.normalCount;
      _promo = e.promoCount;
    } else if (widget.code case final code?) {
      _code.text = code;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScanScreen()),
    );
    if (code != null && mounted) {
      setState(() {
        _code.text = normalizeEtiquetaCode(code);
        _error = null;
      });
    }
  }

  void _save() {
    final code = normalizeEtiquetaCode(_code.text);
    final error = code.isEmpty
        ? 'Leia ou escreva o código.'
        : _normal + _promo == 0
        ? 'Indique quantas etiquetas são precisas.'
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final note = _note.text.trim();
    Navigator.pop(
      context,
      EtiquetaFormResult(
        code: code,
        normal: _normal,
        promo: _promo,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;
    return AlertDialog(
      title: Text(editing == null ? 'Adicionar etiquetas' : 'Etiquetas'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Za-z ]')),
              ],
              decoration: InputDecoration(
                labelText: 'Código do artigo',
                border: const OutlineInputBorder(),
                suffixIcon: canScanBarcodes
                    ? IconButton(
                        tooltip: 'Ler código de barras',
                        icon: const Icon(Icons.qr_code_scanner),
                        onPressed: _scan,
                      )
                    : null,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 12),
            _Counter(
              label: 'Normais',
              value: _normal,
              onChanged: (v) => setState(() {
                _normal = v;
                _error = null;
              }),
            ),
            _Counter(
              label: 'Promoção',
              value: _promo,
              onChanged: (v) => setState(() {
                _promo = v;
                _error = null;
              }),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nota (opcional)',
                hintText: 'Nome do artigo, onde está...',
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
              EtiquetaFormResult(
                code: editing.code,
                normal: 0,
                promo: 0,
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
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}

/// A count with − and + buttons.
class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: 'Menos $label',
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        IconButton(
          tooltip: 'Mais $label',
          onPressed: value < 999 ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

// ============================================================================
// The camera
// ============================================================================

/// The camera, full screen, until it reads a barcode: returns its value
/// (null when closed). In a browser it uses only the browser's own reader
/// (see `browserHasBarcodeDetector`).
class BarcodeScanScreen extends StatefulWidget {
  const BarcodeScanScreen({super.key});

  @override
  State<BarcodeScanScreen> createState() => _BarcodeScanScreenState();
}

class _BarcodeScanScreenState extends State<BarcodeScanScreen> {
  late final MobileScannerController _controller;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      MobileScannerPlatform.instance.setWebBarcodeReader(
        WebBarcodeReader.barcodeDetector,
      );
    }
    _controller = MobileScannerController(
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upcA,
        BarcodeFormat.upcE,
        BarcodeFormat.code128,
        BarcodeFormat.itf14,
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final value = b.rawValue;
      if (value != null && value.trim().isNotEmpty) {
        _done = true;
        HapticFeedback.mediumImpact();
        Navigator.pop(context, value.trim());
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('Ler código de barras')),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                      ? 'Sem acesso à câmara. Permita-o nas definições '
                            'e tente de novo, ou escreva o código.'
                      : 'Não foi possível abrir a câmara. '
                            'Escreva o código.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 280,
                height: 150,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Text(
              'Aponte para o código de barras do artigo.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}
