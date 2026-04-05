import '/backend/backend.dart';
import '/components/scaffold/page_header_section/page_header_section_widget.dart';
import '/components/scaffold/page_header_with_back/page_header_with_back_widget.dart';
import '/components/workout_card_no_edit_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'my_w_o_d_generations_widget.dart' show MyWODGenerationsWidget;
import 'package:flutter/material.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

class MyWODGenerationsModel extends FlutterFlowModel<MyWODGenerationsWidget> {
  ///  Local state fields for this page.

  bool garminConnected = false;
  StreamSubscription<bool>? garminSubscription;

  ///  State fields for stateful widgets in this page.

  // Model for PageHeaderWithBack component.
  late PageHeaderWithBackModel pageHeaderWithBackModel;
  // Model for PageHeaderSection component.
  late PageHeaderSectionModel pageHeaderSectionModel;
  // State field(s) for ListView widget.

  PagingController<DocumentSnapshot?, UserWorkoutsRecord>?
      listViewPagingController;
  Query? listViewPagingQuery;

  // Models for WorkoutCardNoEdit dynamic component.
  late FlutterFlowDynamicModels<WorkoutCardNoEditModel> workoutCardNoEditModels;

  @override
  void initState(BuildContext context) {
    pageHeaderWithBackModel =
        createModel(context, () => PageHeaderWithBackModel());
    pageHeaderSectionModel =
        createModel(context, () => PageHeaderSectionModel());
    workoutCardNoEditModels =
        FlutterFlowDynamicModels(() => WorkoutCardNoEditModel());
  }

  @override
  void dispose() {
    garminSubscription?.cancel();
    pageHeaderWithBackModel.dispose();
    pageHeaderSectionModel.dispose();

    listViewPagingController?.dispose();

    workoutCardNoEditModels.dispose();
  }

  /// Additional helper methods.
  PagingController<DocumentSnapshot?, UserWorkoutsRecord> setListViewController(
    Query query, {
    DocumentReference<Object?>? parent,
  }) {
    listViewPagingController ??= _createListViewController(query, parent);
    if (listViewPagingQuery != query) {
      listViewPagingQuery = query;
      listViewPagingController?.refresh();
    }
    return listViewPagingController!;
  }

  PagingController<DocumentSnapshot?, UserWorkoutsRecord>
      _createListViewController(
    Query query,
    DocumentReference<Object?>? parent,
  ) {
    final controller = PagingController<DocumentSnapshot?, UserWorkoutsRecord>(
        firstPageKey: null);
    return controller
      ..addPageRequestListener(
        (nextPageMarker) => queryUserWorkoutsRecordPage(
          parent: parent,
          queryBuilder: (_) => listViewPagingQuery ??= query,
          nextPageMarker: nextPageMarker,
          controller: controller,
          pageSize: 20,
          isStream: false,
        ),
      );
  }
}
