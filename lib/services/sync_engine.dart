import 'package:shared_preferences/shared_preferences.dart';

import '../models/local_row.dart';
import 'local_db.dart';

/// One row as the online database keeps it (`records` in `supabase/`).
class SyncRecord {
  const SyncRecord({
    required this.collection,
    required this.id,
    required this.data,
    required this.updatedAt,
    this.deletedAt,
    this.serverUpdatedAt,
  });

  factory SyncRecord.fromServerJson(Map<String, dynamic> j) => SyncRecord(
    collection: j['collection'] as String,
    id: j['id'] as String,
    data: Map<String, dynamic>.from(j['data'] as Map),
    updatedAt: DateTime.parse(j['updated_at'] as String),
    deletedAt: switch (j['deleted_at']) {
      final String d => DateTime.parse(d),
      _ => null,
    },
    serverUpdatedAt: switch (j['server_updated_at']) {
      final String d => DateTime.parse(d),
      _ => null,
    },
  );

  /// The model name ("Person").
  final String collection;

  /// The row's key: `LocalCollection.syncKeyOf`.
  final String id;

  /// The row's JSON: `LocalCollection.syncData`.
  final Map<String, dynamic> data;

  /// When the row was last saved, by the device that saved it.
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// When the server last wrote the row, by its clock; null on rows being
  /// pushed.
  final DateTime? serverUpdatedAt;

  /// The row as `push_records` takes it.
  Map<String, dynamic> toPushJson() => {
    'collection': collection,
    'id': id,
    'data': data,
    'updated_at': updatedAt.toUtc().toIso8601String(),
    'deleted_at': deletedAt?.toUtc().toIso8601String(),
  };
}

/// The online side of sync, for one store: `SupabaseSyncRemote`, or an
/// in-memory one in tests.
abstract interface class SyncRemote {
  /// Saves [rows] where each is newer than the server's copy; returns the
  /// server's copy of those where it was newer (last write wins).
  Future<List<SyncRecord>> push(List<SyncRecord> rows);

  /// Up to [limit] rows the server wrote at [since] or later (all with
  /// null), oldest write first.
  Future<List<SyncRecord>> pull({DateTime? since, required int limit});

  /// An event each time the server writes one of the store's rows (from
  /// any device, this one included), while listened to.
  Stream<void> get changes;
}

/// What one [SyncEngine.run] did.
typedef SyncReport = ({int pushed, int pulled});

/// Brings [db] and a store's online rows ([remote]) up to date with each
/// other: pulls what the server got since the last pull, then pushes the
/// rows saved here since the last sync. Last write wins, by each row's
/// `syncUpdatedAt`.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.remote,
    required this.storeId,
    required this.prefs,
    this.canPush = true,
  });

  final LocalDb db;
  final SyncRemote remote;
  final String storeId;
  final SharedPreferences prefs;

  /// False for a viewer, who can't change the store's rows: pull only, and
  /// what they save stays on this device.
  final bool canPush;

  static const _pushBatch = 500;
  static const _pullPage = 1000;

  /// Each pull starts this long before the last one ended: a write still
  /// committing then can carry an earlier server time. Rows seen twice
  /// change nothing.
  static const _overlap = Duration(minutes: 1);

  static const _cursorPrefix = 'syncCursor:';
  String get _cursorKey => '$_cursorPrefix$storeId';

  /// Forgets where the store [storeId]'s pulls got to, so the next sync
  /// pushes every row and pulls everything again: after this account's
  /// access changed, so people come back as it may now read them.
  static Future<void> forgetCursor(SharedPreferences prefs, String storeId) =>
      prefs.remove('$_cursorPrefix$storeId');

  /// Forgets where every store's pulls got to, so the next sync pushes
  /// every row and pulls everything again: after a backup import, which
  /// replaces rows here without going through the server.
  static Future<void> forgetCursors(SharedPreferences prefs) async {
    for (final k in prefs.getKeys().toList()) {
      if (k.startsWith(_cursorPrefix)) await prefs.remove(k);
    }
  }

  /// Where the store [storeId]'s pulls got to (the server's clock), or
  /// null before the first pull.
  static DateTime? cursorOf(SharedPreferences prefs, String storeId) =>
      switch (prefs.getString('$_cursorPrefix$storeId')) {
        final String c => DateTime.tryParse(c),
        _ => null,
      };

  Future<SyncReport> run() async {
    final cursor = cursorOf(prefs, storeId);
    final changed = <String>{};
    var pushed = 0;
    // Pull first: a row saved here meanwhile (the day's tasks, made empty
    // when a screen opened before this sync) merges with the server's copy
    // before it goes up. Pushed first, it is newer and replaces that copy
    // whole (last write wins), losing what other devices marked, until
    // they sync again.
    final pulled = await _pull(cursor, changed);
    if (canPush) {
      // What the pull merged goes up in this push.
      for (final c in db.collections) {
        c.takeMergedPending();
      }
      for (final c in db.collections) {
        pushed += await _push(c, all: cursor == null, changed: changed);
      }
    }
    // Rows merged on the way (a push that lost to a copy saved meanwhile)
    // go back up at once, so the other phone gets the combined copy.
    if (canPush) {
      for (final c in db.collections) {
        if (c.takeMergedPending()) {
          pushed += await _push(c, all: false, changed: changed);
        }
      }
    }
    LocalDb.notifyRemoteChanges(changed);
    return (pushed: pushed, pulled: pulled);
  }

  Future<int> _push(
    LocalCollection<SyncedRow> c, {
    required bool all,
    required Set<String> changed,
  }) async {
    final rows = await c.toPush(all: all);
    // One row per key, the last saved (no key may be pushed twice in one
    // call): two rows can share a period's key from before keys existed.
    final byKey = <String, List<SyncedRow>>{};
    for (final r in rows) {
      final key = c.syncKeyOf(r);
      if (key.isEmpty) continue;
      (byKey[key] ??= []).add(r);
    }
    final keys = byKey.keys.toList();
    for (var i = 0; i < keys.length; i += _pushBatch) {
      final batch = keys.skip(i).take(_pushBatch).toList();
      final records = [
        for (final k in batch)
          _record(
            c,
            k,
            byKey[k]!.reduce(
              (a, b) => b.syncUpdatedAt.isAfter(a.syncUpdatedAt) ? b : a,
            ),
          ),
      ];
      final newer = await remote.push(records);
      // Every row of a key: the older ones were replaced by the pushed one.
      await c.markSynced([for (final k in batch) ...byKey[k]!]);
      if (await c.applyRemote([
            for (final r in newer) _incoming(r),
          ], replaceSynced: _redacted(c.name)) >
          0) {
        changed.add(c.name);
      }
    }
    return keys.length;
  }

  Future<int> _pull(DateTime? cursor, Set<String> changed) async {
    final byName = {for (final c in db.collections) c.name: c};
    var since = cursor?.subtract(_overlap);
    var newest = cursor;
    var pulled = 0;
    while (true) {
      final page = await remote.pull(since: since, limit: _pullPage);
      pulled += page.length;
      final byCollection = <String, List<SyncRecord>>{};
      for (final r in page) {
        // A collection this version doesn't know: left for a newer one.
        if (!byName.containsKey(r.collection)) continue;
        (byCollection[r.collection] ??= []).add(r);
      }
      for (final e in byCollection.entries) {
        final rows = [for (final r in e.value) _incoming(r)];
        final c = byName[e.key]!;
        if (await c.applyRemote(rows, replaceSynced: _redacted(e.key)) > 0) {
          changed.add(e.key);
        }
      }
      final last = page.isEmpty ? null : page.last.serverUpdatedAt;
      if (last != null && (newest == null || last.isAfter(newest))) {
        newest = last;
        await prefs.setString(_cursorKey, last.toUtc().toIso8601String());
      }
      // A short page is the end; so is one that didn't move on (a full page
      // of rows written at the very same time, which can't really happen).
      if (page.length < _pullPage || last == null || last == since) break;
      since = last;
    }
    if (newest == null) {
      // Nothing online yet: still remember that the first push happened.
      await prefs.setString(
        _cursorKey,
        DateTime.fromMillisecondsSinceEpoch(0).toUtc().toIso8601String(),
      );
    }
    return pulled;
  }

  /// Whether the server gives out [collection]'s rows redacted for this
  /// account (`pull_records` in `supabase/migrations`).
  static bool _redacted(String collection) => collection == 'Person';

  SyncRecord _record(LocalCollection<SyncedRow> c, String key, SyncedRow r) =>
      SyncRecord(
        collection: c.name,
        id: key,
        data: c.syncData(r),
        updatedAt: r.syncUpdatedAt,
        deletedAt: r.syncDeletedAt,
      );

  ({String key, Map<String, dynamic> data, DateTime updatedAt}) _incoming(
    SyncRecord r,
  ) => (key: r.id, data: r.data, updatedAt: r.updatedAt.toLocal());
}
