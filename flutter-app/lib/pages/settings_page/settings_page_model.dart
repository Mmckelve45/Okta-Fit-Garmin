import 'dart:async';
import '/components/admin/list_tile_primary/list_tile_primary_widget.dart';
import '/components/scaffold/page_header_section/page_header_section_widget.dart';
import '/components/scaffold/page_header_with_back/page_header_with_back_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'settings_page_widget.dart' show SettingsPageWidget;
import 'package:flutter/material.dart';

class SettingsPageModel extends FlutterFlowModel<SettingsPageWidget> {
  ///  Local state fields for this page.

  bool garminConnected = false;
  bool garminLoading = false;

  ///  State fields for stateful widgets in this page.

  // Garmin connection listener
  StreamSubscription<bool>? garminSubscription;
  // Model for PageHeaderWithBack component.
  late PageHeaderWithBackModel pageHeaderWithBackModel;
  // Model for PageHeaderSection component.
  late PageHeaderSectionModel pageHeaderSectionModel;
  // Model for ListTilePrimary component.
  late ListTilePrimaryModel listTilePrimaryModel1;
  // Model for ListTilePrimary component.
  late ListTilePrimaryModel listTilePrimaryModel2;
  // Model for ListTilePrimary component.
  late ListTilePrimaryModel listTilePrimaryModel3;
  // Model for ListTilePrimary component.
  late ListTilePrimaryModel listTilePrimaryModel4;
  // Garmin tile is custom (not ListTilePrimary)

  @override
  void initState(BuildContext context) {
    pageHeaderWithBackModel =
        createModel(context, () => PageHeaderWithBackModel());
    pageHeaderSectionModel =
        createModel(context, () => PageHeaderSectionModel());
    listTilePrimaryModel1 = createModel(context, () => ListTilePrimaryModel());
    listTilePrimaryModel2 = createModel(context, () => ListTilePrimaryModel());
    listTilePrimaryModel3 = createModel(context, () => ListTilePrimaryModel());
    listTilePrimaryModel4 = createModel(context, () => ListTilePrimaryModel());
  }

  @override
  void dispose() {
    garminSubscription?.cancel();
    pageHeaderWithBackModel.dispose();
    pageHeaderSectionModel.dispose();
    listTilePrimaryModel1.dispose();
    listTilePrimaryModel2.dispose();
    listTilePrimaryModel3.dispose();
    listTilePrimaryModel4.dispose();
  }
}
