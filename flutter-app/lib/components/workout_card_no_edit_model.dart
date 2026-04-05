import '/components/workout_exercise_item_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'workout_card_no_edit_widget.dart' show WorkoutCardNoEditWidget;
import 'package:expandable/expandable.dart';
import 'package:flutter/material.dart';

class WorkoutCardNoEditModel extends FlutterFlowModel<WorkoutCardNoEditWidget> {
  ///  Local state fields for this component.

  bool garminPushing = false;
  bool garminPushed = false;

  ///  State fields for stateful widgets in this component.

  // State field(s) for Expandable widget.
  late ExpandableController expandableExpandableController;

  // Models for WorkoutExerciseItem dynamic component.
  late FlutterFlowDynamicModels<WorkoutExerciseItemModel>
      workoutExerciseItemModels;

  @override
  void initState(BuildContext context) {
    workoutExerciseItemModels =
        FlutterFlowDynamicModels(() => WorkoutExerciseItemModel());
  }

  @override
  void dispose() {
    expandableExpandableController.dispose();
    workoutExerciseItemModels.dispose();
  }
}
