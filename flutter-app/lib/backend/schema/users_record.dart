import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/enums/enums.dart';


import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class UsersRecord extends FirestoreRecord {
  UsersRecord._(
    super.reference,
    super.data,
  ) {
    _initializeFields();
  }

  // "email" field.
  String? _email;
  String get email => _email ?? '';
  bool hasEmail() => _email != null;

  // "display_name" field.
  String? _displayName;
  String get displayName => _displayName ?? '';
  bool hasDisplayName() => _displayName != null;

  // "photo_url" field.
  String? _photoUrl;
  String get photoUrl => _photoUrl ?? '';
  bool hasPhotoUrl() => _photoUrl != null;

  // "uid" field.
  String? _uid;
  String get uid => _uid ?? '';
  bool hasUid() => _uid != null;

  // "created_time" field.
  DateTime? _createdTime;
  DateTime? get createdTime => _createdTime;
  bool hasCreatedTime() => _createdTime != null;

  // "phone_number" field.
  String? _phoneNumber;
  String get phoneNumber => _phoneNumber ?? '';
  bool hasPhoneNumber() => _phoneNumber != null;

  // "role" field.
  Role? _role;
  Role? get role => _role;
  bool hasRole() => _role != null;

  // "dob" field.
  DateTime? _dob;
  DateTime? get dob => _dob;
  bool hasDob() => _dob != null;

  // "gender" field.
  Gender? _gender;
  Gender? get gender => _gender;
  bool hasGender() => _gender != null;

  // "full_name" field.
  String? _fullName;
  String get fullName => _fullName ?? '';
  bool hasFullName() => _fullName != null;

  // "trophies" field.
  int? _trophies;
  int get trophies => _trophies ?? 0;
  bool hasTrophies() => _trophies != null;

  // "coins" field.
  int? _coins;
  int get coins => _coins ?? 0;
  bool hasCoins() => _coins != null;

  // "subscription" field.
  Subscription? _subscription;
  Subscription? get subscription => _subscription;
  bool hasSubscription() => _subscription != null;

  // "group" field.
  DocumentReference? _group;
  DocumentReference? get group => _group;
  bool hasGroup() => _group != null;

  // "groupName" field.
  String? _groupName;
  String get groupName => _groupName ?? '';
  bool hasGroupName() => _groupName != null;

  // "birth_month" field.
  int? _birthMonth;
  int get birthMonth => _birthMonth ?? 0;
  bool hasBirthMonth() => _birthMonth != null;

  // "birth_day" field.
  int? _birthDay;
  int get birthDay => _birthDay ?? 0;
  bool hasBirthDay() => _birthDay != null;

  // "subscription_expiration" field.
  DateTime? _subscriptionExpiration;
  DateTime? get subscriptionExpiration => _subscriptionExpiration;
  bool hasSubscriptionExpiration() => _subscriptionExpiration != null;

  // "title" field.
  String? _title;
  String get title => _title ?? '';
  bool hasTitle() => _title != null;

  // "subscription_next_billing" field.
  DateTime? _subscriptionNextBilling;
  DateTime? get subscriptionNextBilling => _subscriptionNextBilling;
  bool hasSubscriptionNextBilling() => _subscriptionNextBilling != null;

  // "share_steps" field.
  bool? _shareSteps;
  bool get shareSteps => _shareSteps ?? true;
  bool hasShareSteps() => _shareSteps != null;

  // "share_sleep" field.
  bool? _shareSleep;
  bool get shareSleep => _shareSleep ?? true;
  bool hasShareSleep() => _shareSleep != null;

  // "share_heart_rate" field.
  bool? _shareHeartRate;
  bool get shareHeartRate => _shareHeartRate ?? true;
  bool hasShareHeartRate() => _shareHeartRate != null;

  // "notification_permission_asked" field.
  bool? _notificationPermissionAsked;
  bool get notificationPermissionAsked => _notificationPermissionAsked ?? false;
  bool hasNotificationPermissionAsked() => _notificationPermissionAsked != null;

  void _initializeFields() {
    _email = snapshotData['email'] as String?;
    _displayName = snapshotData['display_name'] as String?;
    _photoUrl = snapshotData['photo_url'] as String?;
    _uid = snapshotData['uid'] as String?;
    _createdTime = snapshotData['created_time'] as DateTime?;
    _phoneNumber = snapshotData['phone_number'] as String?;
    _role = snapshotData['role'] is Role
        ? snapshotData['role']
        : deserializeEnum<Role>(snapshotData['role']);
    _dob = snapshotData['dob'] as DateTime?;
    _gender = snapshotData['gender'] is Gender
        ? snapshotData['gender']
        : deserializeEnum<Gender>(snapshotData['gender']);
    _fullName = snapshotData['full_name'] as String?;
    _trophies = castToType<int>(snapshotData['trophies']);
    _coins = castToType<int>(snapshotData['coins']);
    _subscription = snapshotData['subscription'] is Subscription
        ? snapshotData['subscription']
        : deserializeEnum<Subscription>(snapshotData['subscription']);
    _group = snapshotData['group'] as DocumentReference?;
    _groupName = snapshotData['groupName'] as String?;
    _birthMonth = castToType<int>(snapshotData['birth_month']);
    _birthDay = castToType<int>(snapshotData['birth_day']);
    _subscriptionExpiration =
        snapshotData['subscription_expiration'] as DateTime?;
    _title = snapshotData['title'] as String?;
    _subscriptionNextBilling =
        snapshotData['subscription_next_billing'] as DateTime?;
    _shareSteps = snapshotData['share_steps'] as bool?;
    _shareSleep = snapshotData['share_sleep'] as bool?;
    _shareHeartRate = snapshotData['share_heart_rate'] as bool?;
    _notificationPermissionAsked =
        snapshotData['notification_permission_asked'] as bool?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('users');

  static Stream<UsersRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => UsersRecord.fromSnapshot(s));

  static Future<UsersRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => UsersRecord.fromSnapshot(s));

  static UsersRecord fromSnapshot(DocumentSnapshot snapshot) => UsersRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static UsersRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      UsersRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'UsersRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is UsersRecord &&
      reference.path.hashCode == other.reference.path.hashCode;
}

Map<String, dynamic> createUsersRecordData({
  String? email,
  String? displayName,
  String? photoUrl,
  String? uid,
  DateTime? createdTime,
  String? phoneNumber,
  Role? role,
  DateTime? dob,
  Gender? gender,
  String? fullName,
  int? trophies,
  int? coins,
  Subscription? subscription,
  DocumentReference? group,
  String? groupName,
  int? birthMonth,
  int? birthDay,
  DateTime? subscriptionExpiration,
  String? title,
  DateTime? subscriptionNextBilling,
  bool? shareSteps,
  bool? shareSleep,
  bool? shareHeartRate,
  bool? notificationPermissionAsked,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'email': email,
      'display_name': displayName,
      'photo_url': photoUrl,
      'uid': uid,
      'created_time': createdTime,
      'phone_number': phoneNumber,
      'role': role,
      'dob': dob,
      'gender': gender,
      'full_name': fullName,
      'trophies': trophies,
      'coins': coins,
      'subscription': subscription,
      'group': group,
      'groupName': groupName,
      'birth_month': birthMonth,
      'birth_day': birthDay,
      'subscription_expiration': subscriptionExpiration,
      'title': title,
      'subscription_next_billing': subscriptionNextBilling,
      'share_steps': shareSteps,
      'share_sleep': shareSleep,
      'share_heart_rate': shareHeartRate,
      'notification_permission_asked': notificationPermissionAsked,
    }.withoutNulls,
  );

  return firestoreData;
}

class UsersRecordDocumentEquality implements Equality<UsersRecord> {
  const UsersRecordDocumentEquality();

  @override
  bool equals(UsersRecord? e1, UsersRecord? e2) {
    return e1?.email == e2?.email &&
        e1?.displayName == e2?.displayName &&
        e1?.photoUrl == e2?.photoUrl &&
        e1?.uid == e2?.uid &&
        e1?.createdTime == e2?.createdTime &&
        e1?.phoneNumber == e2?.phoneNumber &&
        e1?.role == e2?.role &&
        e1?.dob == e2?.dob &&
        e1?.gender == e2?.gender &&
        e1?.fullName == e2?.fullName &&
        e1?.trophies == e2?.trophies &&
        e1?.coins == e2?.coins &&
        e1?.subscription == e2?.subscription &&
        e1?.group == e2?.group &&
        e1?.groupName == e2?.groupName &&
        e1?.birthMonth == e2?.birthMonth &&
        e1?.birthDay == e2?.birthDay &&
        e1?.subscriptionExpiration == e2?.subscriptionExpiration &&
        e1?.title == e2?.title &&
        e1?.subscriptionNextBilling == e2?.subscriptionNextBilling;
  }

  @override
  int hash(UsersRecord? e) => const ListEquality().hash([
        e?.email,
        e?.displayName,
        e?.photoUrl,
        e?.uid,
        e?.createdTime,
        e?.phoneNumber,
        e?.role,
        e?.dob,
        e?.gender,
        e?.fullName,
        e?.trophies,
        e?.coins,
        e?.subscription,
        e?.group,
        e?.groupName,
        e?.birthMonth,
        e?.birthDay,
        e?.subscriptionExpiration,
        e?.title,
        e?.subscriptionNextBilling
      ]);

  @override
  bool isValidKey(Object? o) => o is UsersRecord;
}
