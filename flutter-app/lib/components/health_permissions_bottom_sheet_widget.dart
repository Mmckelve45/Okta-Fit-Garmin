import '/auth/firebase_auth/auth_util.dart';
import '/backend/api_requests/api_calls.dart';
import '/backend/backend.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:ff_theme/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'dart:developer' as dev;
import 'health_permissions_bottom_sheet_model.dart';
export 'health_permissions_bottom_sheet_model.dart';

class HealthPermissionsBottomSheetWidget extends StatefulWidget {
  const HealthPermissionsBottomSheetWidget({
    super.key,
    this.showContinueButton = false,
  });

  final bool showContinueButton;

  @override
  State<HealthPermissionsBottomSheetWidget> createState() =>
      _HealthPermissionsBottomSheetWidgetState();
}

class _HealthPermissionsBottomSheetWidgetState
    extends State<HealthPermissionsBottomSheetWidget>
    with SingleTickerProviderStateMixin {
  late HealthPermissionsBottomSheetModel _model;
  TabController? _tabController;
  bool _initialLoading = true;
  bool _sharingLoading = true;

  // Purpose text strings for each data type
  static const String _stepsPurpose =
      'Step count data helps the AI analyze your daily activity patterns and fitness consistency.';
  static const String _sleepPurpose =
      'Sleep data helps the AI assess your recovery quality and identify sleep pattern trends.';
  static const String _heartRatePurpose =
      'Heart rate data helps the AI evaluate cardiovascular health and workout intensity.';
  static const String _workoutsPurpose =
      'Workout history helps the AI contextualize your fitness level and training load.';

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HealthPermissionsBottomSheetModel());
    // Only show tabs when not in batch mode (profile page shows both tabs)
    if (!widget.showContinueButton) {
      _tabController = TabController(length: 2, vsync: this);
    }

    SchedulerBinding.instance.addPostFrameCallback((_) async {
      final futures = <Future>[_loadPermissions()];
      // Only load sharing prefs when the sharing tab is shown
      if (!widget.showContinueButton) {
        futures.add(_loadSharingPrefs());
      }
      await Future.wait(futures);
    });
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _model.maybeDispose();
    super.dispose();
  }

  Future<void> _loadPermissions() async {
    final token = currentJwtToken;
    dev.log('[FGA] Loading permissions. Token present: ${token.isNotEmpty}',
        name: 'HealthPermissions');
    if (token.isEmpty) {
      dev.log('[FGA] No token — aborting load', name: 'HealthPermissions');
      safeSetState(() => _initialLoading = false);
      return;
    }

    final response = await GetFgaPermissionsCall.call(idToken: token);
    dev.log(
        '[FGA] getFgaPermissions response: ${response.statusCode} body: ${response.jsonBody}',
        name: 'HealthPermissions');

    if (!mounted) return;

    if (response.statusCode == 200) {
      safeSetState(() {
        _initialLoading = false;
        _model.stepsAllowed =
            getJsonField(response.jsonBody, r'$.permissions.steps') as bool? ??
                false;
        _model.sleepAllowed =
            getJsonField(response.jsonBody, r'$.permissions.sleep') as bool? ??
                false;
        _model.heartRateAllowed =
            getJsonField(response.jsonBody, r'$.permissions.heart_rate')
                    as bool? ??
                false;
        _model.workoutsAllowed =
            getJsonField(response.jsonBody, r'$.permissions.workouts')
                    as bool? ??
                false;
        _model.stepsCibaRequired =
            getJsonField(response.jsonBody, r'$.ciba.steps') as bool? ?? false;
        _model.sleepCibaRequired =
            getJsonField(response.jsonBody, r'$.ciba.sleep') as bool? ?? false;
        _model.heartRateCibaRequired =
            getJsonField(response.jsonBody, r'$.ciba.heart_rate') as bool? ??
                false;
        _model.workoutsCibaRequired =
            getJsonField(response.jsonBody, r'$.ciba.workouts') as bool? ??
                false;
      });
      _model.setOriginalState();
    } else {
      safeSetState(() => _initialLoading = false);
      dev.log(
          '[FGA] Failed to load permissions: ${response.statusCode} ${response.jsonBody}',
          name: 'HealthPermissions',
          level: 900);
    }
  }

  Future<void> _loadSharingPrefs() async {
    if (currentUserReference == null) {
      safeSetState(() => _sharingLoading = false);
      return;
    }
    try {
      final doc = await UsersRecord.getDocumentOnce(currentUserReference!);
      if (!mounted) return;
      safeSetState(() {
        _model.shareSteps = doc.shareSteps;
        _model.shareSleep = doc.shareSleep;
        _model.shareHeartRate = doc.shareHeartRate;
        _model.setOriginalSharingState();
        _sharingLoading = false;
      });
    } catch (e) {
      dev.log('[Sharing] Failed to load sharing prefs: $e',
          name: 'HealthPermissions', level: 900);
      if (!mounted) return;
      safeSetState(() => _sharingLoading = false);
    }
  }

  Future<void> _saveSharingPrefs() async {
    if (currentUserReference == null) return;
    if (!_model.sharingChanged) return;
    try {
      await currentUserReference!.update(createUsersRecordData(
        shareSteps: _model.shareSteps,
        shareSleep: _model.shareSleep,
        shareHeartRate: _model.shareHeartRate,
      ));
      _model.setOriginalSharingState();
      dev.log('[Sharing] Saved sharing preferences', name: 'HealthPermissions');
    } catch (e) {
      dev.log('[Sharing] Failed to save sharing prefs: $e',
          name: 'HealthPermissions', level: 900);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save sharing preferences. Please try again.'),
          ),
        );
      }
    }
  }

  // ── Batch-mode toggle handlers (local state only, no API calls) ────────

  void _onBatchToggleSteps(bool newValue) {
    safeSetState(() => _model.stepsAllowed = newValue);
  }

  void _onBatchToggleSleep(bool newValue) {
    safeSetState(() => _model.sleepAllowed = newValue);
  }

  void _onBatchToggleHeartRate(bool newValue) {
    safeSetState(() => _model.heartRateAllowed = newValue);
  }

  void _onBatchToggleWorkouts(bool newValue) {
    safeSetState(() => _model.workoutsAllowed = newValue);
  }

  void _onBatchToggleStepsCiba(bool newValue) {
    safeSetState(() => _model.stepsCibaRequired = newValue);
  }

  void _onBatchToggleSleepCiba(bool newValue) {
    safeSetState(() => _model.sleepCibaRequired = newValue);
  }

  void _onBatchToggleHeartRateCiba(bool newValue) {
    safeSetState(() => _model.heartRateCibaRequired = newValue);
  }

  void _onBatchToggleWorkoutsCiba(bool newValue) {
    safeSetState(() => _model.workoutsCibaRequired = newValue);
  }

  // ── Per-toggle API handlers (immediate save) ──────────────────────────

  Future<void> _onToggleSteps(bool newValue) async {
    await _toggle(
      dataType: 'steps',
      newValue: newValue,
      previousValue: _model.stepsAllowed,
      setLoading: (v) => _model.stepsLoading = v,
      setValue: (v) => _model.stepsAllowed = v,
    );
  }

  Future<void> _onToggleSleep(bool newValue) async {
    await _toggle(
      dataType: 'sleep',
      newValue: newValue,
      previousValue: _model.sleepAllowed,
      setLoading: (v) => _model.sleepLoading = v,
      setValue: (v) => _model.sleepAllowed = v,
    );
  }

  Future<void> _onToggleHeartRate(bool newValue) async {
    await _toggle(
      dataType: 'heart_rate',
      newValue: newValue,
      previousValue: _model.heartRateAllowed,
      setLoading: (v) => _model.heartRateLoading = v,
      setValue: (v) => _model.heartRateAllowed = v,
    );
  }

  Future<void> _onToggleWorkouts(bool newValue) async {
    await _toggle(
      dataType: 'workouts',
      newValue: newValue,
      previousValue: _model.workoutsAllowed,
      setLoading: (v) => _model.workoutsLoading = v,
      setValue: (v) => _model.workoutsAllowed = v,
    );
  }

  Future<void> _onToggleStepsCiba(bool newValue) async {
    await _toggleCiba(
      dataType: 'steps',
      newValue: newValue,
      previousValue: _model.stepsCibaRequired,
      currentAllowed: _model.stepsAllowed,
      setLoading: (v) => _model.stepsLoading = v,
      setValue: (v) => _model.stepsCibaRequired = v,
    );
  }

  Future<void> _onToggleSleepCiba(bool newValue) async {
    await _toggleCiba(
      dataType: 'sleep',
      newValue: newValue,
      previousValue: _model.sleepCibaRequired,
      currentAllowed: _model.sleepAllowed,
      setLoading: (v) => _model.sleepLoading = v,
      setValue: (v) => _model.sleepCibaRequired = v,
    );
  }

  Future<void> _onToggleHeartRateCiba(bool newValue) async {
    await _toggleCiba(
      dataType: 'heart_rate',
      newValue: newValue,
      previousValue: _model.heartRateCibaRequired,
      currentAllowed: _model.heartRateAllowed,
      setLoading: (v) => _model.heartRateLoading = v,
      setValue: (v) => _model.heartRateCibaRequired = v,
    );
  }

  Future<void> _onToggleWorkoutsCiba(bool newValue) async {
    await _toggleCiba(
      dataType: 'workouts',
      newValue: newValue,
      previousValue: _model.workoutsCibaRequired,
      currentAllowed: _model.workoutsAllowed,
      setLoading: (v) => _model.workoutsLoading = v,
      setValue: (v) => _model.workoutsCibaRequired = v,
    );
  }

  /// Non-optimistic toggle for allow permission.
  Future<void> _toggle({
    required String dataType,
    required bool newValue,
    required bool previousValue,
    required void Function(bool) setLoading,
    required void Function(bool) setValue,
  }) async {
    final token = currentJwtToken;
    dev.log('[FGA] Toggle $dataType -> $newValue. Token present: ${token.isNotEmpty}',
        name: 'HealthPermissions');
    if (token.isEmpty) return;

    safeSetState(() => setLoading(true));

    final response = await SetFgaPermissionCall.call(
      idToken: token,
      dataType: dataType,
      allowed: newValue,
    );

    dev.log(
        '[FGA] setFgaPermission($dataType, $newValue): ${response.statusCode} body: ${response.jsonBody}',
        name: 'HealthPermissions');

    if (!mounted) return;

    if (response.statusCode == 200) {
      safeSetState(() {
        setValue(newValue);
        setLoading(false);
      });
    } else {
      safeSetState(() {
        setValue(previousValue);
        setLoading(false);
      });
      dev.log('[FGA] ERROR setting $dataType: ${response.statusCode} ${response.jsonBody}',
          name: 'HealthPermissions', level: 900);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Failed to update permission (${response.statusCode}). Please try again.'),
        ),
      );
    }
  }

  /// Non-optimistic toggle for CIBA "require explicit approval" preference.
  Future<void> _toggleCiba({
    required String dataType,
    required bool newValue,
    required bool previousValue,
    required bool currentAllowed,
    required void Function(bool) setLoading,
    required void Function(bool) setValue,
  }) async {
    final token = currentJwtToken;
    dev.log('[FGA] Toggle CIBA $dataType -> $newValue', name: 'HealthPermissions');
    if (token.isEmpty) return;

    safeSetState(() => setLoading(true));

    final response = await SetFgaPermissionCall.call(
      idToken: token,
      dataType: dataType,
      allowed: currentAllowed,
      cibaRequired: newValue,
    );

    dev.log(
        '[FGA] setCibaPreference($dataType, $newValue): ${response.statusCode} body: ${response.jsonBody}',
        name: 'HealthPermissions');

    if (!mounted) return;

    if (response.statusCode == 200) {
      safeSetState(() {
        setValue(newValue);
        setLoading(false);
      });
    } else {
      safeSetState(() {
        setValue(previousValue);
        setLoading(false);
      });
      dev.log('[FGA] ERROR setting CIBA for $dataType: ${response.statusCode}',
          name: 'HealthPermissions', level: 900);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update approval preference. Please try again.'),
        ),
      );
    }
  }

  /// Batch save: called by Continue button. Saves only changed permissions.
  Future<void> _onContinue() async {
    final changes = _model.getChangedPermissions();
    if (changes.isEmpty) {
      Navigator.of(context).pop(true);
      return;
    }

    final token = currentJwtToken;
    if (token.isEmpty) return;

    safeSetState(() => _model.isSaving = true);

    bool allSucceeded = true;
    for (final change in changes) {
      final response = await SetFgaPermissionCall.call(
        idToken: token,
        dataType: change['dataType'] as String,
        allowed: change['allowed'] as bool,
        cibaRequired: change['cibaRequired'] as bool,
      );
      if (response.statusCode != 200) {
        allSucceeded = false;
        dev.log(
            '[FGA] Batch save failed for ${change['dataType']}: ${response.statusCode}',
            name: 'HealthPermissions',
            level: 900);
        break;
      }
    }

    if (!mounted) return;

    safeSetState(() => _model.isSaving = false);

    if (allSucceeded) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to save permissions. Please try again.'),
        ),
      );
    }
  }

  Widget _buildPermissionRow(
    BuildContext context, {
    required String label,
    required String purpose,
    required bool value,
    required bool loading,
    required bool cibaValue,
    required Function(bool) onToggle,
    required Function(bool) onCibaToggle,
  }) {
    final isBatchMode = widget.showContinueButton;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: FlutterFlowTheme.of(context).bodyMedium.override(
                            fontFamily:
                                FlutterFlowTheme.of(context).bodyMediumFamily,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      purpose,
                      style: FlutterFlowTheme.of(context).bodySmall.override(
                            fontFamily:
                                FlutterFlowTheme.of(context).bodySmallFamily,
                            color: FlutterFlowTheme.of(context).secondaryText,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12.0),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isBatchMode && loading)
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(0, 0, 6, 0),
                      child: SizedBox(
                        width: 14.0,
                        height: 14.0,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.0,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            FlutterFlowTheme.of(context).primary,
                          ),
                        ),
                      ),
                    ),
                  Opacity(
                    opacity: (!isBatchMode && loading) ? 0.4 : 1.0,
                    child: Switch.adaptive(
                      value: value,
                      activeThumbColor: FlutterFlowTheme.of(context).primary,
                      activeTrackColor:
                          FlutterFlowTheme.of(context).primary.withAlpha(128),
                      onChanged: (!isBatchMode && loading)
                          ? null
                          : (newValue) => onToggle(newValue),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // CIBA sub-option — only visible when permission is granted
          if (value)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(0.0, 8.0, 0.0, 0.0),
              child: Container(
                decoration: BoxDecoration(
                  color: FlutterFlowTheme.of(context).primaryBackground,
                  borderRadius: BorderRadius.circular(8.0),
                ),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12.0, vertical: 8.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Require my approval each time',
                            style: FlutterFlowTheme.of(context)
                                .bodySmall
                                .override(
                                  fontFamily: FlutterFlowTheme.of(context)
                                      .bodySmallFamily,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            'You\'ll get a push notification to approve before the AI accesses this data.',
                            style: FlutterFlowTheme.of(context)
                                .bodySmall
                                .override(
                                  fontFamily: FlutterFlowTheme.of(context)
                                      .bodySmallFamily,
                                  color: FlutterFlowTheme.of(context)
                                      .secondaryText,
                                  fontSize: 11.0,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Checkbox(
                      value: cibaValue,
                      activeColor: FlutterFlowTheme.of(context).primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      onChanged: (newValue) =>
                          onCibaToggle(newValue ?? false),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSharingRow(
    BuildContext context, {
    required String label,
    required bool value,
    required void Function(bool) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: FlutterFlowTheme.of(context).bodyMedium.override(
                    fontFamily: FlutterFlowTheme.of(context).bodyMediumFamily,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          Switch.adaptive(
            value: value,
            activeThumbColor: FlutterFlowTheme.of(context).primary,
            activeTrackColor:
                FlutterFlowTheme.of(context).primary.withAlpha(128),
            onChanged: (newValue) async {
              onChanged(newValue);
              await _saveSharingPrefs();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsPanel(bool isBatchMode) {
    final theme = FlutterFlowTheme.of(context);
    if (_initialLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
            ),
            const SizedBox(height: 12.0),
            Text(
              'Loading your AI permissions...',
              style: theme.bodySmall.override(
                fontFamily: theme.bodySmallFamily,
                color: theme.secondaryText,
              ),
            ),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
            child: Text(
              'Control what health data the AI can access when generating your health report.',
              style: theme.bodyMedium.override(
                fontFamily: theme.bodyMediumFamily,
                color: theme.secondaryText,
              ),
            ),
          ),
          const Divider(height: 1.0),
          _buildPermissionRow(
            context,
            label: 'Steps',
            purpose: _stepsPurpose,
            value: _model.stepsAllowed,
            loading: _model.stepsLoading,
            cibaValue: _model.stepsCibaRequired,
            onToggle: isBatchMode ? _onBatchToggleSteps : _onToggleSteps,
            onCibaToggle: isBatchMode ? _onBatchToggleStepsCiba : _onToggleStepsCiba,
          ),
          const Divider(),
          _buildPermissionRow(
            context,
            label: 'Sleep',
            purpose: _sleepPurpose,
            value: _model.sleepAllowed,
            loading: _model.sleepLoading,
            cibaValue: _model.sleepCibaRequired,
            onToggle: isBatchMode ? _onBatchToggleSleep : _onToggleSleep,
            onCibaToggle: isBatchMode ? _onBatchToggleSleepCiba : _onToggleSleepCiba,
          ),
          const Divider(),
          _buildPermissionRow(
            context,
            label: 'Heart Rate',
            purpose: _heartRatePurpose,
            value: _model.heartRateAllowed,
            loading: _model.heartRateLoading,
            cibaValue: _model.heartRateCibaRequired,
            onToggle: isBatchMode ? _onBatchToggleHeartRate : _onToggleHeartRate,
            onCibaToggle: isBatchMode ? _onBatchToggleHeartRateCiba : _onToggleHeartRateCiba,
          ),
          const Divider(),
          _buildPermissionRow(
            context,
            label: 'Workouts',
            purpose: _workoutsPurpose,
            value: _model.workoutsAllowed,
            loading: _model.workoutsLoading,
            cibaValue: _model.workoutsCibaRequired,
            onToggle: isBatchMode ? _onBatchToggleWorkouts : _onToggleWorkouts,
            onCibaToggle: isBatchMode ? _onBatchToggleWorkoutsCiba : _onToggleWorkoutsCiba,
          ),
        ],
      ),
    );
  }

  Widget _buildSharingPanel() {
    final theme = FlutterFlowTheme.of(context);
    if (_sharingLoading) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(theme.primary),
        ),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8.0, bottom: 16.0),
            child: Text(
              'Hide your health data on your profile from other users.',
              style: theme.bodyMedium.override(
                fontFamily: theme.bodyMediumFamily,
                color: theme.secondaryText,
              ),
            ),
          ),
          const Divider(height: 1.0),
          _buildSharingRow(
            context,
            label: 'Steps',
            value: _model.shareSteps,
            onChanged: (v) => safeSetState(() => _model.shareSteps = v),
          ),
          const Divider(),
          _buildSharingRow(
            context,
            label: 'Sleep',
            value: _model.shareSleep,
            onChanged: (v) => safeSetState(() => _model.shareSleep = v),
          ),
          const Divider(),
          _buildSharingRow(
            context,
            label: 'Heart Rate',
            value: _model.shareHeartRate,
            onChanged: (v) => safeSetState(() => _model.shareHeartRate = v),
          ),
          const SizedBox(height: 24.0),
          Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: theme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(color: theme.primary.withAlpha(60)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 16.0, color: theme.primary),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Text(
                    'If you enter a competition for these health statistics, others will be able to view your data.',
                    style: theme.bodySmall.override(
                      fontFamily: theme.bodySmallFamily,
                      color: theme.primaryText,
                      fontSize: 12.0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBatchMode = widget.showContinueButton;
    final theme = FlutterFlowTheme.of(context);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.primaryBackground,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16.0),
          topRight: Radius.circular(16.0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          // ── Fixed header ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 16.0, 20.0, 0.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: theme.secondaryText,
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                ),
                const SizedBox(height: 20.0),

                // Title row with Auth0 FGA badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        'Health Data Settings',
                        style: theme.headlineSmall,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8.0, vertical: 4.0),
                      decoration: BoxDecoration(
                        color: FlutterFlowTheme.of(context).grey191A23,
                        borderRadius: BorderRadius.circular(6.0),
                      ),
                      child: Text(
                        'Powered by Auth0 FGA',
                        style: TextStyle(
                          color: FlutterFlowTheme.of(context).allWhite,
                          fontSize: 10.0,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16.0),

                // Tab bar — only shown when sharing tab is visible (profile page)
                if (!isBatchMode) ...[
                  TabBar(
                    controller: _tabController,
                    labelColor: theme.primary,
                    unselectedLabelColor: theme.secondaryText,
                    indicatorColor: theme.primary,
                    indicatorWeight: 2.0,
                    labelStyle: theme.bodyMedium.override(
                      fontFamily: theme.bodyMediumFamily,
                      fontWeight: FontWeight.w600,
                    ),
                    unselectedLabelStyle: theme.bodyMedium.override(
                      fontFamily: theme.bodyMediumFamily,
                      fontWeight: FontWeight.normal,
                    ),
                    tabs: const [
                      Tab(text: 'AI Permissions'),
                      Tab(text: 'Manage Sharing'),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // ── Content ────────────────────────────────────────────────
          Expanded(
            child: isBatchMode
                // Batch mode (health report flow): AI Permissions only, no tabs
                ? _buildPermissionsPanel(isBatchMode)
                // Profile mode: two tabs
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildPermissionsPanel(isBatchMode),
                      _buildSharingPanel(),
                    ],
                  ),
          ),

          // ── Continue button (batch mode only) ──────────────────────
          if (isBatchMode && !_initialLoading)
            Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 32.0),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _model.isSaving ? null : _onContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.primary,
                    foregroundColor: theme.info,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14.0),
                  ),
                  child: _model.isSaving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: theme.info,
                          ),
                        )
                      : const Text(
                          'Continue',
                          style: TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
