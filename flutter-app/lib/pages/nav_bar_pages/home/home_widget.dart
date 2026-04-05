import '/auth/firebase_auth/auth_util.dart';
import '/components/challenges_page_body_widget.dart';
import '/components/feed_page_body_widget.dart';
import '/components/home_page_body_widget.dart';
import '/components/profile_page_body_widget.dart';
import '/components/scaffold/app_bar_container/app_bar_container_widget.dart';
import '/components/scaffold/drawer_content_component/drawer_content_component_widget.dart';
import '/components/scaffold/fab_action_dialogue/fab_action_dialogue_widget.dart';
import '/components/scaffold/floating_action_button_container/floating_action_button_container_widget.dart';
import '/components/scaffold/nav_bar_mobile/nav_bar_mobile_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart' as actions;
import '/flutter_flow/custom_functions.dart' as functions;
import 'package:aligned_dialog/aligned_dialog.dart';
import 'package:ff_theme/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'home_model.dart';
export 'home_model.dart';

class HomeWidget extends StatefulWidget {
  const HomeWidget({
    super.key,
    int? initialPageIndex,
  }) : initialPageIndex = initialPageIndex ?? 0;

  final int initialPageIndex;

  static String routeName = 'Home';
  static String routePath = '/home';

  @override
  State<HomeWidget> createState() => _HomeWidgetState();
}

class _HomeWidgetState extends State<HomeWidget> {
  late HomeModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomeModel());

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'Home'});
    // On page load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      if (RootPageContext.isInactiveRootPage(context)) {
        return;
      }
      logFirebaseEvent('HOME_PAGE_Home_ON_INIT_STATE');
      _model.currentVersion = await actions.getCurrentAppVersion();
      if (functions.isAppVersionOutdated(
          _model.currentVersion!, getRemoteConfigString('latest_version'))) {
        FFAppState().versionOutdated = true;
        safeSetState(() {});
      } else {
        FFAppState().versionOutdated = false;
        safeSetState(() {});
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<FFAppState>();

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: PopScope(
        canPop: false,
        child: Scaffold(
          key: scaffoldKey,
          backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
          floatingActionButton: Visibility(
            visible: _model.pageViewCurrentIndex != 3,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 60.0),
              child: FloatingActionButton(
                onPressed: () {
                  debugPrint('FloatingActionButton pressed ...');
                },
                backgroundColor: FlutterFlowTheme.of(context).primary,
                elevation: 8.0,
                child: Builder(
                  builder: (context) => wrapWithModel(
                    model: _model.floatingActionButtonContainerModel,
                    updateCallback: () => safeSetState(() {}),
                    child: FloatingActionButtonContainerWidget(
                      dialogueAction: () async {
                        logFirebaseEvent(
                            'HOME_PAGE_Container_n753dzyu_CALLBACK');
                        await showAlignedDialog(
                          context: context,
                          isGlobal: false,
                          avoidOverflow: true,
                          targetAnchor: const AlignmentDirectional(-1.0, -1.0)
                              .resolve(Directionality.of(context)),
                          followerAnchor: const AlignmentDirectional(-1.0, -1.0)
                              .resolve(Directionality.of(context)),
                          builder: (dialogContext) {
                            return Material(
                              color: Colors.transparent,
                              child: GestureDetector(
                                onTap: () {
                                  FocusScope.of(dialogContext).unfocus();
                                  FocusManager.instance.primaryFocus?.unfocus();
                                },
                                child: const FabActionDialogueWidget(),
                              ),
                            );
                          },
                        );

                        logFirebaseEvent('Home_FAB_Click');
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          endDrawer: Drawer(
            elevation: 16.0,
            child: wrapWithModel(
              model: _model.drawerContentComponentModel,
              updateCallback: () => safeSetState(() {}),
              child: const DrawerContentComponentWidget(),
            ),
          ),
          body: SafeArea(
            top: true,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    FlutterFlowTheme.of(context).gradientBGColor1,
                    FlutterFlowTheme.of(context).gradientBGColor2
                  ],
                  stops: const [0.0, 0.2],
                  begin: const AlignmentDirectional(0.98, -1.0),
                  end: const AlignmentDirectional(-0.98, 1.0),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.max,
                children: [
                  wrapWithModel(
                    model: _model.appBarContainerModel,
                    updateCallback: () => safeSetState(() {}),
                    child: AppBarContainerWidget(
                      action: () async {
                        logFirebaseEvent(
                            'HOME_PAGE_Container_smv40c5n_CALLBACK');
                        scaffoldKey.currentState!.openEndDrawer();
                      },
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      width: double.infinity,
                      height: 500.0,
                      child: PageView(
                        controller: _model.pageViewController ??=
                            PageController(
                                initialPage: max(
                                    0,
                                    min(
                                        valueOrDefault<int>(
                                          widget.initialPageIndex,
                                          0,
                                        ),
                                        3))),
                        onPageChanged: (_) async {
                          logFirebaseEvent(
                              'HOME_PageView_rdn9o442_ON_WIDGET_SWIPE');
                          if (_model.pageViewCurrentIndex == 0) {
                            FFAppState().currPage = 'Home';
                            FFAppState().currPageIndex = 0;
                            safeSetState(() {});
                          } else if (_model.pageViewCurrentIndex == 1) {
                            FFAppState().currPage = 'Feed';
                            FFAppState().currPageIndex = 1;
                            safeSetState(() {});
                          } else if (_model.pageViewCurrentIndex == 2) {
                            FFAppState().currPage = 'Challenges';
                            FFAppState().currPageIndex = 2;
                            safeSetState(() {});
                          } else if (_model.pageViewCurrentIndex == 3) {
                            FFAppState().currPage = 'Profile';
                            FFAppState().currPageIndex = 3;
                            safeSetState(() {});
                          } else {
                            FFAppState().currPage = 'Home';
                            FFAppState().currPageIndex = 0;
                            safeSetState(() {});
                          }
                        },
                        scrollDirection: Axis.horizontal,
                        children: [
                          wrapWithModel(
                            model: _model.homePageBodyModel,
                            updateCallback: () => safeSetState(() {}),
                            child: const HomePageBodyWidget(),
                          ),
                          wrapWithModel(
                            model: _model.feedPageBodyModel,
                            updateCallback: () => safeSetState(() {}),
                            child: const FeedPageBodyWidget(),
                          ),
                          wrapWithModel(
                            model: _model.challengesPageBodyModel,
                            updateCallback: () => safeSetState(() {}),
                            child: const ChallengesPageBodyWidget(),
                          ),
                          wrapWithModel(
                            model: _model.profilePageBodyModel,
                            updateCallback: () => safeSetState(() {}),
                            child: currentUserReference != null
                                ? ProfilePageBodyWidget(
                                    userRef: currentUserReference!,
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: const AlignmentDirectional(0.0, 1.0),
                    child: wrapWithModel(
                      model: _model.navBarMobileModel,
                      updateCallback: () => safeSetState(() {}),
                      child: Hero(
                        tag: 'navBar',
                        transitionOnUserGestures: true,
                        child: Material(
                          color: Colors.transparent,
                          child: NavBarMobileWidget(
                            navAction: (index, pageName) async {
                              logFirebaseEvent(
                                  'HOME_PAGE_Container_47pgo55p_CALLBACK');
                              if (_model.pageViewCurrentIndex != index) {
                                context.pushNamed(
                                  HomeWidget.routeName,
                                  queryParameters: {
                                    'initialPageIndex': serializeParam(
                                      index,
                                      ParamType.int,
                                    ),
                                  }.withoutNulls,
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
