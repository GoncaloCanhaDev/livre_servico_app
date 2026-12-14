import 'dart:async';
import 'dart:convert';
import 'dart:math' show min;

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dia_loja.dart';
import '../models/mapa.dart';
import '../models/mapa_planograma.dart';
import '../models/auto2_entry.dart';
import '../models/auto_list.dart';
import '../models/aviso.dart';
import '../models/custom_task.dart';
import '../models/etiqueta.dart';
import '../models/daily_tasks.dart';
import '../models/horario.dart';
import '../models/info_entry.dart';
import '../models/inventory.dart';
import '../models/local_row.dart';
import '../models/opening_list.dart';
import '../models/pedido.dart';
import '../models/person.dart';
import '../models/report_list.dart';
import '../models/reposicao.dart';
import '../models/task_merge.dart';
import '../models/task_window.dart';
import '../models/truck_reception.dart';
import '../models/visivel2_entry.dart';
import '../models/visual_list.dart';
import '../models/weekly_tasks.dart';
import 'server_clock.dart';
import 'sync_meta.dart';

/// The app's local database: SQLite through Drift, on the phone and (with
/// sqlite3.wasm and drift_worker.js in `web/`) in the browser.
///
/// Every row is one JSON document in a single table, `local_rows`, keyed by
/// (collection, id), the way the online database keeps them (`records`).
/// Every row is read into memory when the app starts, as text, and each
/// collection is decoded the first time it is read (the rest in the
/// background after the first frame, [preload]), so a long history doesn't
/// hold up the start. Collections are queried in Dart; writes go to SQLite
/// first, then to memory.
///
/// For sync (see `SyncEngine`), a row saved by the app is pending until
/// pushed ([SyncedRow.synced] false); rows from the server are written with
/// [LocalCollection.applyRemote], which tells listeners of [remoteChanges].
class LocalDb {
  LocalDb._(this._db);

  static late LocalDb instance;

  final _Database _db;

  final truckReceptions = LocalCollection<TruckReception>._(
    'TruckReception',
    TruckReception.fromJson,
  );
  final openingLists = LocalCollection<OpeningList>._(
    'OpeningList',
    OpeningList.fromJson,
    syncKey: (l) => dayKey(l.serviceDay),
  );
  final autoLists = LocalCollection<AutoList>._('AutoList', AutoList.fromJson);
  final auto2Entries = LocalCollection<Auto2Entry>._(
    'Auto2Entry',
    Auto2Entry.fromJson,
  );
  final reportLists = LocalCollection<ReportList>._(
    'ReportList',
    ReportList.fromJson,
    syncKey: (l) => dayKey(l.serviceDay),
  );
  final visualLists = LocalCollection<VisualList>._(
    'VisualList',
    VisualList.fromJson,
  );
  final diasLoja = LocalCollection<DiaLoja>._('DiaLoja', DiaLoja.fromJson);
  final mapaItems = LocalCollection<MapaItem>._('MapaItem', MapaItem.fromJson);
  final mapaParedes = LocalCollection<MapaParede>._(
    'MapaParede',
    MapaParede.fromJson,
  );
  final mapaPlanogramas = LocalCollection<MapaPlanograma>._(
    'MapaPlanograma',
    MapaPlanograma.fromJson,
  );

  /// The first map's zones, only to delete them (`MapaService`).
  final oldMapaZonas = LocalCollection<OldMapaZona>._(
    'MapaZona',
    OldMapaZona.fromJson,
  );
  final visivel2Entries = LocalCollection<Visivel2Entry>._(
    'Visivel2Entry',
    Visivel2Entry.fromJson,
  );
  final dailyTasks = LocalCollection<DailyTasks>._(
    'DailyTasks',
    DailyTasks.fromJson,
    syncKey: (t) => dayKey(t.serviceDay),
    merge: (a, b) => mergeTaskRows(a, b, dailyTaskFields),
  );
  final weeklyTasks = LocalCollection<WeeklyTasks>._(
    'WeeklyTasks',
    WeeklyTasks.fromJson,
    syncKey: (t) => dayKey(t.serviceWeek),
    merge: (a, b) => mergeTaskRows(a, b, weeklyTaskFields),
  );
  final inventories = LocalCollection<Inventory>._(
    'Inventory',
    Inventory.fromJson,
  );
  final etiquetas = LocalCollection<Etiqueta>._('Etiqueta', Etiqueta.fromJson);
  final reposicoes = LocalCollection<Reposicao>._(
    'Reposicao',
    Reposicao.fromJson,
  );
  final infoEntries = LocalCollection<InfoEntry>._(
    'InfoEntry',
    InfoEntry.fromJson,
  );
  final pedidos = LocalCollection<Pedido>._('Pedido', Pedido.fromJson);
  final persons = LocalCollection<Person>._('Person', Person.fromJson);
  final customTasks = LocalCollection<CustomTask>._(
    'CustomTask',
    CustomTask.fromJson,
  );
  final customTaskEntries = LocalCollection<CustomTaskEntry>._(
    'CustomTaskEntry',
    CustomTaskEntry.fromJson,
    syncKey: (e) => '${e.taskUuid}/${dayKey(e.periodKey)}',
    merge: mergeEntries,
  );

  final avisos = LocalCollection<Aviso>._('Aviso', Aviso.fromJson);
  final avisoVistos = LocalCollection<AvisoVisto>._(
    'AvisoVisto',
    AvisoVisto.fromJson,
    syncKey: (v) => '${v.avisoId}/${v.personId}',
  );

  final horarioMeses = LocalCollection<HorarioMes>._(
    'HorarioMes',
    HorarioMes.fromJson,
    syncKey: (m) => monthKey(m.month),
  );

  final horarioAlteracoes = LocalCollection<HorarioAlteracao>._(
    'HorarioAlteracao',
    HorarioAlteracao.fromJson,
    syncKey: (a) => alteracaoKey(a.personId, a.date),
  );

  final taskWindows = LocalCollection<TaskWindow>._(
    'TaskWindow',
    TaskWindow.fromJson,
    syncKey: (w) => w.taskKey,
  );

  late final List<LocalCollection<SyncedRow>> collections = [
    truckReceptions,
    openingLists,
    autoLists,
    auto2Entries,
    reportLists,
    visualLists,
    visivel2Entries,
    dailyTasks,
    weeklyTasks,
    inventories,
    etiquetas,
    reposicoes,
    infoEntries,
    pedidos,
    persons,
    customTasks,
    customTaskEntries,
    avisos,
    avisoVistos,
    horarioMeses,
    horarioAlteracoes,
    taskWindows,
    diasLoja,
    mapaItems,
    mapaParedes,
    mapaPlanogramas,
    oldMapaZonas,
  ];

  /// How many rows, in every collection, wait to be pushed.
  int get pendingCount => collections.fold(0, (sum, c) => sum + c.pendingCount);

  /// Set once [backfillSync] has run at startup: rows saved since are
  /// stamped when written, so it isn't needed again.
  static const _backfilledKey = 'syncBackfilled';

  static final _localWrites = StreamController<String>.broadcast(sync: true);
  static final _remoteChanges = StreamController<Set<String>>.broadcast(
    sync: true,
  );

  /// The name of a collection each time the app saves rows in it that are
  /// then pending a push.
  static Stream<String> get localWrites => _localWrites.stream;

  /// The names of the collections that rows from the server changed, once
  /// per sync that changed any.
  static Stream<Set<String>> get remoteChanges => _remoteChanges.stream;

  /// Calls [onChange] whenever rows from the server change one of
  /// [collections]: services refresh their screens with it.
  static StreamSubscription<Set<String>> listenRemote(
    Set<String> collections,
    void Function() onChange,
  ) => remoteChanges.listen((changed) {
    if (changed.any(collections.contains)) onChange();
  });

  static void notifyRemoteChanges(Set<String> collections) {
    if (collections.isNotEmpty) _remoteChanges.add(collections);
  }

  /// Opens the database (on the device, or [executor] in tests, e.g.
  /// `NativeDatabase.memory()`) and reads every row into memory, as text
  /// until its collection is first read (see [preload]).
  static Future<void> init({QueryExecutor? executor}) async {
    final local = await open(executor: executor);
    instance = local;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_backfilledKey) != true) {
      await local.backfillSync();
      await prefs.setBool(_backfilledKey, true);
    }
  }

  /// Opens a database without making it [instance]: [init] for the app, or
  /// a second device in sync tests.
  static Future<LocalDb> open({QueryExecutor? executor}) async {
    final db = _Database(
      executor ??
          driftDatabase(
            name: 'livre_servico',
            web: DriftWebOptions(
              sqlite3Wasm: Uri.parse('sqlite3.wasm'),
              driftWorker: Uri.parse('drift_worker.js'),
            ),
          ),
    );
    final local = LocalDb._(db);
    for (final c in local.collections) {
      c._db = db;
    }
    await local._load();
    return local;
  }

  Future<void> close() => _db.close();

  /// Decodes every collection not read yet, one after another (a long one
  /// off the main thread): called after the app's first frame, so later
  /// screens find theirs ready. Errors stay for the read that needs it.
  Future<void> preload() async {
    for (final c in collections) {
      try {
        await c._ensure();
      } catch (_) {}
    }
  }

  /// Runs [action] in one SQLite transaction: either every write in it is
  /// saved or none is.
  Future<T> transaction<T>(Future<T> Function() action) async {
    try {
      return await _db.transaction(action);
    } catch (_) {
      // Memory may hold writes SQLite rolled back: read it all again.
      await _load();
      rethrow;
    }
  }

  /// Forgets what memory holds and asks SQLite only how many rows each
  /// collection has (for [LocalCollection.count] and
  /// [LocalCollection.pendingCount]); each collection reads its rows when
  /// first used ([LocalCollection._ensure]), and [preload] the rest after
  /// the first frame. Most rows are history nothing reads at once, and the
  /// app shows nothing until this ends.
  Future<void> _load() async {
    final rows = await _db
        .customSelect(
          'SELECT collection, COUNT(*) AS total, '
          // As [LocalCollection.count] reads the text: not tombstoned.
          'SUM(CASE WHEN instr(data, \'"syncDeletedAt":\') = 0 '
          'OR instr(data, \'"syncDeletedAt":null\') > 0 '
          'THEN 1 ELSE 0 END) AS visible, '
          'SUM(CASE WHEN instr(data, \'"synced":false\') > 0 '
          'THEN 1 ELSE 0 END) AS pending, '
          'MAX(id) AS last_id '
          'FROM local_rows GROUP BY collection',
        )
        .get();
    final stats = {
      for (final r in rows)
        r.read<String>('collection'): (
          visible: r.read<int>('visible'),
          pending: r.read<int>('pending'),
          lastId: r.read<int>('last_id'),
        ),
    };
    for (final c in collections) {
      c._setUnread(stats[c.name] ?? (visible: 0, pending: 0, lastId: 0));
    }
  }

  // ---- Photos (see PhotoStore) ----
  // Kept in their own table, read one at a time, never all at startup.

  Future<Uint8List?> photo(String name) async {
    final row = await _db
        .customSelect(
          'SELECT bytes FROM local_photos WHERE name = ?',
          variables: [Variable.withString(name)],
        )
        .getSingleOrNull();
    return row?.read<Uint8List>('bytes');
  }

  Future<void> putPhoto(
    String name,
    Uint8List bytes, {
    required bool uploaded,
  }) => _db.customStatement(
    'INSERT OR REPLACE INTO local_photos (name, bytes, uploaded) '
    'VALUES (?, ?, ?)',
    [name, bytes, uploaded ? 1 : 0],
  );

  /// The photos saved here that aren't online yet.
  Future<List<String>> photosToUpload() async => [
    for (final r
        in await _db
            .customSelect('SELECT name FROM local_photos WHERE uploaded = 0')
            .get())
      r.read<String>('name'),
  ];

  Future<void> markPhotoUploaded(String name) => _db.customStatement(
    'UPDATE local_photos SET uploaded = 1 WHERE name = ?',
    [name],
  );

  Future<void> deletePhoto(String name) =>
      _db.customStatement('DELETE FROM local_photos WHERE name = ?', [name]);

  // ---- Files (see DocumentService) ----
  // Downloaded PDFs of the Documentos, by name; never synced.

  Future<Uint8List?> file(String name) async {
    final row = await _db
        .customSelect(
          'SELECT bytes FROM local_files WHERE name = ?',
          variables: [Variable.withString(name)],
        )
        .getSingleOrNull();
    return row?.read<Uint8List>('bytes');
  }

  Future<void> putFile(String name, Uint8List bytes) => _db.customStatement(
    'INSERT OR REPLACE INTO local_files (name, bytes) VALUES (?, ?)',
    [name, bytes],
  );

  /// Removes the files whose names aren't in [keep].
  Future<void> keepOnlyFiles(Set<String> keep) async {
    final rows = await _db.customSelect('SELECT name FROM local_files').get();
    for (final r in rows) {
      final name = r.read<String>('name');
      if (!keep.contains(name)) {
        await _db.customStatement('DELETE FROM local_files WHERE name = ?', [
          name,
        ]);
      }
    }
  }

  /// Fills in missing sync fields (UUIDs) on rows from before they existed:
  /// once at the first startup, and after importing a backup, which may be
  /// that old.
  Future<void> backfillSync() async {
    for (final c in collections) {
      final rows = await c.all(includeDeleted: true);
      final needsFix = rows.where(SyncMeta.backfillIfNeeded).toList();
      if (needsFix.isNotEmpty) await c.putAll(needsFix);
    }
  }
}

/// One collection of [LocalDb]: the rows of one model, kept in memory as
/// decoded JSON. Every read builds new objects from it, so changing a row
/// changes nothing until it is [put].
class LocalCollection<T extends SyncedRow> {
  LocalCollection._(
    this.name,
    this._fromJson, {
    String Function(T row)? syncKey,
    Map<String, dynamic> Function(
      Map<String, dynamic> a,
      Map<String, dynamic> b,
    )?
    merge,
  }) : _syncKey = syncKey,
       _merge = merge;

  /// The model's name, as stored in `local_rows` and in backups ("Person").
  final String name;
  final T Function(Map<String, dynamic>) _fromJson;

  /// The row's id online: its syncUuid, or for a row there is one of per
  /// day, week or month, that period, so two devices that each made one
  /// share it instead of having two.
  final String Function(T row)? _syncKey;

  /// For rows two phones may change at once (a day's tasks): combines a
  /// local and a remote copy (`syncData` JSON, `syncUpdatedAt` set) into
  /// one, the same whichever is which (see `mergeTaskRows`). Without it,
  /// the copy saved last wins whole.
  final Map<String, dynamic> Function(
    Map<String, dynamic> a,
    Map<String, dynamic> b,
  )?
  _merge;
  late _Database _db;

  bool _mergedPending = false;

  /// Whether a merge since the last call left a row to send back (see
  /// [_mergeInto]); `SyncEngine` then pushes it in the same sync.
  bool takeMergedPending() {
    final was = _mergedPending;
    _mergedPending = false;
    return was;
  }

  final _rows = <int, Map<String, dynamic>>{};

  /// The rows as read from SQLite, not decoded yet (see [_ensure]); null
  /// once they are in [_rows].
  Map<int, String>? _raw;
  Future<void>? _decoding;

  /// Not read from SQLite yet ([LocalDb._load]): [_ensure] reads it, and
  /// until then [count] and [pendingCount] are SQLite's ([_unreadStats]).
  bool _unread = false;
  ({int visible, int pending, int lastId}) _unreadStats = (
    visible: 0,
    pending: 0,
    lastId: 0,
  );
  Future<void>? _reading;

  void _setUnread(({int visible, int pending, int lastId}) stats) {
    _setRaw(const {});
    _unread = true;
    _unreadStats = stats;
    _lastId = stats.lastId;
  }

  /// Reads this collection's rows from SQLite as text, into [_raw].
  Future<void> _readRaw(int generation) async {
    try {
      final rows = await _db
          .customSelect(
            'SELECT id, data FROM local_rows WHERE collection = ?',
            variables: [Variable.withString(name)],
          )
          .get();
      // Read anew meanwhile ([LocalDb._load]): that read counts.
      if (generation != _generation) return;
      _setRaw({
        for (final r in rows) r.read<int>('id'): r.read<String>('data'),
      });
    } finally {
      if (generation == _generation) _reading = null;
    }
  }

  /// Bumped each time [_raw] is replaced or dropped, so a decode of an
  /// older copy (the database read again) leaves memory alone.
  int _generation = 0;

  /// From this much text (about 1 MB), [_ensure] decodes it in a background
  /// isolate; below, starting one takes longer than decoding in place.
  static const _decodeAwayFrom = 1 << 20;

  /// Rows read from SQLite for this collection, decoded by [_ensure].
  void _setRaw(Map<int, String> raw) {
    _clearMemory();
    _generation++;
    _decoding = null;
    _reading = null;
    _unread = false;
    _raw = raw.isEmpty ? null : raw;
    for (final id in raw.keys) {
      if (id > _lastId) _lastId = id;
    }
  }

  /// Decodes [_raw] into [_rows] if it hasn't been yet: every read and
  /// write awaits it first.
  Future<void> _ensure() async {
    // Again if the database was read anew meanwhile (a new [_raw]).
    while (true) {
      if (_raw case final raw?) {
        await (_decoding ??= _decodeRaw(raw, _generation));
      } else if (_unread) {
        await (_reading ??= _readRaw(_generation));
      } else {
        return;
      }
    }
  }

  Future<void> _decodeRaw(Map<int, String> raw, int generation) async {
    final texts = raw.values.toList();
    final size = texts.fold(0, (sum, t) => sum + t.length);
    final List<Object?> decoded;
    if (size < _decodeAwayFrom) {
      decoded = _decodeAll(texts);
    } else if (kIsWeb) {
      // compute runs in place on the web: in pieces, so the page still
      // draws meanwhile.
      decoded = [];
      for (var i = 0; i < texts.length; i += 500) {
        decoded.addAll(
          _decodeAll(texts.sublist(i, min(i + 500, texts.length))),
        );
        await Future<void>.delayed(Duration.zero);
      }
    } else {
      // A long history takes a while: off the main thread.
      decoded = await compute(_decodeAll, texts);
    }
    if (generation != _generation) return;
    final lastId = _lastId;
    _clearMemory();
    _lastId = lastId;
    for (final (i, id) in raw.keys.indexed) {
      if (decoded[i] case final Map<String, dynamic> data) _remember(id, data);
    }
    _raw = null;
    _decoding = null;
  }

  /// Each row of [_rows] decoded once, the first time a test or a sync key
  /// needs it, and dropped when the row is written. Only handed out by
  /// [allReadOnly] (other reads build new objects), so nothing changes it.
  final _decoded = <int, T>{};
  int _lastId = 0;

  void _clearMemory() {
    _rows.clear();
    _decoded.clear();
    _dropKeyIndex();
    _lastId = 0;
  }

  void _remember(int id, Map<String, dynamic> data) {
    _rows[id] = data;
    _decoded.remove(id);
    _dropKeyIndex();
    if (id > _lastId) _lastId = id;
  }

  T _read(int id, Map<String, dynamic> data) => _fromJson(data)..id = id;

  /// The row with [id] (in [_rows]) from [_decoded], for reading only.
  T _cached(int id) => _decoded[id] ??= _read(id, _rows[id]!);

  bool _visible(Map<String, dynamic> data, bool includeDeleted) =>
      includeDeleted || data['syncDeletedAt'] == null;

  Future<T?> get(int id) async {
    await _ensure();
    final data = _rows[id];
    return data == null ? null : _read(id, data);
  }

  /// Every row, in no particular order; tombstoned ones only with
  /// [includeDeleted].
  Future<List<T>> all({bool includeDeleted = false}) async {
    await _ensure();
    return [
      for (final e in _rows.entries)
        if (_visible(e.value, includeDeleted)) _read(e.key, e.value),
    ];
  }

  /// Every row like [all], but the copies decoded once and shared with the
  /// next reads, so a long history isn't built anew each time: only for
  /// code that never changes them nor saves them (Estatísticas, Histórico's
  /// Tudo). With [includeDeleted], the tombstones too.
  Future<List<T>> allReadOnly({bool includeDeleted = false}) async {
    await _ensure();
    return [
      for (final e in _rows.entries)
        if (_visible(e.value, includeDeleted)) _cached(e.key),
    ];
  }

  /// The rows [test] accepts, in no particular order. [test] sees each row
  /// as decoded once and must not change it; only the rows it accepts are
  /// built anew.
  Future<List<T>> where(
    bool Function(T row) test, {
    bool includeDeleted = false,
  }) async {
    await _ensure();
    return [
      for (final e in _rows.entries)
        if (_visible(e.value, includeDeleted) && test(_cached(e.key)))
          _read(e.key, e.value),
    ];
  }

  /// The first row [test] accepts (the oldest saved), or null. [test] must
  /// not change the row (see [where]).
  Future<T?> firstWhere(
    bool Function(T row) test, {
    bool includeDeleted = false,
  }) async {
    await _ensure();
    int? first;
    for (final e in _rows.entries) {
      if (first != null && e.key >= first) continue;
      if (_visible(e.value, includeDeleted) && test(_cached(e.key))) {
        first = e.key;
      }
    }
    return first == null ? null : _read(first, _rows[first]!);
  }

  /// Saves [row], giving it an id if it has none (0); returns the id.
  Future<int> put(T row) async {
    await putAll([row]);
    return row.id;
  }

  Future<void> putAll(List<T> rows) async {
    if (rows.isEmpty) return;
    await _ensure();
    await _write(_encode(rows));
    if (rows.any((r) => !r.synced)) LocalDb._localWrites.add(name);
  }

  /// [rows] as stored, giving each an id if it has none.
  Map<int, Map<String, dynamic>> _encode(List<T> rows) {
    final encoded = <int, Map<String, dynamic>>{};
    for (final row in rows) {
      if (row.id <= 0) row.id = ++_lastId;
      if (row.id > _lastId) _lastId = row.id;
      // Encoded and decoded, so memory never shares a list with [row].
      final json = jsonEncode(row.toJson()..['id'] = row.id);
      final data = jsonDecode(json) as Map<String, dynamic>;
      _textOf[data] = json;
      encoded[row.id] = data;
    }
    return encoded;
  }

  /// The text [_encode] made each row's map from, so [_write] and the
  /// comparisons in [applyRemote] don't encode it again. Only for maps
  /// nothing changes afterwards (every map in memory is replaced, never
  /// changed in place).
  static final _textOf = Expando<String>('localRowText');

  /// [data] as stored in SQLite.
  static String _text(Map<String, dynamic> data) =>
      _textOf[data] ?? jsonEncode(data);

  Future<void> _write(Map<int, Map<String, dynamic>> pending) async {
    if (pending.isEmpty) return;
    await _db.transaction(() async {
      for (final e in pending.entries) {
        await _db.customStatement(
          'INSERT OR REPLACE INTO local_rows (collection, id, data) '
          'VALUES (?, ?, ?)',
          [name, e.key, _text(e.value)],
        );
      }
    });
    _rows.addAll(pending);
    pending.keys.forEach(_decoded.remove);
    _reindex(pending.keys);
  }

  // ---- The rows by their key online ([syncKeyOf]), for applyRemote ----
  // Built once, then kept up to date on writes, instead of decoding every
  // row of the collection on each pull.

  Map<String, int>? _byKey;
  Map<int, String>? _keyOfId;

  Map<String, int> _keyIndex() {
    if (_byKey case final byKey?) return byKey;
    final byKey = <String, int>{};
    final keyOf = <int, String>{};
    for (final id in _rows.keys) {
      final key = syncKeyOf(_cached(id));
      byKey[key] = id;
      keyOf[id] = key;
    }
    _keyOfId = keyOf;
    return _byKey = byKey;
  }

  void _dropKeyIndex() {
    _byKey = null;
    _keyOfId = null;
  }

  /// After [ids] were written: a new row joins the index; a row whose key
  /// changed, or that shares its key with another row (from before keys
  /// existed), drops it, to be built again as before.
  void _reindex(Iterable<int> ids) {
    final byKey = _byKey;
    final keyOf = _keyOfId;
    if (byKey == null || keyOf == null) return;
    for (final id in ids) {
      final key = syncKeyOf(_cached(id));
      final old = keyOf[id];
      if (old == key) continue;
      if (old != null || (byKey[key] ?? id) != id) {
        _dropKeyIndex();
        return;
      }
      byKey[key] = id;
      keyOf[id] = key;
    }
  }

  /// Tombstones the row with [id] (see [SyncMeta.softDelete]); false when
  /// there is none or it already is one.
  Future<bool> softDelete(int id) async {
    final row = await get(id);
    if (row == null || row.syncDeletedAt != null) return false;
    SyncMeta.softDelete(row);
    await put(row);
    return true;
  }

  /// Tombstones every row; false when there was none.
  Future<bool> softDeleteAll() async {
    final rows = await all();
    if (rows.isEmpty) return false;
    rows.forEach(SyncMeta.softDelete);
    await putAll(rows);
    return true;
  }

  /// Removes every row for good, tombstones included.
  Future<void> clear() async {
    await _db.customStatement('DELETE FROM local_rows WHERE collection = ?', [
      name,
    ]);
    _setRaw(const {});
  }

  /// Removes the rows [test] accepts for good, tombstones included.
  Future<void> deleteWhere(bool Function(T row) test) async {
    await _ensure();
    final ids = [
      for (final id in _rows.keys)
        if (test(_cached(id))) id,
    ];
    if (ids.isEmpty) return;
    await _db.transaction(() async {
      for (final id in ids) {
        await _db.customStatement(
          'DELETE FROM local_rows WHERE collection = ? AND id = ?',
          [name, id],
        );
      }
    });
    for (final id in ids) {
      _rows.remove(id);
      _decoded.remove(id);
    }
    _dropKeyIndex();
  }

  /// Every row (tombstones included) as JSON, for a backup, as its model
  /// writes it: a field the model dropped (a phone number, a whole date of
  /// birth) stays out, even from rows an older version stored.
  Future<List<Map<String, dynamic>>> exportJson() async {
    await _ensure();
    return [for (final e in _rows.entries) _read(e.key, e.value).toJson()];
  }

  /// Replaces every row with [rows] from a backup (see [exportJson]). They
  /// are pending, so the next sync pushes them (and keeps whichever copy of
  /// each row was saved last).
  Future<void> importJson(List<Map<String, dynamic>> rows) async {
    await clear();
    await putAll([for (final j in rows) _fromJson(j)..synced = false]);
  }

  // ---- Sync (see SyncEngine) ----

  String syncKeyOf(T row) => _syncKey?.call(row) ?? row.syncUuid;

  /// What is stored online for [row]: its JSON without the local fields.
  Map<String, dynamic> syncData(T row) => row.toJson()
    ..remove('id')
    ..remove('synced');

  /// How many rows are kept here, not counting the deleted ones.
  int get count => _unread
      ? _unreadStats.visible
      : switch (_raw) {
          // Not decoded yet: from the text, which `_write` encoded (compact, the
          // sync fields only at the top).
          final raw? =>
            raw.values
                .where(
                  (t) =>
                      !t.contains('"syncDeletedAt":') ||
                      t.contains('"syncDeletedAt":null'),
                )
                .length,
          null => _rows.values.where((r) => _visible(r, false)).length,
        };

  /// How many rows (deletes included) are saved here and not yet pushed.
  int get pendingCount => _unread
      ? _unreadStats.pending
      : switch (_raw) {
          final raw? =>
            raw.values.where((t) => t.contains('"synced":false')).length,
          null => _rows.values.where((r) => r['synced'] == false).length,
        };

  /// The rows to push, tombstones included: those pending, or with [all]
  /// every row (the first sync with a store).
  Future<List<T>> toPush({bool all = false}) async {
    await _ensure();
    return [
      for (final e in _rows.entries)
        // The stored flag, as [SyncFields] reads it: no row is built to
        // look at it.
        if (all || !boolFromJson(e.value['synced'], fallback: true))
          _read(e.key, e.value),
    ];
  }

  /// Marks [pushed] as synced, unless a row was saved again since it was
  /// read for the push.
  Future<void> markSynced(Iterable<SyncedRow> pushed) async {
    await _ensure();
    final done = <int, Map<String, dynamic>>{};
    for (final row in pushed) {
      final current = _rows[row.id];
      if (current == null || current['synced'] != false) continue;
      final savedAt = dateFromJson(current['syncUpdatedAt']);
      if (savedAt == null || !savedAt.isAtSameMomentAs(row.syncUpdatedAt)) {
        continue;
      }
      done[row.id] = {...current, 'synced': true};
    }
    await _write(done);
  }

  /// [r] from the server over the local row [id] ([current] as stored),
  /// combined by [_merge]: the row to write (pending when the server's copy
  /// lacks something of this one's, so it goes back up), `{}` when nothing
  /// changes, null for a tombstone (the usual rule decides).
  Map<String, dynamic>? _mergeInto(
    int id,
    Map<String, dynamic> current,
    ({String key, Map<String, dynamic> data, DateTime updatedAt}) r,
  ) {
    if (current['syncDeletedAt'] != null || r.data['syncDeletedAt'] != null) {
      return null;
    }
    final local = {...current}
      ..remove('id')
      ..remove('synced');
    final remote = {...r.data, 'syncUpdatedAt': dateToJson(r.updatedAt)};
    final merged = _merge!(local, remote);
    final T row;
    if (_sameContent(merged, remote)) {
      // The server's copy has it all: take it, unless this one is it.
      if (current['synced'] != false && _sameContent(current, remote)) {
        return const {};
      }
      row = _fromJson(remote)
        ..syncUpdatedAt = r.updatedAt
        ..synced = true;
    } else {
      final savedAt = dateFromJson(current['syncUpdatedAt']);
      // This copy already holds the result and waits to be sent.
      if (current['synced'] == false &&
          _sameContent(merged, current) &&
          savedAt != null &&
          savedAt.isAfter(r.updatedAt)) {
        return const {};
      }
      // Saved after the server's copy, so the server takes it.
      final later = r.updatedAt.add(const Duration(milliseconds: 1));
      final now = ServerClock.now();
      row = _fromJson(merged)
        ..syncUpdatedAt = now.isAfter(later) ? now : later
        ..synced = false;
      _mergedPending = true;
    }
    row.id = id;
    final encoded = _encode([row])[id]!;
    return _text(encoded) == jsonEncode(current) ? const {} : encoded;
  }

  /// Saves rows from the server ([data] as [syncData] wrote it, under their
  /// [syncKeyOf] key), each over the local row with the same key unless the
  /// local one was saved at the same time or later. With [replaceSynced], a
  /// local row with nothing pending takes the server's copy saved at the
  /// same time too: the server gives out people redacted, and a copy kept
  /// from before must not stay whole. Returns how many changed.
  Future<int> applyRemote(
    List<({String key, Map<String, dynamic> data, DateTime updatedAt})> rows, {
    bool replaceSynced = false,
  }) async {
    if (rows.isEmpty) return 0;
    await _ensure();
    // A copy: it takes the new rows' ids before they are written.
    final byKey = {..._keyIndex()};
    final staged = <int, Map<String, dynamic>>{};
    for (final r in rows) {
      final id = byKey[r.key];
      if (id != null && _merge != null) {
        final merged = _mergeInto(id, staged[id] ?? _rows[id]!, r);
        if (merged != null) {
          if (merged.isNotEmpty) staged[id] = merged;
          continue;
        }
      }
      if (id != null) {
        final current = staged[id] ?? _rows[id]!;
        final savedAt = dateFromJson(current['syncUpdatedAt']);
        final replace =
            replaceSynced &&
            current['synced'] != false &&
            (savedAt == null || !r.updatedAt.isBefore(savedAt));
        if (!replace && savedAt != null && !r.updatedAt.isAfter(savedAt)) {
          continue;
        }
      }
      final row = _fromJson(r.data)
        ..id = id ?? 0
        ..syncUpdatedAt = r.updatedAt
        ..synced = true;
      final encoded = _encode([row]);
      // The same row again (every pull overlaps the last): nothing changed.
      if (id != null &&
          _text(encoded[id]!) == jsonEncode(staged[id] ?? _rows[id])) {
        byKey[r.key] = id;
        continue;
      }
      staged.addAll(encoded);
      // Later rows in [rows] with the same key compare with this one.
      byKey[r.key] = row.id;
    }
    await _write(staged);
    return staged.length;
  }
}

/// Two copies are the same row, whatever their save times.
bool _sameContent(Map<String, dynamic> a, Map<String, dynamic> b) {
  Map<String, dynamic> strip(Map<String, dynamic> m) => {...m}
    ..remove('id')
    ..remove('synced')
    ..remove('syncUpdatedAt')
    ..remove('lastUpdatedAt');
  return jsonEncode(strip(a)) == jsonEncode(strip(b));
}

List<Object?> _decodeAll(List<String> texts) => [
  for (final t in texts) jsonDecode(t),
];

/// [d]'s local date as "2026-10-30", the online key of a row there is one
/// of per day or week.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The SQLite database: one table, made with plain SQL, so there is no
/// Drift code to generate.
class _Database extends GeneratedDatabase {
  _Database(super.executor);

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  Iterable<DatabaseSchemaEntity> get allSchemaEntities => const [];

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {},
    beforeOpen: (details) async {
      await customStatement(
        'CREATE TABLE IF NOT EXISTS local_rows ('
        'collection TEXT NOT NULL, '
        'id INTEGER NOT NULL, '
        'data TEXT NOT NULL, '
        'PRIMARY KEY (collection, id))',
      );
      await customStatement(
        'CREATE TABLE IF NOT EXISTS local_photos ('
        'name TEXT NOT NULL PRIMARY KEY, '
        'bytes BLOB NOT NULL, '
        'uploaded INTEGER NOT NULL DEFAULT 0)',
      );
      await customStatement(
        'CREATE TABLE IF NOT EXISTS local_files ('
        'name TEXT NOT NULL PRIMARY KEY, '
        'bytes BLOB NOT NULL)',
      );
    },
  );
}
