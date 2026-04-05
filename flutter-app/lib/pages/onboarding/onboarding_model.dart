import '/backend/backend.dart';
import '/components/scaffold/page_header_section/page_header_section_widget.dart';
import '/components/user_info_form_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'onboarding_widget.dart' show OnboardingWidget;
import 'package:flutter/material.dart';

class OnboardingModel extends FlutterFlowModel<OnboardingWidget> {
  ///  Local state fields for this page.

  GroupsOfficialRecord? selectedGroup;

  ///  State fields for stateful widgets in this page.

  // Model for PageHeaderSection component.
  late PageHeaderSectionModel pageHeaderSectionModel;
  // Model for UserInfoForm component.
  late UserInfoFormModel userInfoFormModel;

  @override
  void initState(BuildContext context) {
    pageHeaderSectionModel =
        createModel(context, () => PageHeaderSectionModel());
    userInfoFormModel = createModel(context, () => UserInfoFormModel());
  }

  @override
  void dispose() {
    pageHeaderSectionModel.dispose();
    userInfoFormModel.dispose();
  }
}
