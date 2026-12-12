import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/mapa_planograma.dart';
import 'package:livre_servico_app/services/local_db.dart';
import 'package:livre_servico_app/services/mapa_planograma_service.dart';
import 'package:livre_servico_app/services/photo_store.dart';
import 'package:livre_servico_app/services/supabase_sync_remote.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _pdf = Uint8List.fromList('%PDF-1.4 one'.codeUnits);
final _pdf2 = Uint8List.fromList('%PDF-1.4 two'.codeUnits);

void main() {
  final service = MapaPlanogramaService.instance;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalDb.init(executor: NativeDatabase.memory());
    PhotoStore.instance.remote = null;
  });
  tearDown(() => LocalDb.instance.close());

  Future<MapaPlanograma> make(String name, List<String> gondolas) async {
    final p = await service.create(
      name: name,
      pdf: _pdf,
      pageCount: 2 + gondolas.length,
      startPage: 3,
      by: 'Ana',
    );
    for (final g in gondolas) {
      toggleGondola(p, g);
    }
    await service.save(p);
    return p;
  }

  test('a new planograma keeps its PDF with the photos', () async {
    final p = await make('Bolachas', const []);
    expect(p.pdfRef, endsWith('.pdf'));
    expect(PhotoStore.isRef(p.pdfRef), isTrue);
    expect(await service.pdfBytes(p), _pdf);
    final saved = (await service.all()).single;
    expect(saved.name, 'Bolachas');
    expect(saved.startPage, 3);
    expect(saved.pageCount, 2);
    expect(saved.createdBy, 'Ana');
  });

  test('taking a gôndola from another planograma saves both', () async {
    final a = await make('A', const ['x', 'z']);
    final b = await make('B', const ['y', 'z']);
    toggleGondola(a, 'y');
    // y passes to A; z, in both, stays in both.
    await service.saveAssignment(
      a,
      takeFrom: {
        b.syncUuid: {'y'},
      },
    );
    final all = {for (final p in await service.all()) p.name: p};
    expect(all['A']!.gondolas.map((g) => g.item), ['x', 'z', 'y']);
    expect(all['B']!.gondolas.map((g) => g.item), ['z']);
  });

  test('a new PDF keeps the gôndolas and the old version', () async {
    final p = await make('A', const ['x', 'y']);
    final oldRef = p.pdfRef;
    await service.replace(p, pdf: _pdf2, pageCount: 5, startPage: 2, by: 'Rui');
    final saved = (await service.all()).single;
    expect(saved.pdfRef, isNot(oldRef));
    expect(await service.pdfBytes(saved), _pdf2);
    expect(saved.gondolas.map((g) => g.item), ['x', 'y']);
    expect(saved.history.single.pdfRef, oldRef);
    expect(saved.startPage, 2);
  });

  test('deleted planogramas are no longer listed', () async {
    final p = await make('A', const ['x']);
    await make('B', const ['y']);
    await service.delete(p);
    expect((await service.all()).map((p) => p.name), ['B']);
  });

  test('PDFs are uploaded as PDFs, photos as images', () {
    expect(storageContentType('a.pdf'), 'application/pdf');
    expect(storageContentType('a.png'), 'image/png');
    expect(storageContentType('a.jpg'), 'image/jpeg');
  });
}
