import 'dart:async';
import '/components/ai_studio_section_widget.dart';
import '/components/announcement_item_widget.dart';
import '/components/birthday_row_widget.dart';
import '/components/challenges/daily_step_leader_board_solo/daily_step_leader_board_solo_widget.dart';
import '/components/daily_quote_section_widget.dart';
import '/components/open_challenges_section_widget.dart';
import '/components/scaffold/page_header_section/page_header_section_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'home_page_body_widget.dart' show HomePageBodyWidget;
import 'package:expandable/expandable.dart';
import 'package:flutter/material.dart';

class HomePageBodyModel extends FlutterFlowModel<HomePageBodyWidget> {
  ///  State fields for stateful widgets in this component.

  // Health report card state
  bool reportLoading = true;
  bool hasReportForToday = false;
  Map<String, dynamic>? reportStats;
  Map<String, dynamic>? reportInsights;
  DateTime? reportGeneratedAt;

  // Model for PageHeaderSection component.
  late PageHeaderSectionModel pageHeaderSectionModel;
  // Model for DailyQuoteSection component.
  late DailyQuoteSectionModel dailyQuoteSectionModel;
  // Model for AiStudioSection component.
  late AiStudioSectionModel aiStudioSectionModel;
  // Model for OpenChallengesSection component.
  late OpenChallengesSectionModel openChallengesSectionModel;
  // State field(s) for Expandable widget.
  ExpandableController? expandableExpandableController;

  // Models for AnnouncementItem dynamic component.
  late FlutterFlowDynamicModels<AnnouncementItemModel> announcementItemModels1;
  // Models for AnnouncementItem dynamic component.
  late FlutterFlowDynamicModels<AnnouncementItemModel> announcementItemModels2;
  // Model for DailyStepLeaderBoardSolo component.
  late DailyStepLeaderBoardSoloModel dailyStepLeaderBoardSoloModel;
  // Garmin connection state
  bool garminConnected = false;
  StreamSubscription<bool>? garminSubscription;
  // Model for BirthdayRow component.
  late BirthdayRowModel birthdayRowModel;

  @override
  void initState(BuildContext context) {
    pageHeaderSectionModel =
        createModel(context, () => PageHeaderSectionModel());
    dailyQuoteSectionModel =
        createModel(context, () => DailyQuoteSectionModel());
    aiStudioSectionModel =
        createModel(context, () => AiStudioSectionModel());
    openChallengesSectionModel =
        createModel(context, () => OpenChallengesSectionModel());
    announcementItemModels1 =
        FlutterFlowDynamicModels(() => AnnouncementItemModel());
    announcementItemModels2 =
        FlutterFlowDynamicModels(() => AnnouncementItemModel());
    dailyStepLeaderBoardSoloModel =
        createModel(context, () => DailyStepLeaderBoardSoloModel());
    birthdayRowModel = createModel(context, () => BirthdayRowModel());
  }

  @override
  void dispose() {
    garminSubscription?.cancel();
    pageHeaderSectionModel.dispose();
    dailyQuoteSectionModel.dispose();
    aiStudioSectionModel.dispose();
    openChallengesSectionModel.dispose();
    expandableExpandableController?.dispose();
    announcementItemModels1.dispose();
    announcementItemModels2.dispose();
    dailyStepLeaderBoardSoloModel.dispose();
    birthdayRowModel.dispose();
  }
}
