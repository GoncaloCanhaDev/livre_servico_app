import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/dia_loja.dart';
import '../services/account_service.dart';
import '../services/dia_loja_service.dart';
import '../services/person_service.dart';
import '../services/photo_store.dart';
import '../theme.dart';
import 'widgets/photo_viewer.dart';
import 'widgets/wide_layout.dart';

/// "Hoje", "Ontem" or the date, for a report's [day].
String diaLojaTitle(DateTime day, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime(day.year, day.month, day.day);
  if (d == today) return 'Hoje';
  if (d == DateTime(today.year, today.month, today.day - 1)) return 'Ontem';
  final s = DateFormat(
    d.year == today.year ? "EEEE, d 'de' MMMM" : "EEEE, d 'de' MMMM y",
    'pt_PT',
  ).format(d);
  return s[0].toUpperCase() + s.substring(1);
}

/// Dia da loja: the store's daily report images, newest first. Level 3+
/// adds them (`StoreAccess.canManageDiaLoja`); everyone reads them.
class DiaLojaScreen extends StatefulWidget {
  const DiaLojaScreen({super.key});

  @override
  State<DiaLojaScreen> createState() => _DiaLojaScreenState();
}

class _DiaLojaScreenState extends State<DiaLojaScreen> {
  late Future<List<DiaLoja>> _future = DiaLojaService.instance.all();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    DiaLojaService.instance.addListener(_reload);
  }

  @override
  void dispose() {
    DiaLojaService.instance.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = DiaLojaService.instance.all();
    });
  }

  bool get _canManage => AccountService.instance.access.canManageDiaLoja;

  Future<String?> _myName() async {
    final id = AccountService.instance.store?.personId;
    if (id == null) return null;
    return (await PersonService.instance.bySyncUuid(id))?.fullName;
  }

  Future<void> _add() async {
    final source = kIsWeb
        ? ImageSource.gallery
        : await showModalBottomSheet<ImageSource>(
            context: context,
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: const Text('Tirar foto'),
                    onTap: () => Navigator.pop(ctx, ImageSource.camera),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const Text('Escolher da galeria'),
                    onTap: () => Navigator.pop(ctx, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          );
    if (source == null) return;
    // Large enough for a dense table to stay readable when zoomed.
    final picker = ImagePicker();
    final picked = source == ImageSource.camera
        ? [
            ?await picker.pickImage(
              source: source,
              maxWidth: 2600,
              imageQuality: 90,
            ),
          ]
        : await picker.pickMultiImage(maxWidth: 2600, imageQuality: 90);
    if (picked.isEmpty || !mounted) return;
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      helpText: 'De que dia é o relatório?',
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (day == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await DiaLojaService.instance.add(
        day: day,
        photos: [for (final p in picked) await p.readAsBytes()],
        addedBy: await _myName(),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove(DiaLoja d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover relatório?'),
        content: Text(
          'O relatório de ${diaLojaTitle(d.day, DateTime.now()).toLowerCase()} '
          'deixa de aparecer para todos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remover', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) await DiaLojaService.instance.delete(d.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dia da loja')),
      floatingActionButton: _canManage
          ? FloatingActionButton.extended(
              onPressed: _saving ? null : _add,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Adicionar'),
            )
          : null,
      body: SafeArea(
        child: ReadableWidth(
          child: FutureBuilder<List<DiaLoja>>(
            future: _future,
            builder: (context, snap) {
              final items = snap.data;
              if (items == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (items.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _canManage
                          ? 'Ainda não há relatórios.\nToque em Adicionar '
                                'para juntar a imagem do dia.'
                          : 'Ainda não há relatórios.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.muted),
                    ),
                  ),
                );
              }
              final now = DateTime.now();
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                itemCount: items.length,
                itemBuilder: (_, i) => _ReportCard(
                  item: items[i],
                  title: diaLojaTitle(items[i].day, now),
                  onRemove: _canManage ? () => _remove(items[i]) : null,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.item, required this.title, this.onRemove});

  final DiaLoja item;
  final String title;
  final VoidCallback? onRemove;

  void _open(BuildContext context, int index) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) =>
          PhotoViewerScreen(paths: item.photoPaths, initialIndex: index),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final pages = item.photoPaths.length;
    final added = [
      'Adicionado ${DateFormat("d/M 'às' HH:mm").format(item.createdAt)}',
      if (item.addedBy case final by?) 'por $by',
    ].join(' ');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 4),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        added,
                        style: TextStyle(fontSize: 12, color: context.muted),
                      ),
                    ],
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Remover',
                    onPressed: onRemove,
                  ),
              ],
            ),
          ),
          if (pages > 0)
            InkWell(
              onTap: () => _open(context, 0),
              child: Stack(
                children: [
                  SizedBox(
                    height: 220,
                    child: Image(
                      image: ResizeImage(
                        PhotoImage(item.photoPaths.first),
                        width: 1200,
                        policy: ResizeImagePolicy.fit,
                      ),
                      fit: BoxFit.cover,
                      alignment: Alignment.topLeft,
                      errorBuilder: (_, _, _) => Container(
                        color: context.hairline,
                        alignment: Alignment.center,
                        child: Text(
                          'Imagem ainda não disponível',
                          style: TextStyle(color: context.muted),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.zoom_in,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            pages == 1 ? 'Abrir' : 'Abrir · $pages imagens',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
