import '/auth/firebase_auth/auth_util.dart';
import '/backend/garmin_service.dart';
import '/components/admin/list_tile_primary/list_tile_primary_widget.dart';
import '/components/challenges/activity_tracker_integration_sheet/activity_tracker_integration_sheet_widget.dart';
import '/components/scaffold/feedback_dialogue/feedback_dialogue_widget.dart';
import '/components/scaffold/page_header_section/page_header_section_widget.dart';
import '/components/scaffold/page_header_with_back/page_header_with_back_widget.dart';
import '/components/scaffold/report_d_ialogue/report_d_ialogue_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:ff_theme/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'settings_page_model.dart';
export 'settings_page_model.dart';

class SettingsPageWidget extends StatefulWidget {
  const SettingsPageWidget({super.key});

  static String routeName = 'SettingsPage';
  static String routePath = '/settingsPage';

  @override
  State<SettingsPageWidget> createState() => _SettingsPageWidgetState();
}

class _SettingsPageWidgetState extends State<SettingsPageWidget> {
  late SettingsPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SettingsPageModel());

    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'SettingsPage'});

    // Listen for Garmin connection status
    final uid = currentUserUid;
    if (uid.isNotEmpty) {
      _model.garminSubscription =
          GarminService.connectionStream(uid).listen((connected) {
        if (_model.garminConnected != connected) {
          _model.garminConnected = connected;
          safeSetState(() {});
        }
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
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
                  model: _model.pageHeaderWithBackModel,
                  updateCallback: () => safeSetState(() {}),
                  child: PageHeaderWithBackWidget(
                    navAction: () async {},
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsetsDirectional.fromSTEB(12.0, 0.0, 12.0, 12.0),
                  child: wrapWithModel(
                    model: _model.pageHeaderSectionModel,
                    updateCallback: () => safeSetState(() {}),
                    child: const PageHeaderSectionWidget(
                      text1: 'More',
                      text2: 'Settings',
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(16.0, 0.0, 16.0, 0.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Builder(
                          builder: (context) => wrapWithModel(
                            model: _model.listTilePrimaryModel1,
                            updateCallback: () => safeSetState(() {}),
                            child: ListTilePrimaryWidget(
                              title: 'Submit Report',
                              subTitle:
                                  'Report a bug, behavior, user, or other',
                              navAction: () async {
                                logFirebaseEvent(
                                    'SETTINGS_Container_x5vrqttt_CALLBACK');
                                await showDialog(
                                  context: context,
                                  builder: (dialogContext) {
                                    return Dialog(
                                      elevation: 0,
                                      insetPadding: EdgeInsets.zero,
                                      backgroundColor: Colors.transparent,
                                      alignment: const AlignmentDirectional(0.0, 0.0)
                                          .resolve(Directionality.of(context)),
                                      child: GestureDetector(
                                        onTap: () {
                                          FocusScope.of(dialogContext)
                                              .unfocus();
                                          FocusManager.instance.primaryFocus
                                              ?.unfocus();
                                        },
                                        child: const ReportDIalogueWidget(),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                        Builder(
                          builder: (context) => wrapWithModel(
                            model: _model.listTilePrimaryModel2,
                            updateCallback: () => safeSetState(() {}),
                            child: ListTilePrimaryWidget(
                              title: 'Submit Feedback',
                              subTitle:
                                  'Tell us what you do or don\'t like and offer suggestions on making the platform better!',
                              navAction: () async {
                                logFirebaseEvent(
                                    'SETTINGS_Container_ym4ay2z8_CALLBACK');
                                await showDialog(
                                  context: context,
                                  builder: (dialogContext) {
                                    return Dialog(
                                      elevation: 0,
                                      insetPadding: EdgeInsets.zero,
                                      backgroundColor: Colors.transparent,
                                      alignment: const AlignmentDirectional(0.0, 0.0)
                                          .resolve(Directionality.of(context)),
                                      child: GestureDetector(
                                        onTap: () {
                                          FocusScope.of(dialogContext)
                                              .unfocus();
                                          FocusManager.instance.primaryFocus
                                              ?.unfocus();
                                        },
                                        child: const FeedbackDialogueWidget(),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                        wrapWithModel(
                          model: _model.listTilePrimaryModel3,
                          updateCallback: () => safeSetState(() {}),
                          child: ListTilePrimaryWidget(
                            title: 'Step Integration Help',
                            subTitle:
                                'Some tips to make sure your steps are being properly projected.',
                            navAction: () async {
                              logFirebaseEvent(
                                  'SETTINGS_Container_63xbil64_CALLBACK');
                              await showModalBottomSheet(
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                context: context,
                                builder: (context) {
                                  return GestureDetector(
                                    onTap: () {
                                      FocusScope.of(context).unfocus();
                                      FocusManager.instance.primaryFocus
                                          ?.unfocus();
                                    },
                                    child: Padding(
                                      padding: MediaQuery.viewInsetsOf(context),
                                      child:
                                          const ActivityTrackerIntegrationSheetWidget(),
                                    ),
                                  );
                                },
                              ).then((value) => safeSetState(() {}));
                            },
                          ),
                        ),
                        InkWell(
                          splashColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onTap: _model.garminLoading
                              ? null
                              : () async {
                                  logFirebaseEvent(
                                      'SETTINGS_Container_garmin_CALLBACK');
                                  if (_model.garminConnected) {
                                    final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (alertDialogContext) {
                                            return AlertDialog(
                                              title: const Text(
                                                  'Disconnect Garmin?'),
                                              content: const Text(
                                                  'You will no longer be able to push workouts to your Garmin watch.'),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          alertDialogContext,
                                                          false),
                                                  child: const Text('Cancel'),
                                                ),
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                          alertDialogContext,
                                                          true),
                                                  child:
                                                      const Text('Disconnect'),
                                                ),
                                              ],
                                            );
                                          },
                                        ) ??
                                        false;
                                    if (confirm && context.mounted) {
                                      _model.garminLoading = true;
                                      safeSetState(() {});
                                      await GarminService.disconnect(context);
                                      _model.garminLoading = false;
                                      safeSetState(() {});
                                    }
                                  } else {
                                    if (context.mounted) {
                                      _model.garminLoading = true;
                                      safeSetState(() {});
                                      await GarminService.connect(context);
                                      _model.garminLoading = false;
                                      safeSetState(() {});
                                    }
                                  }
                                },
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context)
                                  .secondaryBackground,
                              borderRadius: BorderRadius.circular(12.0),
                              border: Border.all(
                                color: _model.garminConnected
                                    ? FlutterFlowTheme.of(context)
                                        .success
                                        .withAlpha(80)
                                    : FlutterFlowTheme.of(context).alternate,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Icon(
                                    Icons.watch,
                                    color: _model.garminConnected
                                        ? FlutterFlowTheme.of(context).success
                                        : FlutterFlowTheme.of(context)
                                            .secondaryText,
                                    size: 28.0,
                                  ),
                                  const SizedBox(width: 12.0),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Garmin Connect',
                                          style: FlutterFlowTheme.of(context)
                                              .bodyLarge
                                              .copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const SizedBox(height: 2.0),
                                        Text(
                                          _model.garminLoading
                                              ? (_model.garminConnected
                                                  ? 'Disconnecting...'
                                                  : 'Connecting...')
                                              : (_model.garminConnected
                                                  ? 'Connected via Token Vault'
                                                  : 'Tap to connect your Garmin watch'),
                                          style: FlutterFlowTheme.of(context)
                                              .bodySmall
                                              .copyWith(
                                                color: _model.garminConnected
                                                    ? FlutterFlowTheme.of(
                                                            context)
                                                        .success
                                                    : FlutterFlowTheme.of(
                                                            context)
                                                        .secondaryText,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_model.garminLoading)
                                    SizedBox(
                                      width: 20.0,
                                      height: 20.0,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.0,
                                        color:
                                            FlutterFlowTheme.of(context).primary,
                                      ),
                                    )
                                  else if (_model.garminConnected)
                                    Icon(
                                      Icons.check_circle,
                                      color:
                                          FlutterFlowTheme.of(context).success,
                                      size: 22.0,
                                    )
                                  else
                                    Icon(
                                      Icons.arrow_forward_ios,
                                      color: FlutterFlowTheme.of(context)
                                          .secondaryText,
                                      size: 16.0,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        wrapWithModel(
                          model: _model.listTilePrimaryModel4,
                          updateCallback: () => safeSetState(() {}),
                          child: ListTilePrimaryWidget(
                            title: 'Delete Account',
                            subTitle:
                                'This will delete your account and all of your associated data.',
                            navAction: () async {
                              logFirebaseEvent(
                                  'SETTINGS_Container_c4oqfd80_CALLBACK');
                              var confirmDialogResponse =
                                  await showDialog<bool>(
                                        context: context,
                                        builder: (alertDialogContext) {
                                          return AlertDialog(
                                            title: const Text('Delete Account?'),
                                            content: const Text(
                                                'Are you sure you want to delete your account?  This can not be recovered.'),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(
                                                    alertDialogContext, false),
                                                child: const Text('Cancel'),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(
                                                    alertDialogContext, true),
                                                child: const Text('Confirm'),
                                              ),
                                            ],
                                          );
                                        },
                                      ) ??
                                      false;
                              if (confirmDialogResponse) {
                                await authManager.deleteUser(context);

                                context.goNamed(AuthPageWidget.routeName);
                              }
                            },
                          ),
                        ),
                      ].divide(const SizedBox(height: 16.0)),
                    ),
                  ),
                ),
              ].addToEnd(const SizedBox(height: 24.0)),
            ),
          ),
        ),
      ),
    );
  }
}
