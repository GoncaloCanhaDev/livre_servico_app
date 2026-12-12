import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase/supabase.dart';
import 'package:uuid/uuid.dart';

import '../models/app_document.dart';
import 'document_service.dart';
import 'photo_store.dart';
import 'server_clock.dart';
import 'sync_engine.dart';

/// [SyncRemote] on the Supabase database in `supabase/migrations`: pushes
/// through `push_records`, pulls through `pull_records` (people redacted to
/// what this account may read). [client] must be signed in
/// as a member of [storeId].
class SupabaseSyncRemote implements SyncRemote, ServerTimeSource {
  SupabaseSyncRemote(this.client, this.storeId);

  final SupabaseClient client;
  final String storeId;

  @override
  Future<List<SyncRecord>> push(List<SyncRecord> rows) async {
    final newer = await client.rpc<List<dynamic>>(
      'push_records',
      params: {
        'p_store': storeId,
        'p_rows': [for (final r in rows) r.toPushJson()],
      },
    );
    return [
      for (final r in newer)
        SyncRecord.fromServerJson(Map<String, dynamic>.from(r as Map)),
    ];
  }

  @override
  Future<List<SyncRecord>> pull({DateTime? since, required int limit}) async {
    final rows = await client.rpc<List<dynamic>>(
      'pull_records',
      params: {
        'p_store': storeId,
        'p_since': since?.toUtc().toIso8601String(),
        'p_limit': limit,
      },
    );
    return [
      for (final r in rows)
        SyncRecord.fromServerJson(Map<String, dynamic>.from(r as Map)),
    ];
  }

  /// The database's `now()` (`server_now`).
  @override
  Future<DateTime> serverNow() async =>
      DateTime.parse(await client.rpc<String>('server_now')).toLocal();

  /// Supabase Realtime on `records` (published by the first migration),
  /// for this store's rows; the access rules still apply.
  @override
  Stream<void> get changes {
    RealtimeChannel? channel;
    late final StreamController<void> events;
    events = StreamController<void>(
      onListen: () {
        channel = client
            .channel('records:$storeId')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'records',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'store_id',
                value: storeId,
              ),
              callback: (_) => events.add(null),
            )
            .subscribe();
      },
      onCancel: () async {
        if (channel case final c?) await client.removeChannel(c);
      },
    );
    return events.stream;
  }
}

/// [PhotoRemote] on the `photos` bucket in Supabase Storage, one folder per
/// store (see `supabase/migrations`).
class SupabasePhotoRemote implements PhotoRemote {
  SupabasePhotoRemote(this.client, this.storeId);

  final SupabaseClient client;
  final String storeId;

  StorageFileApi get _bucket => client.storage.from('photos');

  @override
  Future<void> upload(String name, Uint8List bytes) => _bucket.uploadBinary(
    '$storeId/$name',
    bytes,
    fileOptions: FileOptions(
      upsert: true,
      contentType: storageContentType(name),
    ),
  );

  @override
  Future<Uint8List> download(String name) => _bucket.download('$storeId/$name');
}

/// [DocumentRemote] on the `documents` table and bucket (see
/// `supabase/migrations/20261101090000_documents.sql`): the same for every
/// store, written only by the admin.
class SupabaseDocumentRemote implements DocumentRemote {
  SupabaseDocumentRemote(this.client);

  final SupabaseClient client;

  StorageFileApi get _bucket => client.storage.from('documents');

  @override
  Future<List<AppDocument>> list() async {
    final rows = await client.from('documents').select();
    return [for (final r in rows) AppDocument.fromJson(r)];
  }

  @override
  Future<Uint8List> download(String fileName) => _bucket.download(fileName);

  @override
  Future<void> add(String title, Uint8List bytes) async {
    final fileName = '${const Uuid().v4()}.pdf';
    await _bucket.uploadBinary(
      fileName,
      bytes,
      fileOptions: const FileOptions(contentType: 'application/pdf'),
    );
    await client.from('documents').insert({
      'title': title,
      'file_name': fileName,
      'size': bytes.length,
    });
  }

  @override
  Future<void> rename(String id, String title) => client
      .from('documents')
      .update({
        'title': title,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      })
      .eq('id', id);

  @override
  Future<void> remove(AppDocument doc) async {
    await client.from('documents').delete().eq('id', doc.id);
    await _bucket.remove([doc.fileName]);
  }
}

/// The type a file of the store's `photos` bucket is uploaded as: photos,
/// and the Mapa da loja's planograma PDFs.
String storageContentType(String name) => name.endsWith('.pdf')
    ? 'application/pdf'
    : name.endsWith('.png')
    ? 'image/png'
    : 'image/jpeg';
