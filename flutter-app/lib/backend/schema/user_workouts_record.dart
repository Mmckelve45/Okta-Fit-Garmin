import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';


import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class UserWorkoutsRecord extends FirestoreRecord {
  UserWorkoutsRecord._(
    super.reference,
    super.data,
  ) {
    _initializeFields();
  }

  // "duration_minutes" field.
  int? _durationMinutes;
  int get durationMinutes => _durationMinutes ?? 0;
  bool hasDurationMinutes() => _durationMinutes != null;

  // "rounds" field.
  int? _rounds;
  int get rounds => _rounds ?? 0;
  bool hasRounds() => _rounds != null;

  // "title" field.
  String? _title;
  String get title => _title ?? '';
  bool hasTitle() => _title != null;

  // "description" field.
  String? _description;
  String get description => _description ?? '';
  bool hasDescription() => _description != null;

  // "exercises" field.
  List<ExerciseStruct>? _exercises;
  List<ExerciseStruct> get exercises => _exercises ?? const [];
  bool hasExercises() => _exercises != null;

  // "stimulus" field.
  String? _stimulus;
  String get stimulus => _stimulus ?? '';
  bool hasStimulus() => _stimulus != null;

  // "coach_notes" field.
  String? _coachNotes;
  String get coachNotes => _coachNotes ?? '';
  bool hasCoachNotes() => _coachNotes != null;

  // "workout_type" field.
  String? _workoutType;
  String get workoutType => _workoutType ?? '';
  bool hasWorkoutType() => _workoutType != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  // "scrapped" field.
  bool? _scrapped;
  bool get scrapped => _scrapped ?? false;
  bool hasScrapped() => _scrapped != null;

  // "pushed_to_garmin" field.
  bool? _pushedToGarmin;
  bool get pushedToGarmin => _pushedToGarmin ?? false;
  bool hasPushedToGarmin() => _pushedToGarmin != null;

  DocumentReference get parentReference => reference.parent.parent!;

  void _initializeFields() {
    _durationMinutes = castToType<int>(snapshotData['duration_minutes']);
    _rounds = castToType<int>(snapshotData['rounds']);
    _title = snapshotData['title'] as String?;
    _description = snapshotData['description'] as String?;
    _exercises = getStructList(
      snapshotData['exercises'],
      ExerciseStruct.fromMap,
    );
    _stimulus = snapshotData['stimulus'] as String?;
    _coachNotes = snapshotData['coach_notes'] as String?;
    _workoutType = snapshotData['workout_type'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
    _scrapped = snapshotData['scrapped'] as bool?;
    _pushedToGarmin = snapshotData['pushed_to_garmin'] as bool?;
  }

  static Query<Map<String, dynamic>> collection([DocumentReference? parent]) =>
      parent != null
          ? parent.collection('user_workouts')
          : FirebaseFirestore.instance.collectionGroup('user_workouts');

  static DocumentReference createDoc(DocumentReference parent, {String? id}) =>
      parent.collection('user_workouts').doc(id);

  static Stream<UserWorkoutsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => UserWorkoutsRecord.fromSnapshot(s));

  static Future<UserWorkoutsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => UserWorkoutsRecord.fromSnapshot(s));

  static UserWorkoutsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      UserWorkoutsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static UserWorkoutsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      UserWorkoutsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'UserWorkoutsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is UserWorkoutsRecord &&
      reference.path.hashCode == other.reference.path.hashCode;
}

Map<String, dynamic> createUserWorkoutsRecordData({
  int? durationMinutes,
  int? rounds,
  String? title,
  String? description,
  String? stimulus,
  String? coachNotes,
  String? workoutType,
  DateTime? createdAt,
  bool? scrapped,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'duration_minutes': durationMinutes,
      'rounds': rounds,
      'title': title,
      'description': description,
      'stimulus': stimulus,
      'coach_notes': coachNotes,
      'workout_type': workoutType,
      'created_at': createdAt,
      'scrapped': scrapped,
    }.withoutNulls,
  );

  return firestoreData;
}

class UserWorkoutsRecordDocumentEquality
    implements Equality<UserWorkoutsRecord> {
  const UserWorkoutsRecordDocumentEquality();

  @override
  bool equals(UserWorkoutsRecord? e1, UserWorkoutsRecord? e2) {
    const listEquality = ListEquality();
    return e1?.durationMinutes == e2?.durationMinutes &&
        e1?.rounds == e2?.rounds &&
        e1?.title == e2?.title &&
        e1?.description == e2?.description &&
        listEquality.equals(e1?.exercises, e2?.exercises) &&
        e1?.stimulus == e2?.stimulus &&
        e1?.coachNotes == e2?.coachNotes &&
        e1?.workoutType == e2?.workoutType &&
        e1?.createdAt == e2?.createdAt &&
        e1?.scrapped == e2?.scrapped;
  }

  @override
  int hash(UserWorkoutsRecord? e) => const ListEquality().hash([
        e?.durationMinutes,
        e?.rounds,
        e?.title,
        e?.description,
        e?.exercises,
        e?.stimulus,
        e?.coachNotes,
        e?.workoutType,
        e?.createdAt,
        e?.scrapped
      ]);

  @override
  bool isValidKey(Object? o) => o is UserWorkoutsRecord;
}
