import '/actions/actions.dart' as action_blocks;
import '/backend/garmin_service.dart';
import 'package:health/health.dart';
import 'package:health_and_activity_library_nqpb8g/custom_code/actions/index.dart'
    as health_actions;
import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/announcement_item_widget.dart';
import '/components/health_permissions_bottom_sheet_widget.dart';
import '/custom_code/actions/index.dart' as actions;
import '/pages/health_report/health_report_widget.dart';
import '/pages/my_library/my_health_reports/my_health_reports_widget.dart';
import '/components/birthday_row_widget.dart';
import '/components/challenges/daily_step_leader_board_solo/daily_step_leader_board_solo_widget.dart';
import '/components/ai_studio_section_widget.dart';
import '/components/daily_quote_section_widget.dart';
import '/components/open_challenges_section_widget.dart';
import '/components/loading_skeletons/empty_container_loader/empty_container_loader_widget.dart';
import '/components/loading_skeletons/loading_skeleton_announcement/loading_skeleton_announcement_widget.dart';
import '/components/scaffold/empty_list_text/empty_list_text_widget.dart';
import '/components/scaffold/page_header_section/page_header_section_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/custom_functions.dart' as functions;
import 'package:badges/badges.dart' as badges;
import 'package:camelback_crossfit_design_system_xjikad/flutter_flow/custom_functions.dart'
    as camelback_crossfit_design_system_xjikad_functions;
import 'package:expandable/expandable.dart';
import 'package:ff_theme/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'home_page_body_model.dart';
export 'home_page_body_model.dart';

class HomePageBodyWidget extends StatefulWidget {
  const HomePageBodyWidget({super.key});

  @override
  State<HomePageBodyWidget> createState() => _HomePageBodyWidgetState();
}

class _HomePageBodyWidgetState extends State<HomePageBodyWidget>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late HomePageBodyModel _model;

  bool expandableListenerRegistered = false;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomePageBodyModel());

    // On component load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      logFirebaseEvent('HOME_BODY_HomePageBody_ON_INIT_STATE');
      if (FFAppState().currPage == 'Home') {
        // Still need to check report even if already on Home
        await _loadTodayReport();
        return;
      }

      FFAppState().currPage = 'Home';
      FFAppState().currPageIndex = FFAppConstants.homeIndex;
      await _loadTodayReport();
      safeSetState(() {});
    });

    _model.expandableExpandableController =
        ExpandableController(initialExpanded: false)
          ..addListener(() => safeSetState(() {}));

    // Listen for Garmin connection status
    final uid = currentUserUid;
    if (uid.isNotEmpty) {
      _model.garminSubscription =
          GarminService.connectionStream(uid).listen((connected) {
        if (_model.garminConnected != connected) {
          _model.garminConnected = connected;
          safeSetState(() {});
        }
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  String _formatSyncAge(DateTime? lastSync) {
    if (lastSync == null) return 'Not yet synced';
    final diff = DateTime.now().difference(lastSync);
    if (diff.inMinutes < 2) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  /// Check if a health report already exists for yesterday (the target date).
  Future<void> _loadTodayReport() async {
    final uid = currentUserUid;
    if (uid.isEmpty) {
      safeSetState(() => _model.reportLoading = false);
      return;
    }

    // The report covers yesterday's data
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final dateKey = dateTimeFormat('yyyy-MM-dd', yesterday);

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('health_reports')
          .doc(dateKey)
          .get(const GetOptions(source: Source.server));

      debugPrint('[HealthCard] uid=$uid dateKey=$dateKey exists=${doc.exists}');

      if (doc.exists) {
        final data = doc.data()!;
        _model.hasReportForToday = true;
        _model.reportStats = data['stats'] as Map<String, dynamic>?;
        _model.reportInsights = data['insights'] as Map<String, dynamic>?;
        final ts = data['generatedAt'];
        if (ts is Timestamp) {
          _model.reportGeneratedAt = ts.toDate();
        }
      } else {
        _model.hasReportForToday = false;
        _model.reportStats = null;
        _model.reportInsights = null;
        _model.reportGeneratedAt = null;
      }
    } catch (e) {
      debugPrint('[HealthCard] Error loading report: $e');
      _model.hasReportForToday = false;
    }

    _model.reportLoading = false;
    safeSetState(() {});
  }

  Future<bool?> _showSyncDialog(BuildContext context) {
    final appState = FFAppState();
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
        title: Text(
          'Sync Health Data?',
          style: FlutterFlowTheme.of(context).titleMedium,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sync your latest data from Apple Health before generating the report for the most accurate results.',
              style: FlutterFlowTheme.of(context).bodyMedium.override(
                    fontFamily:
                        FlutterFlowTheme.of(context).bodyMediumFamily,
                    color: FlutterFlowTheme.of(context).secondaryText,
                  ),
            ),
            const SizedBox(height: 16.0),
            _buildSyncRow(context, 'Steps',
                _formatSyncAge(appState.lastDailyStepSync)),
            const SizedBox(height: 8.0),
            _buildSyncRow(context, 'Sleep',
                _formatSyncAge(appState.lastSleepSync)),
            const SizedBox(height: 8.0),
            _buildSyncRow(context, 'Heart Rate',
                _formatSyncAge(appState.lastHRSync)),
            const SizedBox(height: 8.0),
            _buildSyncRow(context, 'Workouts', 'Fetched live'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Skip',
              style: TextStyle(
                color: FlutterFlowTheme.of(context).secondaryText,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: FlutterFlowTheme.of(context).primary,
              foregroundColor: FlutterFlowTheme.of(context).info,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
            ),
            child: const Text('Sync & Generate'),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncRow(BuildContext context, String label, String syncAge) {
    final isNever = syncAge == 'Never synced';
    return Row(
      children: [
        Icon(
          isNever ? Icons.warning_amber_rounded : Icons.check_circle_outline,
          size: 16,
          color: isNever
              ? FlutterFlowTheme.of(context).warning
              : FlutterFlowTheme.of(context).success,
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: FlutterFlowTheme.of(context).bodySmall.override(
                fontFamily: FlutterFlowTheme.of(context).bodySmallFamily,
                fontWeight: FontWeight.w600,
              ),
        ),
        const Spacer(),
        Text(
          syncAge,
          style: FlutterFlowTheme.of(context).bodySmall.override(
                fontFamily: FlutterFlowTheme.of(context).bodySmallFamily,
                color: FlutterFlowTheme.of(context).secondaryText,
              ),
        ),
      ],
    );
  }

  Future<void> _syncHealthData(BuildContext context) async {
    final now = DateTime.now();
    final currYear = now.year.toString();
    final currMonth = now.month.toString();
    // Previous month for rolling 30-day coverage
    final prev = DateTime(now.year, now.month - 1, 1);
    final prevYear = prev.year.toString();
    final prevMonth = prev.month.toString();

    final syncStatus = ValueNotifier<String>('Requesting health permissions...');

    // Show a loading overlay while syncing
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).secondaryBackground,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  color: FlutterFlowTheme.of(context).primary,
                ),
                const SizedBox(height: 16),
                ValueListenableBuilder<String>(
                  valueListenable: syncStatus,
                  builder: (_, status, __) => Text(
                    status,
                    style: FlutterFlowTheme.of(context).bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // 1. Request HealthKit/Google Fit permissions for all data types
      // Must be sequential — Health Connect only allows one permission dialog at a time
      await health_actions.testStepConnection();
      await health_actions.testSleepConnection();
      await health_actions.testHeartRateConnection();

      // Request workout/calorie permissions for health report
      try {
        await Health().requestAuthorization([
          HealthDataType.WORKOUT,
          HealthDataType.ACTIVE_ENERGY_BURNED,
        ]);
      } catch (_) {}

      // 2. Sync sequentially — each function internally calls requestAuthorization
      //    and Health Connect only allows one permission dialog at a time
      syncStatus.value = 'Syncing steps...';
      await action_blocks.syncDailyStepsForMonth(context,
          year: currYear, month: currMonth);
      await action_blocks.syncDailyStepsForMonth(context,
          year: prevYear, month: prevMonth);
      syncStatus.value = 'Syncing sleep...';
      await action_blocks.syncSleepForMonth(context,
          year: currYear, month: currMonth);
      await action_blocks.syncSleepForMonth(context,
          year: prevYear, month: prevMonth);
      syncStatus.value = 'Syncing heart rate...';
      await action_blocks.syncHeartRateForMonth(context,
          year: currYear, month: currMonth);
      await action_blocks.syncHeartRateForMonth(context,
          year: prevYear, month: prevMonth);
    } catch (_) {
      // Non-fatal — proceed to report even if sync fails
    }

    syncStatus.dispose();

    if (context.mounted) {
      Navigator.of(context).pop(); // dismiss loading overlay
    }
  }

  /// Navigate to health report — full permission → sync → report flow.
  /// HealthKit permissions are requested individually by getWorkoutSummary()
  /// and the sync step (testStepConnection/testSleepConnection/testHeartRateConnection).
  Future<void> _launchReportFlow() async {
    debugPrint('[AiStudio] _launchReportFlow() called');
    if (!mounted) return;

    // Show permissions bottom sheet first — no HealthKit calls yet.
    final result = await showModalBottomSheet<bool>(
      isScrollControlled: true,
      backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
      useSafeArea: true,
      context: context,
      builder: (context) => Padding(
        padding: MediaQuery.viewInsetsOf(context),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.85,
          child: const HealthPermissionsBottomSheetWidget(
            showContinueButton: true,
          ),
        ),
      ),
    );
    if (result == true && mounted) {
      final shouldSync = await _showSyncDialog(context);
      if (shouldSync == true && mounted) {
        await _syncHealthData(context);
      }
      if (mounted) {
        // Fetch workouts after sync — HealthKit is warmed up at this point.
        final workouts = await actions.getWorkoutSummary();
        if (!mounted) return;
        final reportGenerated = await context.pushNamed<bool>(
          'HealthReport',
          extra: <String, dynamic>{'workouts': workouts},
        );
        // Refresh card when returning from report
        if (reportGenerated == true) {
          await _loadTodayReport();
        }
      }
    }
  }

  /// Summary-only card — shown above AI Studio when a report exists.
  /// Tapping navigates to view the full report.
  Widget _buildReportSummaryCard() {
    final theme = FlutterFlowTheme.of(context);
    final stats = _model.reportStats;
    final insights = _model.reportInsights;
    final summary = insights?['summary'] as String?;

    final stepsData = stats?['steps'] as Map<String, dynamic>?;
    final sleepData = stats?['sleep'] as Map<String, dynamic>?;
    final hrData = stats?['heartRate'] as Map<String, dynamic>?;
    final workoutsData = stats?['workouts'] as Map<String, dynamic>?;

    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final dateLabel = dateTimeFormat('EEEE, MMMM d', yesterday);
    final generatedLabel = _model.reportGeneratedAt != null
        ? 'Generated ${_formatSyncAge(_model.reportGeneratedAt)}'
        : null;

    return Material(
      color: Colors.transparent,
      elevation: 0.0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.0),
        onTap: () async {
          final result = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => HealthReportWidget(
                initialStats: _model.reportStats,
                initialInsights: _model.reportInsights,
                canRegenerate: true,
              ),
            ),
          );
          // Re-fetch if user regenerated (result == true)
          if (mounted && result == true) await _loadTodayReport();
        },
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.primaryBackground,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
                color: theme.alternate),
          ),
          child: Padding(
            padding:
                const EdgeInsetsDirectional.fromSTEB(16.0, 14.0, 16.0, 14.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      width: 32.0,
                      height: 32.0,
                      decoration: BoxDecoration(
                        color: theme.dataHeartRate.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Icon(Icons.monitor_heart_outlined,
                          color: theme.dataHeartRate, size: 18.0),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Health Report',
                            style: theme.bodyMedium.override(
                              font: GoogleFonts.albertSans(
                                fontWeight: FontWeight.w700,
                                fontStyle: theme.bodyMedium.fontStyle,
                              ),
                              letterSpacing: 0.0,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            dateLabel,
                            style: theme.labelSmall.override(
                              fontFamily: theme.labelSmallFamily,
                              color: theme.secondaryText,
                              fontSize: 11.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (generatedLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          generatedLabel,
                          style: theme.labelSmall.override(
                            fontFamily: theme.labelSmallFamily,
                            color: theme.primary,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    Icon(Icons.chevron_right,
                        size: 20, color: theme.secondaryText),
                  ],
                ),

                // AI Summary
                if (summary != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    summary,
                    style: theme.bodySmall.override(
                      fontFamily: theme.bodySmallFamily,
                      color: theme.secondaryText,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                // Quick stats row
                if (stepsData != null ||
                    sleepData != null ||
                    hrData != null ||
                    workoutsData != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (stepsData != null)
                        _buildMiniStat(
                          Icons.directions_walk,
                          theme.dataSteps,
                          _formatCompactNumber(
                              stepsData['yesterday'] as num? ?? 0),
                          'steps',
                        ),
                      if (sleepData != null)
                        _buildMiniStat(
                          Icons.bedtime,
                          theme.dataSleep,
                          _formatMinutesCompact(
                              (sleepData['lastNight']
                                      as Map<String, dynamic>?)?['total']
                                  as num? ??
                                  0),
                          'sleep',
                        ),
                      if (hrData != null)
                        _buildMiniStat(
                          Icons.favorite,
                          theme.dataHeartRate,
                          '${((hrData['latest'] as Map<String, dynamic>?)?['resting'] as num? ?? 0).round()}',
                          'resting',
                        ),
                      if (workoutsData != null &&
                          (workoutsData['yesterday'] as num? ?? 0) > 0)
                        _buildMiniStat(
                          Icons.local_fire_department,
                          theme.dataWorkout,
                          _formatCompactNumber(
                              workoutsData['yesterday'] as num? ?? 0),
                          'calories',
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Auth0 security branding section with header + card.
  Widget _buildAuth0SecurityBanner() {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(0.0, 16.0, 0.0, 0.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Secure your Health',
                  style: theme.titleSmall.override(
                    font: GoogleFonts.albertSans(
                      fontWeight: FontWeight.w700,
                      fontStyle: theme.titleSmall.fontStyle,
                    ),
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                GestureDetector(
                  onTap: () => context.pushNamed(
                    MyHealthReportsWidget.routeName,
                  ),
                  child: Text(
                    'View All',
                    style: theme.labelSmall.override(
                      fontFamily: theme.labelSmallFamily,
                      color: theme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.primaryBackground,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: theme.alternate,
              ),
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
              child: Row(
                children: [
                  // Shield icon
                  Container(
                    width: 32.0,
                    height: 32.0,
                    decoration: BoxDecoration(
                      color: theme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                    child: Icon(
                      Icons.verified_user_outlined,
                      color: theme.primary,
                      size: 18.0,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  // Text content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Secured by Auth0 for AI Agents',
                          style: theme.labelMedium.override(
                            font: GoogleFonts.albertSans(
                              fontWeight: FontWeight.w700,
                              fontStyle: theme.labelMedium.fontStyle,
                            ),
                            color: theme.primaryText,
                            letterSpacing: 0.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, Color color, String value, String label) {
    final theme = FlutterFlowTheme.of(context);
    return Expanded(
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: theme.labelMedium.override(
                  fontFamily: theme.labelMediumFamily,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                label,
                style: theme.labelSmall.override(
                  fontFamily: theme.labelSmallFamily,
                  color: theme.secondaryText,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatCompactNumber(num value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}k';
    }
    return value.toStringAsFixed(0);
  }

  String _formatMinutesCompact(num minutes) {
    final h = minutes ~/ 60;
    final m = (minutes % 60).round();
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    context.watch<FFAppState>();

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          Container(
            constraints: const BoxConstraints(
              maxWidth: 1000.0,
            ),
            decoration: const BoxDecoration(),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Padding(
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(16.0, 16.0, 16.0, 16.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding:
                            const EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 12.0),
                        child: AuthUserStreamWidget(
                          builder: (context) => wrapWithModel(
                            model: _model.pageHeaderSectionModel,
                            updateCallback: () => safeSetState(() {}),
                            child: PageHeaderSectionWidget(
                              text1: valueOrDefault<String>(
                                camelback_crossfit_design_system_xjikad_functions
                                    .timeOfDayGreeting(),
                                'Welcome back,',
                              ),
                              text2: currentUserDisplayName,
                            ),
                          ),
                        ),
                      ),
                      wrapWithModel(
                        model: _model.dailyQuoteSectionModel,
                        updateCallback: () => safeSetState(() {}),
                        child: const DailyQuoteSectionWidget(),
                      ),
                      // Announcements section
                      FutureBuilder<List<AnnouncementsRecord>>(
                        future: queryAnnouncementsRecordOnce(
                          queryBuilder: (announcementsRecord) =>
                              announcementsRecord
                                  .where(
                                    'dateExpired',
                                    isGreaterThan: getCurrentTimestamp,
                                  )
                                  .orderBy('dateExpired'),
                        ),
                        builder: (context, snapshot) {
                          // Customize what your widget looks like when it's loading.
                          if (!snapshot.hasData) {
                            return const SizedBox(
                              height: 0.0,
                              child: LoadingSkeletonAnnouncementWidget(),
                            );
                          }
                          List<AnnouncementsRecord>
                              containerAnnouncementsRecordList = snapshot.data!;

                          return Container(
                            decoration: const BoxDecoration(),
                            child: Visibility(
                              visible:
                                  containerAnnouncementsRecordList.isNotEmpty,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.fromSTEB(
                                    0.0, 0.0, 0.0, 16.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.max,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Builder(builder: (_) {
                                      if (!expandableListenerRegistered) {
                                        expandableListenerRegistered = true;
                                        _model.expandableExpandableController!
                                            .addListener(
                                          () async {
                                            logFirebaseEvent(
                                                'HOME_BODY_Expandable_0i3fxkr6_ON_TOGGLE');
                                            for (int loop1Index = 0;
                                                loop1Index <
                                                    containerAnnouncementsRecordList
                                                        .length;
                                                loop1Index++) {
                                              final currentLoop1Item =
                                                  containerAnnouncementsRecordList[
                                                      loop1Index];
                                              if (!((currentLoop1Item
                                                      .viewedBy.isNotEmpty) &&
                                                  currentLoop1Item.viewedBy
                                                      .contains(
                                                          currentUserReference))) {
                                                await currentLoop1Item.reference
                                                    .update({
                                                  ...mapToFirestore(
                                                    {
                                                      'viewedBy': FieldValue
                                                          .arrayUnion([
                                                        currentUserReference
                                                      ]),
                                                    },
                                                  ),
                                                });
                                              }
                                            }
                                          },
                                        );
                                      }
                                      return Container(
                                        width: double.infinity,
                                        color: const Color(0x00000000),
                                        child: ExpandableNotifier(
                                          controller: _model
                                              .expandableExpandableController!,
                                          child: ExpandablePanel(
                                            header: Row(
                                              mainAxisSize: MainAxisSize.max,
                                              children: [
                                                badges.Badge(
                                                  badgeContent: Text(
                                                    containerAnnouncementsRecordList
                                                        .where((e) =>
                                                            !e.hasViewedBy() ||
                                                            !e.viewedBy.contains(
                                                                currentUserReference))
                                                        .toList()
                                                        .length
                                                        .toString(),
                                                    style: FlutterFlowTheme.of(
                                                            context)
                                                        .titleSmall
                                                        .override(
                                                          font: GoogleFonts
                                                              .montserrat(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .titleSmall
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .titleSmall
                                                                    .fontStyle,
                                                          ),
                                                          color: FlutterFlowTheme.of(context).allWhite,
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .titleSmall
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .titleSmall
                                                                  .fontStyle,
                                                        ),
                                                  ),
                                                  showBadge: containerAnnouncementsRecordList
                                                      .where((e) =>
                                                          !e.hasViewedBy() ||
                                                          !e.viewedBy.contains(
                                                              currentUserReference))
                                                      .toList()
                                                      .isNotEmpty,
                                                  shape:
                                                      badges.BadgeShape.circle,
                                                  badgeColor:
                                                      FlutterFlowTheme.of(
                                                              context)
                                                          .primary,
                                                  elevation: 4.0,
                                                  padding: const EdgeInsetsDirectional
                                                      .fromSTEB(
                                                          8.0, 8.0, 8.0, 8.0),
                                                  position: badges.BadgePosition
                                                      .topEnd(),
                                                  animationType: badges
                                                      .BadgeAnimationType.scale,
                                                  toAnimate: true,
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsetsDirectional
                                                            .fromSTEB(0.0, 8.0,
                                                                16.0, 0.0),
                                                    child: Text(
                                                      'Announcements',
                                                      style:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .titleSmall
                                                              .override(
                                                                font: GoogleFonts
                                                                    .montserrat(
                                                                  fontWeight: FlutterFlowTheme.of(
                                                                          context)
                                                                      .titleSmall
                                                                      .fontWeight,
                                                                  fontStyle: FlutterFlowTheme.of(
                                                                          context)
                                                                      .titleSmall
                                                                      .fontStyle,
                                                                ),
                                                                color: FlutterFlowTheme.of(
                                                                        context)
                                                                    .primaryText,
                                                                letterSpacing:
                                                                    0.0,
                                                                fontWeight: FlutterFlowTheme.of(
                                                                        context)
                                                                    .titleSmall
                                                                    .fontWeight,
                                                                fontStyle: FlutterFlowTheme.of(
                                                                        context)
                                                                    .titleSmall
                                                                    .fontStyle,
                                                              ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            collapsed: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  containerAnnouncementsRecordList
                                                      .firstOrNull!.text
                                                      .maybeHandleOverflow(
                                                    maxChars: 110,
                                                    replacement: '…',
                                                  ),
                                                  maxLines: 2,
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts
                                                            .openSans(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                                Text(
                                                  'Show more (${containerAnnouncementsRecordList.length.toString()})',
                                                  style: FlutterFlowTheme.of(
                                                          context)
                                                      .bodyMedium
                                                      .override(
                                                        font: GoogleFonts
                                                            .openSans(
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .bodyMedium
                                                                  .fontStyle,
                                                        ),
                                                        color:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .primary,
                                                        letterSpacing: 0.0,
                                                        fontWeight:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontWeight,
                                                        fontStyle:
                                                            FlutterFlowTheme.of(
                                                                    context)
                                                                .bodyMedium
                                                                .fontStyle,
                                                      ),
                                                ),
                                              ],
                                            ),
                                            expanded: Padding(
                                              padding: const EdgeInsetsDirectional
                                                  .fromSTEB(0.0, 8.0, 0.0, 0.0),
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8.0),
                                                ),
                                                child: Builder(
                                                  builder: (context) {
                                                    final announcements =
                                                        containerAnnouncementsRecordList
                                                            .toList();
                                                    if (announcements.isEmpty) {
                                                      return const Center(
                                                        child:
                                                            EmptyListTextWidget(
                                                          text:
                                                              'There are currently no announcements',
                                                        ),
                                                      );
                                                    }

                                                    return ListView.separated(
                                                      padding: EdgeInsets.zero,
                                                      primary: false,
                                                      shrinkWrap: true,
                                                      scrollDirection:
                                                          Axis.vertical,
                                                      itemCount:
                                                          announcements.length,
                                                      separatorBuilder: (_,
                                                              __) =>
                                                          const SizedBox(height: 8.0),
                                                      itemBuilder: (context,
                                                          announcementsIndex) {
                                                        final announcementsItem =
                                                            announcements[
                                                                announcementsIndex];
                                                        return wrapWithModel(
                                                          model: _model
                                                              .announcementItemModels1
                                                              .getModel(
                                                            announcementsItem
                                                                .reference.id,
                                                            announcementsIndex,
                                                          ),
                                                          updateCallback: () =>
                                                              safeSetState(
                                                                  () {}),
                                                          child:
                                                              AnnouncementItemWidget(
                                                            key: Key(
                                                              'Key1j1_${announcementsItem.reference.id}',
                                                            ),
                                                            announcement:
                                                                announcementsItem,
                                                          ),
                                                        );
                                                      },
                                                    );
                                                  },
                                                ),
                                              ),
                                            ),
                                            theme: ExpandableThemeData(
                                              tapHeaderToExpand: true,
                                              tapBodyToExpand: true,
                                              tapBodyToCollapse: true,
                                              headerAlignment:
                                                  ExpandablePanelHeaderAlignment
                                                      .center,
                                              hasIcon: true,
                                              iconColor:
                                                  FlutterFlowTheme.of(context)
                                                      .primaryText,
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                    if (false)
                                      Row(
                                        mainAxisSize: MainAxisSize.max,
                                        children: [
                                          badges.Badge(
                                            badgeContent: Text(
                                              containerAnnouncementsRecordList
                                                  .length
                                                  .toString(),
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .titleSmall
                                                  .override(
                                                    font:
                                                        GoogleFonts.albertSans(
                                                      fontWeight:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .titleSmall
                                                              .fontWeight,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .titleSmall
                                                              .fontStyle,
                                                    ),
                                                    color: FlutterFlowTheme.of(context).allWhite,
                                                    letterSpacing: 0.0,
                                                    fontWeight:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .titleSmall
                                                            .fontWeight,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .titleSmall
                                                            .fontStyle,
                                                  ),
                                            ),
                                            showBadge:
                                                containerAnnouncementsRecordList
                                                    .isNotEmpty,
                                            shape: badges.BadgeShape.circle,
                                            badgeColor:
                                                FlutterFlowTheme.of(context)
                                                    .primary,
                                            elevation: 4.0,
                                            padding:
                                                const EdgeInsetsDirectional.fromSTEB(
                                                    8.0, 8.0, 8.0, 8.0),
                                            position:
                                                badges.BadgePosition.topEnd(),
                                            animationType:
                                                badges.BadgeAnimationType.scale,
                                            toAnimate: true,
                                            child: Padding(
                                              padding: const EdgeInsetsDirectional
                                                  .fromSTEB(
                                                      0.0, 8.0, 16.0, 0.0),
                                              child: Text(
                                                'Announcements',
                                                style:
                                                    FlutterFlowTheme.of(context)
                                                        .titleSmall
                                                        .override(
                                                          font: GoogleFonts
                                                              .montserrat(
                                                            fontWeight:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .titleSmall
                                                                    .fontWeight,
                                                            fontStyle:
                                                                FlutterFlowTheme.of(
                                                                        context)
                                                                    .titleSmall
                                                                    .fontStyle,
                                                          ),
                                                          color: FlutterFlowTheme
                                                                  .of(context)
                                                              .primaryText,
                                                          letterSpacing: 0.0,
                                                          fontWeight:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .titleSmall
                                                                  .fontWeight,
                                                          fontStyle:
                                                              FlutterFlowTheme.of(
                                                                      context)
                                                                  .titleSmall
                                                                  .fontStyle,
                                                        ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    if (false)
                                      Padding(
                                        padding: const EdgeInsetsDirectional.fromSTEB(
                                            0.0, 8.0, 0.0, 0.0),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(8.0),
                                          ),
                                          child: Builder(
                                            builder: (context) {
                                              final announcements =
                                                  containerAnnouncementsRecordList
                                                      .toList();
                                              if (announcements.isEmpty) {
                                                return const Center(
                                                  child: EmptyListTextWidget(
                                                    text:
                                                        'There are currently no announcements',
                                                  ),
                                                );
                                              }

                                              return ListView.separated(
                                                padding: EdgeInsets.zero,
                                                primary: false,
                                                shrinkWrap: true,
                                                scrollDirection: Axis.vertical,
                                                itemCount: announcements.length,
                                                separatorBuilder: (_, __) =>
                                                    const SizedBox(height: 8.0),
                                                itemBuilder: (context,
                                                    announcementsIndex) {
                                                  final announcementsItem =
                                                      announcements[
                                                          announcementsIndex];
                                                  return wrapWithModel(
                                                    model: _model
                                                        .announcementItemModels2
                                                        .getModel(
                                                      announcementsItem
                                                          .reference.id,
                                                      announcementsIndex,
                                                    ),
                                                    updateCallback: () =>
                                                        safeSetState(() {}),
                                                    child:
                                                        AnnouncementItemWidget(
                                                      key: Key(
                                                        'Keyi6k_${announcementsItem.reference.id}',
                                                      ),
                                                      announcement:
                                                          announcementsItem,
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                  ].divide(const SizedBox(height: 8.0)),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      // Auth0 for AI — security branding strip
                      _buildAuth0SecurityBanner(),
                      // Health Report Summary Card — only visible when report exists
                      if (_model.hasReportForToday && !_model.reportLoading)
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                              0.0, 12.0, 0.0, 0.0),
                          child: _buildReportSummaryCard(),
                        ),
                      // AI Studio Section — Health Report + WOD side by side
                      wrapWithModel(
                        model: _model.aiStudioSectionModel,
                        updateCallback: () => safeSetState(() {}),
                        child: AiStudioSectionWidget(
                          hasReportForToday: _model.hasReportForToday,
                          reportLoading: _model.reportLoading,
                          onHealthReportTap: () async {
                            debugPrint('[AiStudio] Health report tapped, hasReport=${_model.hasReportForToday}');
                            if (_model.hasReportForToday) {
                              // Report already exists — view it with saved data
                              final result = await Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => HealthReportWidget(
                                    initialStats: _model.reportStats,
                                    initialInsights: _model.reportInsights,
                                    canRegenerate: true,
                                  ),
                                ),
                              );
                              // Re-fetch if user regenerated
                              if (mounted && result == true) await _loadTodayReport();
                            } else {
                              await _launchReportFlow();
                            }
                          },
                        ),
                      ),
                      // Open Challenges Section — registration callouts
                      wrapWithModel(
                        model: _model.openChallengesSectionModel,
                        updateCallback: () => safeSetState(() {}),
                        child: const OpenChallengesSectionWidget(),
                      ),
                      Divider(
                        thickness: 2.0,
                        color: FlutterFlowTheme.of(context).alternate,
                      ),
                    ],
                  ),
                ),
                wrapWithModel(
                  model: _model.dailyStepLeaderBoardSoloModel,
                  updateCallback: () => safeSetState(() {}),
                  child: const DailyStepLeaderBoardSoloWidget(),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(0.0, 24.0, 0.0, 12.0),
                  child: FutureBuilder<List<UsersRecord>>(
                    future: queryUsersRecordOnce(
                      queryBuilder: (usersRecord) => usersRecord
                          .where(
                            'birth_month',
                            isEqualTo: functions
                                .getMonthFromTimestamp(getCurrentTimestamp),
                          )
                          .where(
                            'birth_day',
                            isEqualTo: functions
                                .getDayFromTimestamp(getCurrentTimestamp),
                          )
                          .whereIn(
                              'role',
                              FFAppState()
                                  .memberRolesArray
                                  .map((e) => e.serialize())
                                  .toList()),
                    ),
                    builder: (context, snapshot) {
                      // Customize what your widget looks like when it's loading.
                      if (!snapshot.hasData) {
                        return const EmptyContainerLoaderWidget();
                      }
                      List<UsersRecord> containerUsersRecordList =
                          snapshot.data!;

                      return Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(),
                        alignment: const AlignmentDirectional(0.0, 0.0),
                        child: Visibility(
                          visible: containerUsersRecordList.isNotEmpty,
                          child: Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                                0.0, 6.0, 0.0, 0.0),
                            child: wrapWithModel(
                              model: _model.birthdayRowModel,
                              updateCallback: () => safeSetState(() {}),
                              child: BirthdayRowWidget(
                                birthdayUsers: containerUsersRecordList,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Garmin integration section
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                12.0, 12.0, 12.0, 0.0),
            child: InkWell(
              splashColor: Colors.transparent,
              focusColor: Colors.transparent,
              hoverColor: Colors.transparent,
              highlightColor: Colors.transparent,
              onTap: () async {
                if (_model.garminConnected) {
                  context.pushNamed('AiWorkoutGeneration');
                } else {
                  context.pushNamed('SettingsPage');
                }
              },
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      FlutterFlowTheme.of(context).gradientBGColor1,
                      FlutterFlowTheme.of(context).gradientBGColor2,
                    ],
                    stops: const [0.0, 1.0],
                    begin: const AlignmentDirectional(-1.0, -0.5),
                    end: const AlignmentDirectional(1.0, 0.5),
                  ),
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(
                    color: FlutterFlowTheme.of(context).alternate,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Container(
                        width: 44.0,
                        height: 44.0,
                        decoration: BoxDecoration(
                          color: FlutterFlowTheme.of(context)
                              .primaryBackground
                              .withAlpha(50),
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        child: Icon(
                          Icons.watch,
                          color: FlutterFlowTheme.of(context).primaryText,
                          size: 24.0,
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                              12.0, 0.0, 0.0, 0.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _model.garminConnected
                                    ? 'Token Vault in Action'
                                    : 'Connect Your Garmin',
                                style: FlutterFlowTheme.of(context)
                                    .titleSmall
                                    .override(
                                      font: GoogleFonts.albertSans(
                                        fontWeight:
                                            FlutterFlowTheme.of(context)
                                                .titleSmall
                                                .fontWeight,
                                        fontStyle:
                                            FlutterFlowTheme.of(context)
                                                .titleSmall
                                                .fontStyle,
                                      ),
                                      letterSpacing: 0.0,
                                    ),
                              ),
                              const SizedBox(height: 4.0),
                              Text(
                                _model.garminConnected
                                    ? 'Generate an AI workout and securely push it to your Garmin watch via Auth0 Token Vault.'
                                    : 'Connect your Garmin and see Auth0 Token Vault securely push AI workouts to your watch.',
                                style: FlutterFlowTheme.of(context)
                                    .bodySmall
                                    .override(
                                      font: GoogleFonts.inter(
                                        fontWeight:
                                            FlutterFlowTheme.of(context)
                                                .bodySmall
                                                .fontWeight,
                                        fontStyle:
                                            FlutterFlowTheme.of(context)
                                                .bodySmall
                                                .fontStyle,
                                      ),
                                      color: FlutterFlowTheme.of(context)
                                          .secondaryText,
                                      letterSpacing: 0.0,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        color: FlutterFlowTheme.of(context).secondaryText,
                        size: 16.0,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ].addToEnd(const SizedBox(height: 24.0)),
      ),
    );
  }
}
