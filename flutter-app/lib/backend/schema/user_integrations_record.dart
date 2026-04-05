import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';


import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

/// Integrations to Garmin, Whoop, Apple Health, or Google Fit
class UserIntegrationsRecord extends FirestoreRecord {
  UserIntegrationsRecord._(
    super.reference,
    super.data,
  ) {
    _initializeFields();
  }

  // "type" field.
  String? _type;
  String get type => _type ?? '';
  bool hasType() => _type != null;

  // "provider" field.
  String? _provider;
  String get provider => _provider ?? '';
  bool hasProvider() => _provider != null;

  // "accessToken" field.
  String? _accessToken;
  String get accessToken => _accessToken ?? '';
  bool hasAccessToken() => _accessToken != null;

  // "refreshToken" field.
  String? _refreshToken;
  String get refreshToken => _refreshToken ?? '';
  bool hasRefreshToken() => _refreshToken != null;

  // "lastSync" field.
  DateTime? _lastSync;
  DateTime? get lastSync => _lastSync;
  bool hasLastSync() => _lastSync != null;

  // "connected" field.
  bool? _connected;
  bool get connected => _connected ?? false;
  bool hasConnected() => _connected != null;

  DocumentReference get parentReference => reference.parent.parent!;

  void _initializeFields() {
    _type = snapshotData['type'] as String?;
    _provider = snapshotData['provider'] as String?;
    _accessToken = snapshotData['accessToken'] as String?;
    _refreshToken = snapshotData['refreshToken'] as String?;
    _lastSync = snapshotData['lastSync'] as DateTime?;
    _connected = snapshotData['connected'] as bool?;
  }

  static Query<Map<String, dynamic>> collection([DocumentReference? parent]) =>
      parent != null
          ? parent.collection('user_integrations')
          : FirebaseFirestore.instance.collectionGroup('user_integrations');

  static DocumentReference createDoc(DocumentReference parent, {String? id}) =>
      parent.collection('user_integrations').doc(id);

  static Stream<UserIntegrationsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => UserIntegrationsRecord.fromSnapshot(s));

  static Future<UserIntegrationsRecord> getDocumentOnce(
          DocumentReference ref) =>
      ref.get().then((s) => UserIntegrationsRecord.fromSnapshot(s));

  static UserIntegrationsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      UserIntegrationsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static UserIntegrationsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      UserIntegrationsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'UserIntegrationsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is UserIntegrationsRecord &&
      reference.path.hashCode == other.reference.path.hashCode;
}

Map<String, dynamic> createUserIntegrationsRecordData({
  String? type,
  String? provider,
  String? accessToken,
  String? refreshToken,
  DateTime? lastSync,
  bool? connected,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'type': type,
      'provider': provider,
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'lastSync': lastSync,
      'connected': connected,
    }.withoutNulls,
  );

  return firestoreData;
}

class UserIntegrationsRecordDocumentEquality
    implements Equality<UserIntegrationsRecord> {
  const UserIntegrationsRecordDocumentEquality();

  @override
  bool equals(UserIntegrationsRecord? e1, UserIntegrationsRecord? e2) {
    return e1?.type == e2?.type &&
        e1?.provider == e2?.provider &&
        e1?.accessToken == e2?.accessToken &&
        e1?.refreshToken == e2?.refreshToken &&
        e1?.lastSync == e2?.lastSync &&
        e1?.connected == e2?.connected;
  }

  @override
  int hash(UserIntegrationsRecord? e) => const ListEquality().hash([
        e?.type,
        e?.provider,
        e?.accessToken,
        e?.refreshToken,
        e?.lastSync,
        e?.connected
      ]);

  @override
  bool isValidKey(Object? o) => o is UserIntegrationsRecord;
}
