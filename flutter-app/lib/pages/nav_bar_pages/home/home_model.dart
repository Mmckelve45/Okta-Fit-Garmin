import '/components/challenges_page_body_widget.dart';
import '/components/feed_page_body_widget.dart';
import '/components/home_page_body_widget.dart';
import '/components/profile_page_body_widget.dart';
import '/components/scaffold/app_bar_container/app_bar_container_widget.dart';
import '/components/scaffold/drawer_content_component/drawer_content_component_widget.dart';
import '/components/scaffold/floating_action_button_container/floating_action_button_container_widget.dart';
import '/components/scaffold/nav_bar_mobile/nav_bar_mobile_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'home_widget.dart' show HomeWidget;
import 'package:flutter/material.dart';

class HomeModel extends FlutterFlowModel<HomeWidget> {
  ///  State fields for stateful widgets in this page.

  // Stores action output result for [Custom Action - getCurrentAppVersion] action in Home widget.
  String? currentVersion;
  // Model for AppBarContainer component.
  late AppBarContainerModel appBarContainerModel;
  // State field(s) for PageView widget.
  PageController? pageViewController;

  int get pageViewCurrentIndex => pageViewController != null &&
          pageViewController!.hasClients &&
          pageViewController!.page != null
      ? pageViewController!.page!.round()
      : 0;
  // Model for HomePageBody component.
  late HomePageBodyModel homePageBodyModel;
  // Model for FeedPageBody component.
  late FeedPageBodyModel feedPageBodyModel;
  // Model for ChallengesPageBody component.
  late ChallengesPageBodyModel challengesPageBodyModel;
  // Model for ProfilePageBody component.
  late ProfilePageBodyModel profilePageBodyModel;
  // Model for NavBarMobile component.
  late NavBarMobileModel navBarMobileModel;
  // Model for DrawerContentComponent component.
  late DrawerContentComponentModel drawerContentComponentModel;
  // Model for FloatingActionButtonContainer component.
  late FloatingActionButtonContainerModel floatingActionButtonContainerModel;

  @override
  void initState(BuildContext context) {
    appBarContainerModel = createModel(context, () => AppBarContainerModel());
    homePageBodyModel = createModel(context, () => HomePageBodyModel());
    feedPageBodyModel = createModel(context, () => FeedPageBodyModel());
    challengesPageBodyModel =
        createModel(context, () => ChallengesPageBodyModel());
    profilePageBodyModel = createModel(context, () => ProfilePageBodyModel());
    navBarMobileModel = createModel(context, () => NavBarMobileModel());
    drawerContentComponentModel =
        createModel(context, () => DrawerContentComponentModel());
    floatingActionButtonContainerModel =
        createModel(context, () => FloatingActionButtonContainerModel());
  }

  @override
  void dispose() {
    appBarContainerModel.dispose();
    homePageBodyModel.dispose();
    feedPageBodyModel.dispose();
    challengesPageBodyModel.dispose();
    profilePageBodyModel.dispose();
    navBarMobileModel.dispose();
    drawerContentComponentModel.dispose();
    floatingActionButtonContainerModel.dispose();
  }
}
