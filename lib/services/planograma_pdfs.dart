import 'package:flutter/foundation.dart';
import 'package:pdfrx/pdfrx.dart';

import '../models/mapa_planograma.dart';
import 'mapa_planograma_service.dart';

/// The planogramas' PDFs, kept open: the last few files read and the
/// documents pdfrx opened from them, so a gôndola's pages and then the
/// whole PDF (or the next gôndola) open at once instead of reading and
/// parsing the file every time. [warm] starts on one before it is asked
/// for (the gôndola's sheet does, as it opens).
class PlanogramaPdfs {
  PlanogramaPdfs._();
  static final PlanogramaPdfs instance = PlanogramaPdfs._();

  /// Off in tests: pdfrx doesn't run there.
  @visibleForTesting
  static bool enabled = true;

  /// How many PDFs stay in memory.
  static const _keep = 3;

  // Both maps keep their keys (the PDF's `photo:` reference) oldest first.
  final _bytes = <String, Future<Uint8List?>>{};
  final _docs = <String, Future<PdfDocument>>{};

  /// Screens showing each document: it is never closed under them.
  final _users = <String, int>{};

  /// The PDF's bytes; null when this device doesn't have it and can't
  /// download it now (not kept, so the next call tries again).
  Future<Uint8List?> bytes(MapaPlanograma p) {
    final ref = p.pdfRef;
    final f = _bytes.remove(ref) ?? MapaPlanogramaService.instance.pdfBytes(p);
    _bytes[ref] = f;
    f.then((b) {
      if (b == null) _forget(_bytes, ref, f);
    }, onError: (Object _) => _forget(_bytes, ref, f));
    while (_bytes.length > _keep) {
      _bytes.remove(_bytes.keys.first);
    }
    return f;
  }

  /// The document opened from [bytes] of the PDF [ref], shared by every
  /// screen that shows it.
  Future<PdfDocument> document(String ref, Uint8List bytes) {
    final f =
        _docs.remove(ref) ??
        () async {
          // pdfrx sets up its engine only here (its viewers do it
          // themselves).
          await pdfrxFlutterInitialize();
          // Named, so pdfrx doesn't hash the whole file to name it.
          return PdfDocument.openData(bytes, sourceName: ref);
        }();
    _docs[ref] = f;
    f.then((_) {}, onError: (Object _) => _forget(_docs, ref, f));
    _trimDocs();
    return f;
  }

  /// A screen starts showing [ref]: call before [document].
  void hold(String ref) => _users[ref] = (_users[ref] ?? 0) + 1;

  /// The screen showing [ref] closed.
  void release(String ref) {
    final n = (_users[ref] ?? 1) - 1;
    if (n > 0) {
      _users[ref] = n;
    } else {
      _users.remove(ref);
    }
    _trimDocs();
  }

  /// Reads and opens [p]'s PDF in the background, so it is ready when
  /// asked for. Failures wait for that moment to be shown.
  Future<void> warm(MapaPlanograma p) async {
    if (!enabled) return;
    try {
      final b = await bytes(p);
      if (b != null) await document(p.pdfRef, b);
    } catch (_) {}
  }

  void _forget<T>(Map<String, Future<T>> map, String ref, Future<T> f) {
    if (identical(map[ref], f)) map.remove(ref);
  }

  /// Closes the oldest documents beyond [_keep] no screen is showing.
  void _trimDocs() {
    while (_docs.length > _keep) {
      final ref = _docs.keys.firstWhere(
        (r) => !_users.containsKey(r),
        orElse: () => '',
      );
      if (ref.isEmpty) return;
      _docs.remove(ref)!.then((d) => d.dispose(), onError: (Object _) {});
    }
  }
}
