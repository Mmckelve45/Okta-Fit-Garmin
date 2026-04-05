import 'package:flutter/material.dart';
import 'flutter_flow/request_manager.dart';
import '/backend/backend.dart';
import '/backend/schema/enums/enums.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'flutter_flow/flutter_flow_util.dart';

class FFAppState extends ChangeNotifier {
  static FFAppState _instance = FFAppState._internal();

  factory FFAppState() {
    return _instance;
  }

  FFAppState._internal();

  static void reset() {
    _instance = FFAppState._internal();
  }

  Future initializePersistedState() async {
    prefs = await SharedPreferences.getInstance();
    _safeInit(() {
      _cart =
          prefs.getStringList('ff_cart')?.map((path) => path.ref).toList() ??
              _cart;
    });
    _safeInit(() {
      _recentProducts = prefs
              .getStringList('ff_recentProducts')
              ?.map((path) => path.ref)
              .toList() ??
          _recentProducts;
    });
    _safeInit(() {
      _homePageLastLoaded = prefs.containsKey('ff_homePageLastLoaded')
          ? DateTime.fromMillisecondsSinceEpoch(
              prefs.getInt('ff_homePageLastLoaded')!)
          : _homePageLastLoaded;
    });
    _safeInit(() {
      _darkModePreferred =
          prefs.getBool('ff_darkModePreferred') ?? _darkModePreferred;
    });
    _safeInit(() {
      _subscriptionCancelledAt =
          prefs.getString('ff_subscriptionCancelledAt') ??
              _subscriptionCancelledAt;
    });
    _safeInit(() {
      _birthdayWish = prefs.getString('ff_birthdayWish') ?? _birthdayWish;
    });
    _safeInit(() {
      _lastDailyStepSync = prefs.containsKey('ff_lastDailyStepSync')
          ? DateTime.fromMillisecondsSinceEpoch(
              prefs.getInt('ff_lastDailyStepSync')!)
          : null;
    });
    _safeInit(() {
      _lastHRSync = prefs.containsKey('ff_lastHRSync')
          ? DateTime.fromMillisecondsSinceEpoch(prefs.getInt('ff_lastHRSync')!)
          : null;
    });
    _safeInit(() {
      _lastSleepSync = prefs.containsKey('ff_lastSleepSync')
          ? DateTime.fromMillisecondsSinceEpoch(
              prefs.getInt('ff_lastSleepSync')!)
          : null;
    });
  }

  void update(VoidCallback callback) {
    callback();
    notifyListeners();
  }

  late SharedPreferences prefs;

  List<DocumentReference> _cart = [];
  List<DocumentReference> get cart => _cart;
  set cart(List<DocumentReference> value) {
    _cart = value;
    prefs.setStringList('ff_cart', value.map((x) => x.path).toList());
  }

  void addToCart(DocumentReference value) {
    cart.add(value);
    prefs.setStringList('ff_cart', _cart.map((x) => x.path).toList());
  }

  void removeFromCart(DocumentReference value) {
    cart.remove(value);
    prefs.setStringList('ff_cart', _cart.map((x) => x.path).toList());
  }

  void removeAtIndexFromCart(int index) {
    cart.removeAt(index);
    prefs.setStringList('ff_cart', _cart.map((x) => x.path).toList());
  }

  void updateCartAtIndex(
    int index,
    DocumentReference Function(DocumentReference) updateFn,
  ) {
    cart[index] = updateFn(_cart[index]);
    prefs.setStringList('ff_cart', _cart.map((x) => x.path).toList());
  }

  void insertAtIndexInCart(int index, DocumentReference value) {
    cart.insert(index, value);
    prefs.setStringList('ff_cart', _cart.map((x) => x.path).toList());
  }

  List<DocumentReference> _recentProducts = [];
  List<DocumentReference> get recentProducts => _recentProducts;
  set recentProducts(List<DocumentReference> value) {
    _recentProducts = value;
    prefs.setStringList('ff_recentProducts', value.map((x) => x.path).toList());
  }

  void addToRecentProducts(DocumentReference value) {
    recentProducts.add(value);
    prefs.setStringList(
        'ff_recentProducts', _recentProducts.map((x) => x.path).toList());
  }

  void removeFromRecentProducts(DocumentReference value) {
    recentProducts.remove(value);
    prefs.setStringList(
        'ff_recentProducts', _recentProducts.map((x) => x.path).toList());
  }

  void removeAtIndexFromRecentProducts(int index) {
    recentProducts.removeAt(index);
    prefs.setStringList(
        'ff_recentProducts', _recentProducts.map((x) => x.path).toList());
  }

  void updateRecentProductsAtIndex(
    int index,
    DocumentReference Function(DocumentReference) updateFn,
  ) {
    recentProducts[index] = updateFn(_recentProducts[index]);
    prefs.setStringList(
        'ff_recentProducts', _recentProducts.map((x) => x.path).toList());
  }

  void insertAtIndexInRecentProducts(int index, DocumentReference value) {
    recentProducts.insert(index, value);
    prefs.setStringList(
        'ff_recentProducts', _recentProducts.map((x) => x.path).toList());
  }

  int totalQuotes = 0;

  int randomQuoteID = 0;

  String currPage = 'Home';

  int currPageIndex = 0;

  DateTime? _homePageLastLoaded =
      DateTime.fromMillisecondsSinceEpoch(1745856180000);
  DateTime? get homePageLastLoaded => _homePageLastLoaded;
  set homePageLastLoaded(DateTime? value) {
    _homePageLastLoaded = value;
    value != null
        ? prefs.setInt('ff_homePageLastLoaded', value.millisecondsSinceEpoch)
        : prefs.remove('ff_homePageLastLoaded');
  }

  int quoteRefreshCount = 0;

  bool _darkModePreferred = true;
  bool get darkModePreferred => _darkModePreferred;
  set darkModePreferred(bool value) {
    _darkModePreferred = value;
    prefs.setBool('ff_darkModePreferred', value);
  }

  List<CheckoutItemStruct> checkoutItems = [];

  void addToCheckoutItems(CheckoutItemStruct value) {
    checkoutItems.add(value);
  }

  void removeFromCheckoutItems(CheckoutItemStruct value) {
    checkoutItems.remove(value);
  }

  void removeAtIndexFromCheckoutItems(int index) {
    checkoutItems.removeAt(index);
  }

  void updateCheckoutItemsAtIndex(
    int index,
    CheckoutItemStruct Function(CheckoutItemStruct) updateFn,
  ) {
    checkoutItems[index] = updateFn(checkoutItems[index]);
  }

  void insertAtIndexInCheckoutItems(int index, CheckoutItemStruct value) {
    checkoutItems.insert(index, value);
  }

  String _subscriptionCancelledAt = '';
  String get subscriptionCancelledAt => _subscriptionCancelledAt;
  set subscriptionCancelledAt(String value) {
    _subscriptionCancelledAt = value;
    prefs.setString('ff_subscriptionCancelledAt', value);
  }

  List<Role> memberRolesArray = [Role.member, Role.coach, Role.admin];

  void addToMemberRolesArray(Role value) {
    memberRolesArray.add(value);
  }

  void removeFromMemberRolesArray(Role value) {
    memberRolesArray.remove(value);
  }

  void removeAtIndexFromMemberRolesArray(int index) {
    memberRolesArray.removeAt(index);
  }

  void updateMemberRolesArrayAtIndex(
    int index,
    Role Function(Role) updateFn,
  ) {
    memberRolesArray[index] = updateFn(memberRolesArray[index]);
  }

  void insertAtIndexInMemberRolesArray(int index, Role value) {
    memberRolesArray.insert(index, value);
  }

  List<dynamic> postsFeed = [];

  void addToPostsFeed(dynamic value) {
    postsFeed.add(value);
  }

  void removeFromPostsFeed(dynamic value) {
    postsFeed.remove(value);
  }

  void removeAtIndexFromPostsFeed(int index) {
    postsFeed.removeAt(index);
  }

  void updatePostsFeedAtIndex(
    int index,
    dynamic Function(dynamic) updateFn,
  ) {
    postsFeed[index] = updateFn(postsFeed[index]);
  }

  void insertAtIndexInPostsFeed(int index, dynamic value) {
    postsFeed.insert(index, value);
  }

  bool versionOutdated = false;

  String _birthdayWish = ' ';
  String get birthdayWish => _birthdayWish;
  set birthdayWish(String value) {
    _birthdayWish = value;
    prefs.setString('ff_birthdayWish', value);
  }

  DateTime? _lastDailyStepSync;
  DateTime? get lastDailyStepSync => _lastDailyStepSync;
  set lastDailyStepSync(DateTime? value) {
    _lastDailyStepSync = value;
    if (value != null) {
      prefs.setInt('ff_lastDailyStepSync', value.millisecondsSinceEpoch);
    } else {
      prefs.remove('ff_lastDailyStepSync');
    }
  }

  DateTime? _lastHRSync;
  DateTime? get lastHRSync => _lastHRSync;
  set lastHRSync(DateTime? value) {
    _lastHRSync = value;
    if (value != null) {
      prefs.setInt('ff_lastHRSync', value.millisecondsSinceEpoch);
    } else {
      prefs.remove('ff_lastHRSync');
    }
  }

  DateTime? _lastSleepSync;
  DateTime? get lastSleepSync => _lastSleepSync;
  set lastSleepSync(DateTime? value) {
    _lastSleepSync = value;
    if (value != null) {
      prefs.setInt('ff_lastSleepSync', value.millisecondsSinceEpoch);
    } else {
      prefs.remove('ff_lastSleepSync');
    }
  }

  final _quoteByIdManager = FutureRequestManager<List<QuotesRecord>>();
  Future<List<QuotesRecord>> quoteById({
    String? uniqueQueryKey,
    bool? overrideCache,
    required Future<List<QuotesRecord>> Function() requestFn,
  }) =>
      _quoteByIdManager.performRequest(
        uniqueQueryKey: uniqueQueryKey,
        overrideCache: overrideCache,
        requestFn: requestFn,
      );
  void clearQuoteByIdCache() => _quoteByIdManager.clear();
  void clearQuoteByIdCacheKey(String? uniqueKey) =>
      _quoteByIdManager.clearRequest(uniqueKey);

  final _notificationsCountManager = FutureRequestManager<int>();
  Future<int> notificationsCount({
    String? uniqueQueryKey,
    bool? overrideCache,
    required Future<int> Function() requestFn,
  }) =>
      _notificationsCountManager.performRequest(
        uniqueQueryKey: uniqueQueryKey,
        overrideCache: overrideCache,
        requestFn: requestFn,
      );
  void clearNotificationsCountCache() => _notificationsCountManager.clear();
  void clearNotificationsCountCacheKey(String? uniqueKey) =>
      _notificationsCountManager.clearRequest(uniqueKey);

  final _getGroupByTeamRefManager =
      FutureRequestManager<GroupsOfficialRecord>();
  Future<GroupsOfficialRecord> getGroupByTeamRef({
    String? uniqueQueryKey,
    bool? overrideCache,
    required Future<GroupsOfficialRecord> Function() requestFn,
  }) =>
      _getGroupByTeamRefManager.performRequest(
        uniqueQueryKey: uniqueQueryKey,
        overrideCache: overrideCache,
        requestFn: requestFn,
      );
  void clearGetGroupByTeamRefCache() => _getGroupByTeamRefManager.clear();
  void clearGetGroupByTeamRefCacheKey(String? uniqueKey) =>
      _getGroupByTeamRefManager.clearRequest(uniqueKey);

  final _allTitlesManager = FutureRequestManager<List<TitlesRecord>>();
  Future<List<TitlesRecord>> allTitles({
    String? uniqueQueryKey,
    bool? overrideCache,
    required Future<List<TitlesRecord>> Function() requestFn,
  }) =>
      _allTitlesManager.performRequest(
        uniqueQueryKey: uniqueQueryKey,
        overrideCache: overrideCache,
        requestFn: requestFn,
      );
  void clearAllTitlesCache() => _allTitlesManager.clear();
  void clearAllTitlesCacheKey(String? uniqueKey) =>
      _allTitlesManager.clearRequest(uniqueKey);

  final _reportsCountManager = FutureRequestManager<int>();
  Future<int> reportsCount({
    String? uniqueQueryKey,
    bool? overrideCache,
    required Future<int> Function() requestFn,
  }) =>
      _reportsCountManager.performRequest(
        uniqueQueryKey: uniqueQueryKey,
        overrideCache: overrideCache,
        requestFn: requestFn,
      );
  void clearReportsCountCache() => _reportsCountManager.clear();
  void clearReportsCountCacheKey(String? uniqueKey) =>
      _reportsCountManager.clearRequest(uniqueKey);

  final _feedbackCountManager = FutureRequestManager<int>();
  Future<int> feedbackCount({
    String? uniqueQueryKey,
    bool? overrideCache,
    required Future<int> Function() requestFn,
  }) =>
      _feedbackCountManager.performRequest(
        uniqueQueryKey: uniqueQueryKey,
        overrideCache: overrideCache,
        requestFn: requestFn,
      );
  void clearFeedbackCountCache() => _feedbackCountManager.clear();
  void clearFeedbackCountCacheKey(String? uniqueKey) =>
      _feedbackCountManager.clearRequest(uniqueKey);
}

void _safeInit(Function() initializeField) {
  try {
    initializeField();
  } catch (_) {}
}

