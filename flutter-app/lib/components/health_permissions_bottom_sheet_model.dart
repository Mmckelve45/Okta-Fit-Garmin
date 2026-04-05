import '/flutter_flow/flutter_flow_util.dart';
import 'health_permissions_bottom_sheet_widget.dart'
    show HealthPermissionsBottomSheetWidget;
import 'package:flutter/material.dart';

class HealthPermissionsBottomSheetModel
    extends FlutterFlowModel<HealthPermissionsBottomSheetWidget> {
  // Permission toggle state — all default to false (secure default)
  bool stepsAllowed = false;
  bool sleepAllowed = false;
  bool heartRateAllowed = false;
  bool workoutsAllowed = false;

  // CIBA "require explicit approval" per data type
  bool stepsCibaRequired = false;
  bool sleepCibaRequired = false;
  bool heartRateCibaRequired = false;
  bool workoutsCibaRequired = false;

  // Per-toggle loading indicators (shared for both allow + ciba toggles)
  bool stepsLoading = false;
  bool sleepLoading = false;
  bool heartRateLoading = false;
  bool workoutsLoading = false;

  // Batch mode saving indicator
  bool isSaving = false;

  // Sharing preferences — default to true (shared by default)
  bool shareSteps = true;
  bool shareSleep = true;
  bool shareHeartRate = true;

  // Sharing original state for change detection
  bool _origShareSteps = true;
  bool _origShareSleep = true;
  bool _origShareHeartRate = true;

  bool get sharingChanged =>
      shareSteps != _origShareSteps ||
      shareSleep != _origShareSleep ||
      shareHeartRate != _origShareHeartRate;

  void setOriginalSharingState() {
    _origShareSteps = shareSteps;
    _origShareSleep = shareSleep;
    _origShareHeartRate = shareHeartRate;
  }

  // Original state snapshot for detecting changes in batch mode
  bool _origStepsAllowed = false;
  bool _origSleepAllowed = false;
  bool _origHeartRateAllowed = false;
  bool _origWorkoutsAllowed = false;
  bool _origStepsCibaRequired = false;
  bool _origSleepCibaRequired = false;
  bool _origHeartRateCibaRequired = false;
  bool _origWorkoutsCibaRequired = false;

  void setOriginalState() {
    _origStepsAllowed = stepsAllowed;
    _origSleepAllowed = sleepAllowed;
    _origHeartRateAllowed = heartRateAllowed;
    _origWorkoutsAllowed = workoutsAllowed;
    _origStepsCibaRequired = stepsCibaRequired;
    _origSleepCibaRequired = sleepCibaRequired;
    _origHeartRateCibaRequired = heartRateCibaRequired;
    _origWorkoutsCibaRequired = workoutsCibaRequired;
  }

  List<Map<String, dynamic>> getChangedPermissions() {
    final changes = <Map<String, dynamic>>[];
    if (stepsAllowed != _origStepsAllowed || stepsCibaRequired != _origStepsCibaRequired) {
      changes.add({'dataType': 'steps', 'allowed': stepsAllowed, 'cibaRequired': stepsCibaRequired});
    }
    if (sleepAllowed != _origSleepAllowed || sleepCibaRequired != _origSleepCibaRequired) {
      changes.add({'dataType': 'sleep', 'allowed': sleepAllowed, 'cibaRequired': sleepCibaRequired});
    }
    if (heartRateAllowed != _origHeartRateAllowed || heartRateCibaRequired != _origHeartRateCibaRequired) {
      changes.add({'dataType': 'heart_rate', 'allowed': heartRateAllowed, 'cibaRequired': heartRateCibaRequired});
    }
    if (workoutsAllowed != _origWorkoutsAllowed || workoutsCibaRequired != _origWorkoutsCibaRequired) {
      changes.add({'dataType': 'workouts', 'allowed': workoutsAllowed, 'cibaRequired': workoutsCibaRequired});
    }
    return changes;
  }

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
