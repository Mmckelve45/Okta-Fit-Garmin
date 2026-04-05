import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart' show SetOptions;
import 'package:ff_theme/flutter_flow/flutter_flow_theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:health/health.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '/actions/actions.dart' as action_blocks;
import '/auth/auth0_service.dart';
import '/auth/firebase_auth/auth_util.dart';
import '/components/health_permissions_bottom_sheet_widget.dart';
import '/custom_code/actions/index.dart' as actions;
import '/flutter_flow/flutter_flow_util.dart';
import 'package:health_and_activity_library_nqpb8g/custom_code/actions/index.dart'
    as health_actions;
import 'health_report_model.dart';
export 'health_report_model.dart';

class HealthReportWidget extends StatefulWidget {
  const HealthReportWidget({
    super.key,
    this.workouts,
    this.initialStats,
    this.initialInsights,
    this.canRegenerate = false,
  });

  static String routeName = 'HealthReport';
  static String routePath = '/healthReport';

  final List<Map<String, dynamic>>? workouts;

  /// Pre-loaded report data — when provided, skips generation and renders directly.
  final Map<String, dynamic>? initialStats;
  final Map<String, dynamic>? initialInsights;

  /// Whether the regenerate button should be shown (only for today's report).
  final bool canRegenerate;

  @override
  State<HealthReportWidget> createState() => _HealthReportWidgetState();
}

class _HealthReportWidgetState extends State<HealthReportWidget> {
  late HealthReportModel _model;
  http.Client? _httpClient;

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HealthReportModel());

    if (widget.initialStats != null) {
      // View-only mode — render the saved report without generating
      _model.stats = widget.initialStats;
      _model.insights = widget.initialInsights;
      _model.reportReady = true;
      _model.isStreaming = false;
    } else {
      SchedulerBinding.instance.addPostFrameCallback((_) async {
        await _startReportStream();
      });
    }
  }

  @override
  void dispose() {
    _model.maybeDispose();
    _httpClient?.close();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Health data sync (for regenerate)
  // ---------------------------------------------------------------------------

  Future<void> _syncHealthDataForRegenerate() async {
    final now = DateTime.now();
    final currYear = now.year.toString();
    final currMonth = now.month.toString();
    final prev = DateTime(now.year, now.month - 1, 1);
    final prevYear = prev.year.toString();
    final prevMonth = prev.month.toString();

    final syncStatus = ValueNotifier<String>('Requesting health permissions...');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: Center(
          child: Material(
            color: Colors.transparent,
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
      ),
    );

    try {
      await health_actions.testStepConnection();
      await health_actions.testSleepConnection();
      await health_actions.testHeartRateConnection();

      // Request workout/calorie permissions for health report
      syncStatus.value = 'Requesting workout permissions...';
      try {
        await Health().requestAuthorization([
          HealthDataType.WORKOUT,
          HealthDataType.ACTIVE_ENERGY_BURNED,
        ]);
      } catch (_) {}

      // Sync sequentially — each function internally calls requestAuthorization
      // and Health Connect only allows one permission dialog at a time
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
      Navigator.of(context).pop();
    }
  }

  // ---------------------------------------------------------------------------
  // SSE streaming
  // ---------------------------------------------------------------------------

  Future<void> _startReportStream() async {
    dev.log('[HealthReport] Starting report stream', name: 'HealthReport');

    String? token;
    try {
      token = await Auth0Service.instance.accessToken;
    } catch (e) {
      dev.log('[HealthReport] Auth error: $e',
          name: 'HealthReport', level: 900);
      safeSetState(() {
        _model.errorMessage = 'Authentication error. Please log in again.';
      });
      return;
    }

    final agentApiUrl = FFDevEnvironmentValues().agentApiUrl;
    if (agentApiUrl.isEmpty) {
      safeSetState(() {
        _model.errorMessage = 'Agent API URL not configured.';
      });
      return;
    }

    safeSetState(() {
      _model.isStreaming = true;
    });

    final requestUrl = '$agentApiUrl/api/agents/generate-health-report';

    try {
      final client = http.Client();
      _httpClient = client;

      final request = http.Request('POST', Uri.parse(requestUrl));
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Content-Type'] = 'application/json';
      request.headers['Accept'] = 'text/event-stream';
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final reportDateStr = DateFormat('yyyy-MM-dd').format(yesterday);
      request.body = jsonEncode({
        'healthData': {
          'workouts': _model.workouts ?? widget.workouts ?? [],
        },
        'reportDate': reportDateStr,
      });

      final response = await client.send(request);

      if (response.statusCode != 200) {
        safeSetState(() {
          _model.errorMessage =
              'Failed to start report generation (${response.statusCode}).';
          _model.isStreaming = false;
        });
        return;
      }

      final sseStream = _parseSseStream(response.stream);
      _model.reportSub = sseStream.listen(
        (event) {
          safeSetState(() {
            _applyEvent(event);
          });
        },
        onError: (Object error) {
          dev.log('[HealthReport] Stream error: $error',
              name: 'HealthReport', level: 900);
          safeSetState(() {
            _model.errorMessage = 'Stream error: $error';
            _model.isStreaming = false;
          });
        },
        onDone: () {
          dev.log('[HealthReport] Stream done', name: 'HealthReport');
          safeSetState(() {
            _model.isStreaming = false;
            // If we got data, mark report ready even if insights failed
            if (_model.stats != null) {
              _model.reportReady = true;
            }
          });
        },
      );
    } catch (e) {
      dev.log('[HealthReport] Connection error: $e',
          name: 'HealthReport', level: 900);
      safeSetState(() {
        _model.errorMessage = 'Error connecting to report service: $e';
        _model.isStreaming = false;
      });
    }
  }

  void _applyEvent(Map<String, dynamic> event) {
    final type = event['type'] as String?;
    switch (type) {
      case 'step':
        final message = event['message'] as String? ?? '';
        final status = event['status'] as String? ?? 'info';
        dev.log('[HealthReport] Step: $message (status=$status)',
            name: 'HealthReport');
        _model.steps.add({'message': message, 'status': status});
        _model.isStreaming = true;

        if (message.contains('Approval required') ||
            message.contains('Waiting for in-app approval') ||
            message.contains('No push token \u2014 waiting for in-app approval')) {
          final parts = message.split(':');
          if (parts.isNotEmpty) {
            _model.pendingCibaDataType = parts[0].trim();
            _model.cibaApprovalVisible = true;
          }
          _model.pendingCibaAuthReqId = event['authReqId'] as String?;
          _model.pendingCibaBindingMessage =
              event['bindingMessage'] as String?;
        }
        if (message.contains('Approved \u2713') ||
            message.contains('Denied \u2014') ||
            message.contains('timed out') ||
            message.contains('Approval timed out')) {
          _model.cibaApprovalVisible = false;
          _model.pendingCibaDataType = null;
          _model.pendingCibaAuthReqId = null;
          _model.pendingCibaBindingMessage = null;
        }

      case 'data':
        dev.log('[HealthReport] Data event received', name: 'HealthReport');
        _model.stats = event['stats'] as Map<String, dynamic>?;

      case 'insights':
        dev.log('[HealthReport] Insights event received',
            name: 'HealthReport');
        _model.insights = event['insights'] as Map<String, dynamic>?;
        _model.reportReady = true;
        _model.isStreaming = false;
        _model.cibaApprovalVisible = false;
        _model.pendingCibaDataType = null;
        _model.pendingCibaAuthReqId = null;
        _model.pendingCibaBindingMessage = null;

      case 'error':
        dev.log('[HealthReport] Error event: ${event['message']}',
            name: 'HealthReport', level: 900);
        _model.errorMessage = event['message'] as String?;
        _model.isStreaming = false;
        _model.cibaApprovalVisible = false;
        _model.pendingCibaDataType = null;
        _model.pendingCibaAuthReqId = null;
        _model.pendingCibaBindingMessage = null;

      case 'ping':
        break;
    }
  }

  Stream<Map<String, dynamic>> _parseSseStream(Stream<List<int>> byteStream) {
    final controller = StreamController<Map<String, dynamic>>();
    final buffer = StringBuffer();

    byteStream.transform(utf8.decoder).listen(
      (chunk) {
        buffer.write(chunk);
        final content = buffer.toString();
        final events = content.split('\n\n');
        buffer.clear();

        for (int i = 0; i < events.length - 1; i++) {
          final eventBlock = events[i].trim();
          if (eventBlock.isEmpty) continue;

          for (final line in eventBlock.split('\n')) {
            if (line.startsWith('data: ')) {
              final data = line.substring(6).trim();
              if (data.isEmpty || data == '[DONE]') continue;
              try {
                final parsed = jsonDecode(data) as Map<String, dynamic>;
                controller.add(parsed);
              } catch (e) {
                dev.log('[HealthReport] Malformed SSE data: $data',
                    name: 'HealthReport', level: 900);
              }
            }
          }
        }

        if (events.isNotEmpty) {
          buffer.write(events.last);
        }
      },
      onDone: () => controller.close(),
      onError: controller.addError,
    );

    return controller.stream;
  }

  // ---------------------------------------------------------------------------
  // CIBA approval
  // ---------------------------------------------------------------------------

  Future<void> _approveCiba(String dataType) async {
    final path = 'users/$currentUserUid/ciba_approvals/$dataType';
    debugPrint('[CIBA] Approving: $path (uid=$currentUserUid)');
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserUid)
          .collection('ciba_approvals')
          .doc(dataType)
          .set({'status': 'approved'}, SetOptions(merge: true));
      debugPrint('[CIBA] Firestore write succeeded for $path');
    } catch (e) {
      debugPrint('[CIBA] Firestore write failed for $path: $e');
      // Don't hide the card — let user retry or wait for timeout
      return;
    }
    if (!mounted) return;
    safeSetState(() {
      _model.cibaApprovalVisible = false;
      _model.pendingCibaDataType = null;
      _model.pendingCibaAuthReqId = null;
      _model.pendingCibaBindingMessage = null;
    });
  }

  Future<void> _denyCiba(String dataType) async {
    final path = 'users/$currentUserUid/ciba_approvals/$dataType';
    debugPrint('[CIBA] Denying: $path (uid=$currentUserUid)');
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserUid)
          .collection('ciba_approvals')
          .doc(dataType)
          .set({'status': 'denied'}, SetOptions(merge: true));
      debugPrint('[CIBA] Firestore write succeeded for $path');
    } catch (e) {
      debugPrint('[CIBA] Firestore write failed for $path: $e');
      return;
    }
    if (!mounted) return;
    safeSetState(() {
      _model.cibaApprovalVisible = false;
      _model.pendingCibaDataType = null;
      _model.pendingCibaAuthReqId = null;
      _model.pendingCibaBindingMessage = null;
    });
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    context.watch<FFAppState>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Navigator.of(context).pop(_model.reportReady);
        }
      },
      child: Scaffold(
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
      appBar: AppBar(
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        title: Text(
          'Health Report',
          style: FlutterFlowTheme.of(context).headlineSmall,
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios,
            color: FlutterFlowTheme.of(context).primaryText,
          ),
          onPressed: () => Navigator.of(context).pop(_model.reportReady),
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: _model.errorMessage != null
              ? _buildErrorState()
              : SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // CIBA approval card
                      if (_model.cibaApprovalVisible &&
                          _model.pendingCibaDataType != null)
                        _buildCibaApprovalCard(_model.pendingCibaDataType!),

                      // Steps list (collapses when report is ready)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                        height: _model.reportReady ? 0 : null,
                        clipBehavior: Clip.hardEdge,
                        decoration: const BoxDecoration(),
                        child: _buildStepsList(),
                      ),

                      // Structured report
                      if (_model.reportReady) ..._buildStructuredReport(),
                    ],
                  ),
                ),
        ),
      ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Structured report sections
  // ---------------------------------------------------------------------------

  List<Widget> _buildStructuredReport() {
    final stats = _model.stats;
    final insights = _model.insights;
    if (stats == null) return [const SizedBox.shrink()];

    final deniedTypes =
        (stats['deniedTypes'] as List<dynamic>?)?.cast<String>() ?? [];

    return [
      // Date header — report covers yesterday's data
      Center(
        child: Text(
          DateFormat('EEEE, MMMM d, yyyy')
              .format(DateTime.now().subtract(const Duration(days: 1))),
          style: FlutterFlowTheme.of(context).headlineMedium,
        ),
      ),
      const SizedBox(height: 20),

      // Summary card
      if (insights?['summary'] != null)
        _buildSummaryCard(insights!['summary'] as String)
            .animate()
            .fadeIn(duration: 500.ms),
      const SizedBox(height: 16),

      // Steps section
      if (stats['steps'] != null)
        _buildStepsSection(
          stats['steps'] as Map<String, dynamic>,
          insights?['steps'] as String?,
        ).animate().fadeIn(duration: 500.ms, delay: 100.ms),
      if (stats['steps'] != null) const SizedBox(height: 16),

      // Sleep section
      if (stats['sleep'] != null)
        _buildSleepSection(
          stats['sleep'] as Map<String, dynamic>,
          insights?['sleep'] as String?,
        ).animate().fadeIn(duration: 500.ms, delay: 200.ms),
      if (stats['sleep'] != null) const SizedBox(height: 16),

      // Heart rate section
      if (stats['heartRate'] != null)
        _buildHeartRateSection(
          stats['heartRate'] as Map<String, dynamic>,
          insights?['heartRate'] as String?,
        ).animate().fadeIn(duration: 500.ms, delay: 300.ms),
      if (stats['heartRate'] != null) const SizedBox(height: 16),

      // Workouts section
      if (stats['workouts'] != null)
        _buildWorkoutsSection(
          stats['workouts'] as Map<String, dynamic>,
          insights?['workouts'] as String?,
        ).animate().fadeIn(duration: 500.ms, delay: 400.ms),
      if (stats['workouts'] != null) const SizedBox(height: 16),

      // Denied data types
      if (deniedTypes.isNotEmpty) ...[
        _buildDeniedCard(deniedTypes)
            .animate()
            .fadeIn(duration: 500.ms, delay: 500.ms),
        const SizedBox(height: 16),
      ],

      // You vs Population comparison table
      _buildComparisonTable(stats)
          .animate()
          .fadeIn(duration: 500.ms, delay: 600.ms),
      const SizedBox(height: 24),

      // Regenerate button — only show for today's report
      if (widget.canRegenerate || widget.initialStats == null)
        Center(
          child: TextButton.icon(
            onPressed: () async {
              // Confirmation dialog
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor:
                      FlutterFlowTheme.of(context).primaryBackground,
                  title: Text(
                    'Regenerate Report?',
                    style: FlutterFlowTheme.of(context).titleSmall,
                  ),
                  content: Text(
                    'Your current report will be replaced with a new one.',
                    style: FlutterFlowTheme.of(context).bodyMedium,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: Text(
                        'Cancel',
                        style: FlutterFlowTheme.of(context).bodyMedium.override(
                              fontFamily:
                                  FlutterFlowTheme.of(context).bodyMediumFamily,
                              color: FlutterFlowTheme.of(context).secondaryText,
                            ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: Text(
                        'Regenerate',
                        style: FlutterFlowTheme.of(context).bodyMedium.override(
                              fontFamily:
                                  FlutterFlowTheme.of(context).bodyMediumFamily,
                              color: FlutterFlowTheme.of(context).primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              );
              if (confirmed != true || !mounted) return;

              // Show permissions bottom sheet
              final result = await showModalBottomSheet<bool>(
                isScrollControlled: true,
                backgroundColor:
                    FlutterFlowTheme.of(context).primaryBackground,
                useSafeArea: true,
                context: context,
                builder: (ctx) => Padding(
                  padding: MediaQuery.viewInsetsOf(ctx),
                  child: SizedBox(
                    height: MediaQuery.sizeOf(ctx).height * 0.85,
                    child:
                        const HealthPermissionsBottomSheetWidget(
                      showContinueButton: true,
                    ),
                  ),
                ),
              );
              if (result != true || !mounted) return;

              // Sync health data before regenerating
              await _syncHealthDataForRegenerate();
              if (!mounted) return;

              // Fetch fresh workout data
              final freshWorkouts = await actions.getWorkoutSummary();

              // Reset and restart with fresh data
              safeSetState(() {
                _model.errorMessage = null;
                _model.steps = [];
                _model.stats = null;
                _model.insights = null;
                _model.reportReady = false;
                _model.isStreaming = false;
                _model.workouts = freshWorkouts;
              });
              await _startReportStream();
            },
            icon: Icon(
              Icons.refresh,
              size: 18,
              color: FlutterFlowTheme.of(context).secondaryText,
            ),
            label: Text(
              'Regenerate Report',
              style: FlutterFlowTheme.of(context).labelMedium.override(
                    fontFamily: FlutterFlowTheme.of(context).labelMediumFamily,
                    color: FlutterFlowTheme.of(context).secondaryText,
                  ),
            ),
          ),
        ).animate().fadeIn(duration: 500.ms, delay: 700.ms),
      const SizedBox(height: 32),
    ];
  }

  // ---------------------------------------------------------------------------
  // Summary card
  // ---------------------------------------------------------------------------

  Widget _buildSummaryCard(String summary) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.primary.withValues(alpha: 0.08),
            theme.primary.withValues(alpha: 0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, color: theme.primary, size: 20),
              const SizedBox(width: 8),
              Text('AI Summary', style: theme.titleSmall),
            ],
          ),
          const SizedBox(height: 12),
          Text(summary, style: theme.bodyMedium),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Steps section
  // ---------------------------------------------------------------------------

  Widget _buildStepsSection(Map<String, dynamic> data, String? insight) {
    final trend = (data['trend'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    final avg7d = data['avg7d'] as num? ?? 0;
    final avg30d = data['avg30d'] as num? ?? 0;
    final yesterday = data['yesterday'] as num? ?? 0;
    final dayOverDay = data['dayOverDay'] as num?;
    final daysTracked = data['daysTracked'] as num? ?? 0;

    return _buildSectionCard(
      icon: Icons.directions_walk,
      title: 'Steps',
      color: FlutterFlowTheme.of(context).dataSteps,
      insight: insight,
      metrics: [
        _MetricTile('Yesterday', _formatNumber(yesterday), _dayOverDayText(dayOverDay, yesterday)),
        _MetricTile('7-Day Avg', _formatNumber(avg7d), 'daily avg'),
        _MetricTile('30-Day Avg', _formatNumber(avg30d), 'daily avg'),
        _MetricTile('Days Tracked', '$daysTracked', null),
      ],
      chart: trend.length >= 2
          ? _buildLineChart(
              trend.map((d) => (d['value'] as num).toDouble()).toList(),
              trend.map((d) => d['date'] as String).toList(),
              FlutterFlowTheme.of(context).dataSteps,
            )
          : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Sleep section
  // ---------------------------------------------------------------------------

  Widget _buildSleepSection(Map<String, dynamic> data, String? insight) {
    final trend = (data['trend'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    final avg7d = data['avg7d'] as Map<String, dynamic>? ?? {};
    final avg30d = data['avg30d'] as Map<String, dynamic>? ?? {};
    final lastNight = data['lastNight'] as Map<String, dynamic>? ?? {};
    final dayOverDay = data['dayOverDay'] as num?;
    final daysTracked = data['daysTracked'] as num? ?? 0;

    return _buildSectionCard(
      icon: Icons.bedtime,
      title: 'Sleep',
      color: FlutterFlowTheme.of(context).dataSleep,
      insight: insight,
      metrics: [
        _MetricTile('Last Night', _formatMinutesAsHours(lastNight['total'] as num? ?? 0),
            _dayOverDayMinutes(dayOverDay, lastNight['total'] as num?)),
        _MetricTile('7-Day Avg', _formatMinutesAsHours(avg7d['total'] as num? ?? 0), 'nightly avg'),
        _MetricTile('30-Day Avg', _formatMinutesAsHours(avg30d['total'] as num? ?? 0), 'nightly avg'),
        _MetricTile('Days Tracked', '$daysTracked', null),
      ],
      chart: trend.length >= 2
          ? _buildSleepStackedChart(trend)
          : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Heart rate section
  // ---------------------------------------------------------------------------

  Widget _buildHeartRateSection(Map<String, dynamic> data, String? insight) {
    final trend = (data['trend'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    final avg7d = data['avg7d'] as Map<String, dynamic>? ?? {};
    final latest = data['latest'] as Map<String, dynamic>? ?? {};
    final dayOverDay = data['dayOverDay'] as num?;
    final daysTracked = data['daysTracked'] as num? ?? 0;

    return _buildSectionCard(
      icon: Icons.favorite,
      title: 'Heart Rate',
      color: FlutterFlowTheme.of(context).dataHeartRate,
      insight: insight,
      metrics: [
        _MetricTile('Resting', '${(latest['resting'] as num? ?? 0).round()} bpm',
            dayOverDay != null ? '${dayOverDay > 0 ? '+' : ''}${dayOverDay.round()} bpm' : null,
            lowerIsBetter: true),
        _MetricTile('Average', '${(latest['avg'] as num? ?? 0).round()} bpm', 'latest day'),
        _MetricTile('7-Day Resting', '${(avg7d['resting'] as num? ?? 0).round()} bpm', 'daily avg'),
        _MetricTile('Days Tracked', '$daysTracked', null),
      ],
      chart: trend.length >= 2
          ? _buildHrDualLineChart(trend)
          : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Workouts section
  // ---------------------------------------------------------------------------

  Widget _buildWorkoutsSection(Map<String, dynamic> data, String? insight) {
    final trend = (data['trend'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    final activeDays = data['activeDays'] as num? ?? data['totalDays'] as num? ?? 0;
    final workoutDays = data['workoutDays'] as num? ?? 0;
    final totalCalories = data['totalCalories'] as num? ?? 0;
    final avgCalPerDay = data['avgCaloriesPerDay'] as num? ?? 0;

    return _buildSectionCard(
      icon: Icons.fitness_center,
      title: 'Workouts',
      color: FlutterFlowTheme.of(context).dataWorkout,
      insight: insight,
      metrics: [
        _MetricTile('Active Days', '$activeDays', '30d'),
        _MetricTile('Workouts', '$workoutDays', 'sessions'),
        _MetricTile('Total Calories', _formatNumber(totalCalories), '30d burn'),
        _MetricTile('Avg Cal/Day', _formatNumber(avgCalPerDay), '30d avg'),
      ],
      chart: trend.length >= 2
          ? _buildBarChart(
              trend.map((d) => (d['calories'] as num).toDouble()).toList(),
              trend.map((d) => d['date'] as String).toList(),
              FlutterFlowTheme.of(context).dataWorkout,
            )
          : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Generic section card
  // ---------------------------------------------------------------------------

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required Color color,
    required String? insight,
    required List<_MetricTile> metrics,
    required Widget? chart,
  }) {
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.alternate),
        boxShadow: [
          BoxShadow(
            blurRadius: 4,
            color: FlutterFlowTheme.of(context).allBlack.withValues(alpha: 0.05),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Text(title, style: theme.titleMedium),
            ],
          ),

          // AI insight
          if (insight != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.auto_awesome, size: 14, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      insight,
                      style: theme.bodySmall.override(
                        fontFamily: theme.bodySmall.fontFamily,
                        color: theme.primaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Metrics grid
          const SizedBox(height: 16),
          _buildMetricsGrid(metrics, color),

          // Chart
          if (chart != null) ...[
            const SizedBox(height: 16),
            SizedBox(height: 160, child: chart),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(List<_MetricTile> metrics, Color color) {
    final theme = FlutterFlowTheme.of(context);
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.4,
      children: metrics.map((m) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: theme.primaryBackground,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                m.label,
                style: theme.labelSmall.override(
                  fontFamily: theme.labelSmall.fontFamily,
                  color: theme.secondaryText,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      m.value,
                      style: theme.titleSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (m.subtext != null) ...[
                    const SizedBox(width: 4),
                    Text(
                      m.subtext!,
                      style: theme.labelSmall.override(
                        fontFamily: theme.labelSmall.fontFamily,
                        color: m.subtext!.startsWith('+')
                            ? (m.lowerIsBetter ? theme.dataNegative : theme.dataPositive)
                            : m.subtext!.startsWith('-')
                                ? (m.lowerIsBetter ? theme.dataPositive : theme.dataNegative)
                                : theme.secondaryText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Charts
  // ---------------------------------------------------------------------------

  Widget _buildLineChart(
    List<double> values,
    List<String> dates,
    Color color,
  ) {
    final spots = <FlSpot>[];
    for (int i = 0; i < values.length; i++) {
      spots.add(FlSpot(i.toDouble(), values[i]));
    }

    final maxY = values.reduce(math.max);
    final minY = values.reduce(math.min);
    final padding = (maxY - minY) * 0.1;

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: _labelInterval(dates.length),
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= dates.length) return const SizedBox.shrink();
                return Text(
                  _shortDate(dates[idx]),
                  style: TextStyle(
                    fontSize: 10,
                    color: FlutterFlowTheme.of(context).primaryText,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minY: (minY - padding).clamp(0, double.infinity),
        maxY: maxY + padding,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.3,
            color: color,
            barWidth: 2.5,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.1),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => FlutterFlowTheme.of(context).uiTooltipBackground,
            getTooltipItems: (spots) => spots.map((spot) {
              final idx = spot.x.toInt();
              final date = idx < dates.length ? _shortDate(dates[idx]) : '';
              return LineTooltipItem(
                '$date\n${_formatNumber(spot.y)}',
                TextStyle(color: FlutterFlowTheme.of(context).allWhite, fontSize: 12, fontWeight: FontWeight.w600),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildBarChart(
    List<double> values,
    List<String> dates,
    Color color,
  ) {
    final maxY = values.reduce(math.max);

    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= dates.length) return const SizedBox.shrink();
                if (dates.length > 14 && idx % 3 != 0) return const SizedBox.shrink();
                return Text(
                  _shortDate(dates[idx]),
                  style: TextStyle(
                    fontSize: 10,
                    color: FlutterFlowTheme.of(context).primaryText,
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        maxY: maxY * 1.15,
        barGroups: List.generate(values.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                color: color,
                width: values.length > 20 ? 4 : 8,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
              ),
            ],
          );
        }),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => FlutterFlowTheme.of(context).uiTooltipBackground,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final date = groupIndex < dates.length ? _shortDate(dates[groupIndex]) : '';
              return BarTooltipItem(
                '$date\n${_formatNumber(rod.toY)} cal',
                TextStyle(color: FlutterFlowTheme.of(context).allWhite, fontSize: 12, fontWeight: FontWeight.w600),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSleepStackedChart(List<Map<String, dynamic>> trend) {
    final deepColor = FlutterFlowTheme.of(context).sleepDeep;
    final remColor = FlutterFlowTheme.of(context).sleepRem;
    final lightColor = FlutterFlowTheme.of(context).sleepLight;

    final dates = trend.map((d) => d['date'] as String).toList();

    return Column(
      children: [
        // Legend
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _chartLegendDot(deepColor, 'Deep'),
            const SizedBox(width: 12),
            _chartLegendDot(remColor, 'REM'),
            const SizedBox(width: 12),
            _chartLegendDot(lightColor, 'Light'),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: BarChart(
            BarChartData(
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= dates.length) return const SizedBox.shrink();
                      if (dates.length > 14 && idx % 3 != 0) return const SizedBox.shrink();
                      return Text(
                        _shortDate(dates[idx]),
                        style: TextStyle(
                          fontSize: 9,
                          color: FlutterFlowTheme.of(context).secondaryText,
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => FlutterFlowTheme.of(context).uiTooltipBackground,
                  tooltipPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final d = trend[group.x.toInt()];
                    final deep = (d['deep'] as num? ?? 0).toInt();
                    final rem = (d['rem'] as num? ?? 0).toInt();
                    final light = (d['light'] as num? ?? 0).toInt();
                    final total = deep + rem + light;
                    return BarTooltipItem(
                      '${_formatMinutesAsHours(total)}\n',
                      TextStyle(color: FlutterFlowTheme.of(context).allWhite, fontWeight: FontWeight.bold, fontSize: 12),
                      children: [
                        TextSpan(
                          text: 'D:${_formatMinutesAsHours(deep)}  R:${_formatMinutesAsHours(rem)}  L:${_formatMinutesAsHours(light)}',
                          style: TextStyle(color: FlutterFlowTheme.of(context).allWhite.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.normal),
                        ),
                      ],
                    );
                  },
                ),
              ),
              barGroups: List.generate(trend.length, (i) {
                final d = trend[i];
                final deep = (d['deep'] as num? ?? 0).toDouble();
                final rem = (d['rem'] as num? ?? 0).toDouble();
                final light = (d['light'] as num? ?? 0).toDouble();
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: deep + rem + light,
                      width: trend.length > 20 ? 4 : 8,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                      rodStackItems: [
                        BarChartRodStackItem(0, deep, deepColor),
                        BarChartRodStackItem(deep, deep + rem, remColor),
                        BarChartRodStackItem(deep + rem, deep + rem + light, lightColor),
                      ],
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHrDualLineChart(List<Map<String, dynamic>> trend) {
    final avgSpots = <FlSpot>[];
    final restingSpots = <FlSpot>[];
    final dates = <String>[];

    for (int i = 0; i < trend.length; i++) {
      final d = trend[i];
      dates.add(d['date'] as String);
      final avgVal = (d['avg'] as num? ?? 0).roundToDouble();
      final restVal = (d['resting'] as num? ?? 0).roundToDouble();
      if (avgVal > 0) avgSpots.add(FlSpot(i.toDouble(), avgVal));
      if (restVal > 0) restingSpots.add(FlSpot(i.toDouble(), restVal));
    }

    if (avgSpots.isEmpty && restingSpots.isEmpty) return const SizedBox.shrink();

    final allY = [...avgSpots.map((s) => s.y), ...restingSpots.map((s) => s.y)];
    final minY = allY.reduce(math.min) - 5;
    final maxY = allY.reduce(math.max) + 5;

    final avgColor = FlutterFlowTheme.of(context).hrAverage;
    final restColor = FlutterFlowTheme.of(context).hrResting;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _chartLegendDot(avgColor, 'Average'),
            const SizedBox(width: 12),
            _chartLegendDot(restColor, 'Resting'),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: _labelInterval(dates.length),
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= dates.length) return const SizedBox.shrink();
                      return Text(
                        _shortDate(dates[idx]),
                        style: TextStyle(
                          fontSize: 10,
                          color: FlutterFlowTheme.of(context).primaryText,
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              minY: minY.clamp(30, double.infinity),
              maxY: maxY,
              lineBarsData: [
                if (avgSpots.isNotEmpty)
                  LineChartBarData(
                    spots: avgSpots,
                    isCurved: true,
                    curveSmoothness: 0.3,
                    color: avgColor,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                  ),
                if (restingSpots.isNotEmpty)
                  LineChartBarData(
                    spots: restingSpots,
                    isCurved: true,
                    curveSmoothness: 0.3,
                    color: restColor,
                    barWidth: 2,
                    dashArray: [6, 3],
                    dotData: const FlDotData(show: false),
                  ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => FlutterFlowTheme.of(context).uiTooltipBackground,
                  getTooltipItems: (spots) => spots.map((spot) {
                    final idx = spot.x.toInt();
                    final date = idx < dates.length ? _shortDate(dates[idx]) : '';
                    final label = spot.barIndex == 0 ? 'Avg' : 'Rest';
                    return LineTooltipItem(
                      '$date\n$label: ${spot.y.round()} bpm',
                      TextStyle(color: FlutterFlowTheme.of(context).allWhite, fontSize: 12, fontWeight: FontWeight.w600),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _chartLegendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: FlutterFlowTheme.of(context).primaryText,
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Denied types card
  // ---------------------------------------------------------------------------

  Widget _buildDeniedCard(List<String> deniedTypes) {
    final theme = FlutterFlowTheme.of(context);
    final names = deniedTypes.map((t) {
      return {'steps': 'Steps', 'sleep': 'Sleep', 'heart_rate': 'Heart Rate', 'workouts': 'Workouts'}[t] ?? t;
    }).join(', ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.alternate),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: theme.secondaryText, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Data not available: $names. Update permissions to include these in future reports.',
              style: theme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // You vs Population comparison table
  // ---------------------------------------------------------------------------

  Widget _buildComparisonTable(Map<String, dynamic> stats) {
    final theme = FlutterFlowTheme.of(context);

    // Extract user stats
    final stepsData = stats['steps'] as Map<String, dynamic>?;
    final sleepData = stats['sleep'] as Map<String, dynamic>?;
    final hrData = stats['heartRate'] as Map<String, dynamic>?;

    // Compute user values (use 30d avg as the comparable number)
    final userSteps = stepsData?['avg30d'] as num?;
    final userSleepMin = (sleepData?['avg30d'] as Map<String, dynamic>?)?['total'] as num?;
    final userDeepMin = (sleepData?['avg30d'] as Map<String, dynamic>?)?['deep'] as num?;
    final userRemMin = (sleepData?['avg30d'] as Map<String, dynamic>?)?['rem'] as num?;
    final userRestingHr = (hrData?['avg30d'] as Map<String, dynamic>?)?['resting'] as num?;

    // Population midpoints (healthy adult averages)
    // Steps: ~7,500 (midpoint of 7k-8k recommended; 10k is aspirational)
    // Sleep total: 8h (midpoint of 7-9h)
    // Deep sleep: ~1h 22m (midpoint of 55min-1h50m for 7-9h at 13-23%)
    // REM sleep: ~1h 48m (midpoint of 1h24m-2h15m for 7-9h at 20-25%)
    // Resting HR: 72 bpm (midpoint of healthy 60-85 range)
    final rows = <_ComparisonRow>[
      _ComparisonRow(
        'Daily Steps',
        '7,500',
        userSteps != null ? _formatNumber(userSteps) : '\u2014',
        userAnnotation: userSteps != null ? '30d avg' : null,
        userNumeric: userSteps,
        populationNumeric: 7500,
      ),
      _ComparisonRow(
        'Sleep',
        '8h 0m',
        userSleepMin != null ? _formatMinutesAsHours(userSleepMin) : '\u2014',
        userAnnotation: userSleepMin != null ? '30d avg' : null,
        userNumeric: userSleepMin,
        populationNumeric: 480, // 8h in minutes
      ),
      _ComparisonRow(
        'Deep Sleep',
        '1h 22m',
        userDeepMin != null ? _formatMinutesAsHours(userDeepMin) : '\u2014',
        userAnnotation: userDeepMin != null ? '30d avg' : null,
        userNumeric: userDeepMin,
        populationNumeric: 82, // 1h 22m in minutes
      ),
      _ComparisonRow(
        'REM Sleep',
        '1h 48m',
        userRemMin != null ? _formatMinutesAsHours(userRemMin) : '\u2014',
        userAnnotation: userRemMin != null ? '30d avg' : null,
        userNumeric: userRemMin,
        populationNumeric: 108, // 1h 48m in minutes
      ),
      _ComparisonRow(
        'Resting HR',
        '72 bpm',
        userRestingHr != null ? '${userRestingHr.round()} bpm' : '\u2014',
        userAnnotation: userRestingHr != null ? '30d avg' : null,
        userNumeric: userRestingHr,
        populationNumeric: 72,
        lowerIsBetter: true,
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.alternate),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('You vs. Population', style: theme.titleSmall),
          const SizedBox(height: 16),
          // Header row
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  'Metric',
                  style: theme.labelSmall.override(
                    fontFamily: theme.labelSmall.fontFamily,
                    color: theme.secondaryText,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'Healthy Avg',
                  style: theme.labelSmall.override(
                    fontFamily: theme.labelSmall.fontFamily,
                    color: theme.secondaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  'Your 30d Avg',
                  style: theme.labelSmall.override(
                    fontFamily: theme.labelSmall.fontFamily,
                    color: theme.secondaryText,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Divider(color: theme.alternate, height: 1),
          ...rows.map((r) => _buildComparisonRow(r)),
        ],
      ),
    );
  }

  Widget _buildComparisonRow(_ComparisonRow row) {
    final theme = FlutterFlowTheme.of(context);

    // Determine trend: is the user above, below, or at population?
    Color? trendColor;
    IconData? trendIcon;
    int? pctDiff;
    if (row.userNumeric != null && row.populationNumeric != null) {
      final diff = row.userNumeric! - row.populationNumeric!;
      pctDiff = (diff / row.populationNumeric! * 100).round();
      // Use a 5% threshold to avoid showing arrows for tiny differences
      final threshold = row.populationNumeric! * 0.05;
      if (diff.abs() > threshold) {
        final above = diff > 0;
        // For most metrics, above population = good (green).
        // For lowerIsBetter (resting HR), below = good.
        final isGood = row.lowerIsBetter ? !above : above;
        trendColor = isGood
            ? FlutterFlowTheme.of(context).dataSteps    // green
            : FlutterFlowTheme.of(context).dataHeartRate; // red
        trendIcon = above ? Icons.arrow_upward : Icons.arrow_downward;
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(row.label, style: theme.bodySmall),
          ),
          Expanded(
            flex: 3,
            child: Text(
              row.populationValue,
              style: theme.bodySmall.override(
                fontFamily: theme.bodySmall.fontFamily,
                color: theme.secondaryText,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  row.userValue,
                  style: theme.bodySmall.override(
                    fontFamily: theme.bodySmall.fontFamily,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.right,
                ),
                if (pctDiff != null && pctDiff != 0 && trendIcon != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(trendIcon, size: 10, color: trendColor),
                      const SizedBox(width: 2),
                      Text(
                        '${pctDiff > 0 ? '+' : ''}$pctDiff%',
                        style: theme.labelSmall.override(
                          fontFamily: theme.labelSmall.fontFamily,
                          color: trendColor,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  String _formatNumber(num value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}k';
    }
    return value.toStringAsFixed(value is double && value % 1 != 0 ? 1 : 0);
  }

  String _formatMinutesAsHours(num minutes) {
    final h = minutes ~/ 60;
    final m = (minutes % 60).round();
    return '${h}h ${m}m';
  }

  String? _dayOverDayText(num? diff, [num? yesterdayValue]) {
    if (diff == null) return null;
    final sign = diff > 0 ? '+' : '';
    // Compute percentage from the day-before value
    if (yesterdayValue != null && diff != 0) {
      final dayBefore = yesterdayValue - diff;
      if (dayBefore > 0) {
        final pct = (diff / dayBefore * 100).round();
        return '$sign$pct%';
      }
    }
    return '$sign${_formatNumber(diff)}';
  }

  String? _dayOverDayMinutes(num? diff, [num? lastNightTotal]) {
    if (diff == null) return null;
    final sign = diff > 0 ? '+' : '';
    if (lastNightTotal != null && diff != 0) {
      final nightBefore = lastNightTotal - diff;
      if (nightBefore > 0) {
        final pct = (diff / nightBefore * 100).round();
        return '$sign$pct%';
      }
    }
    return '$sign${diff}m';
  }

  String _shortDate(String isoDate) {
    // "2026-03-05" → "3/5"
    final parts = isoDate.split('-');
    if (parts.length != 3) return isoDate;
    return '${int.parse(parts[1])}/${int.parse(parts[2])}';
  }

  double _labelInterval(int count) {
    if (count <= 7) return 1;
    if (count <= 14) return 2;
    if (count <= 21) return 3;
    return (count / 7).ceilToDouble();
  }

  // ---------------------------------------------------------------------------
  // Steps list (streaming phase)
  // ---------------------------------------------------------------------------

  Widget _buildStepIcon(String status, bool showSpinner) {
    if (showSpinner) {
      return SizedBox(
        width: 24,
        height: 24,
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: FlutterFlowTheme.of(context).primary,
          ),
        ),
      );
    }

    switch (status) {
      case 'granted':
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(context).success.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check, size: 14, color: FlutterFlowTheme.of(context).success),
        );
      case 'denied':
      case 'error':
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(context).error.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.close, size: 14, color: FlutterFlowTheme.of(context).error),
        );
      case 'pending':
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(context).warning.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.hourglass_top, size: 14, color: FlutterFlowTheme.of(context).warning),
        );
      default:
        return Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: FlutterFlowTheme.of(context).primary.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.info_outline, size: 14, color: FlutterFlowTheme.of(context).primary),
        );
    }
  }

  Widget _buildStepsList() {
    if (_model.steps.isEmpty && _model.isStreaming) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).primaryBackground,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: FlutterFlowTheme.of(context).alternate),
          boxShadow: [
            BoxShadow(
              blurRadius: 4.0,
              color: FlutterFlowTheme.of(context).allBlack.withValues(alpha: 0.05),
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: FlutterFlowTheme.of(context).primary,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Generating your health report...',
              style: FlutterFlowTheme.of(context).bodyMedium,
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: FlutterFlowTheme.of(context).primaryBackground,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: FlutterFlowTheme.of(context).alternate),
        boxShadow: [
          BoxShadow(
            blurRadius: 4.0,
            color: FlutterFlowTheme.of(context).allBlack.withValues(alpha: 0.05),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _model.steps.length,
        itemBuilder: (context, index) {
          final stepData = _model.steps[index];
          final message = stepData['message'] as String? ?? '';
          final status = stepData['status'] as String? ?? 'info';
          final isLast = index == _model.steps.length - 1;
          final showSpinner = isLast && _model.isStreaming;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildStepIcon(status, showSpinner),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: FlutterFlowTheme.of(context).bodySmall,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 400.ms, curve: Curves.easeIn);
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CIBA approval card
  // ---------------------------------------------------------------------------

  Widget _buildCibaApprovalCard(String dataType) {
    final theme = FlutterFlowTheme.of(context);
    final displayName = {
      'steps': 'Step count',
      'sleep': 'Sleep',
      'heart_rate': 'Heart rate',
      'workouts': 'Workout',
    }[dataType] ??
        dataType;

    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: theme.warning.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            blurRadius: 4.0,
            color: theme.allBlack.withValues(alpha: 0.05),
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: theme.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.shield_outlined, color: theme.warning, size: 20),
              ),
              const SizedBox(width: 12),
              Text('AI Permission Request', style: theme.titleSmall),
            ],
          ),
          const SizedBox(height: 12.0),
          Text(
            _model.pendingCibaBindingMessage ??
                'The AI needs access to your $displayName data to complete this report.',
            style: theme.bodyMedium,
          ),
          const SizedBox(height: 16.0),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _approveCiba(dataType),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.info,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                  ),
                  child: const Text('Approve'),
                ),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _denyCiba(dataType),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.secondaryText,
                    side: BorderSide(color: theme.alternate),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                  ),
                  child: const Text('Deny'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Error state
  // ---------------------------------------------------------------------------

  Widget _buildErrorState() {
    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24.0),
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).primaryBackground,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: FlutterFlowTheme.of(context).alternate),
          boxShadow: [
            BoxShadow(
              blurRadius: 4.0,
              color: FlutterFlowTheme.of(context).allBlack.withValues(alpha: 0.05),
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: FlutterFlowTheme.of(context).error.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 32,
                color: FlutterFlowTheme.of(context).error,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _model.errorMessage ?? 'An error occurred',
              style: FlutterFlowTheme.of(context).bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  safeSetState(() {
                    _model.errorMessage = null;
                    _model.steps = [];
                    _model.stats = null;
                    _model.insights = null;
                    _model.reportReady = false;
                    _model.isStreaming = false;
                  });
                  await _startReportStream();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: FlutterFlowTheme.of(context).primary,
                  foregroundColor: FlutterFlowTheme.of(context).info,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14.0),
                ),
                child: const Text('Retry'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Internal metric tile data class
// ---------------------------------------------------------------------------

class _MetricTile {
  const _MetricTile(this.label, this.value, this.subtext, {this.lowerIsBetter = false});
  final String label;
  final String value;
  final String? subtext;
  final bool lowerIsBetter;
}

class _ComparisonRow {
  const _ComparisonRow(
    this.label,
    this.populationValue,
    this.userValue, {
    this.userAnnotation,
    this.userNumeric,
    this.populationNumeric,
    this.lowerIsBetter = false,
  });
  final String label;
  final String populationValue;
  final String userValue;
  final String? userAnnotation;
  final num? userNumeric;
  final num? populationNumeric;
  /// If true, being below population is good (e.g. resting HR).
  final bool lowerIsBetter;
}
