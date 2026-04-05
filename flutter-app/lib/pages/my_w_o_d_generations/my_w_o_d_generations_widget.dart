import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/backend/garmin_service.dart';
import '/components/scaffold/page_header_section/page_header_section_widget.dart';
import '/components/scaffold/page_header_with_back/page_header_with_back_widget.dart';
import '/components/workout_card_no_edit_widget.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:ff_theme/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'my_w_o_d_generations_model.dart';
export 'my_w_o_d_generations_model.dart';

class MyWODGenerationsWidget extends StatefulWidget {
  const MyWODGenerationsWidget({super.key});

  static String routeName = 'My_WOD_Generations';
  static String routePath = '/myWODGenerations';

  @override
  State<MyWODGenerationsWidget> createState() => _MyWODGenerationsWidgetState();
}

class _MyWODGenerationsWidgetState extends State<MyWODGenerationsWidget> {
  late MyWODGenerationsModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => MyWODGenerationsModel());

    logFirebaseEvent('screen_view',
        parameters: {'screen_name': 'My_WOD_Generations'});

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
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.max,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                  12.0, 0.0, 12.0, 12.0),
                              child: wrapWithModel(
                                model: _model.pageHeaderSectionModel,
                                updateCallback: () => safeSetState(() {}),
                                child: const PageHeaderSectionWidget(
                                  text1: 'My Workout',
                                  text2: 'Generations',
                                  description:
                                      'AI generated workouts that you saved.',
                                ),
                              ),
                            ),
                            PagedListView<DocumentSnapshot<Object?>?,
                                UserWorkoutsRecord>.separated(
                              pagingController: _model.setListViewController(
                                  UserWorkoutsRecord.collection(
                                          currentUserReference)
                                      .where(
                                        'scrapped',
                                        isEqualTo: false,
                                      )
                                      .orderBy('created_at', descending: true),
                                  parent: currentUserReference),
                              padding: const EdgeInsets.fromLTRB(
                                0,
                                0,
                                0,
                                24.0,
                              ),
                              primary: false,
                              shrinkWrap: true,
                              reverse: false,
                              scrollDirection: Axis.vertical,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12.0),
                              builderDelegate:
                                  PagedChildBuilderDelegate<UserWorkoutsRecord>(
                                // Customize what your widget looks like when it's loading the first page.
                                firstPageProgressIndicatorBuilder: (_) =>
                                    Center(
                                  child: SizedBox(
                                    width: 50.0,
                                    height: 50.0,
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        FlutterFlowTheme.of(context).primary,
                                      ),
                                    ),
                                  ),
                                ),
                                // Customize what your widget looks like when it's loading another page.
                                newPageProgressIndicatorBuilder: (_) => Center(
                                  child: SizedBox(
                                    width: 50.0,
                                    height: 50.0,
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        FlutterFlowTheme.of(context).primary,
                                      ),
                                    ),
                                  ),
                                ),

                                itemBuilder: (context, _, listViewIndex) {
                                  final listViewUserWorkoutsRecord = _model
                                      .listViewPagingController!
                                      .itemList![listViewIndex];
                                  return Padding(
                                    padding: const EdgeInsetsDirectional.fromSTEB(
                                        12.0, 0.0, 12.0, 0.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.max,
                                      children: [
                                        wrapWithModel(
                                          model: _model.workoutCardNoEditModels
                                              .getModel(
                                            listViewUserWorkoutsRecord
                                                .reference.id,
                                            listViewIndex,
                                          ),
                                          updateCallback: () =>
                                              safeSetState(() {}),
                                          child: WorkoutCardNoEditWidget(
                                            key: Key(
                                              'Keybgb_${listViewUserWorkoutsRecord.reference.id}',
                                            ),
                                            workout: WorkoutStruct(
                                              workoutType:
                                                  listViewUserWorkoutsRecord
                                                      .workoutType,
                                              durationMinutes:
                                                  listViewUserWorkoutsRecord
                                                      .durationMinutes,
                                              rounds: listViewUserWorkoutsRecord
                                                  .rounds,
                                              title: listViewUserWorkoutsRecord
                                                  .title,
                                              description:
                                                  listViewUserWorkoutsRecord
                                                      .description,
                                              exercises:
                                                  listViewUserWorkoutsRecord
                                                      .exercises,
                                              stimulus:
                                                  listViewUserWorkoutsRecord
                                                      .stimulus,
                                              coachNotes:
                                                  listViewUserWorkoutsRecord
                                                      .coachNotes,
                                            ),
                                            pushedToGarmin:
                                                listViewUserWorkoutsRecord
                                                        .pushedToGarmin ==
                                                    true,
                                            onPushToGarmin:
                                                _model.garminConnected
                                                    ? () async {
                                                        final success =
                                                            await GarminService
                                                                .pushWorkout(
                                                          context,
                                                          {
                                                            'workout_type':
                                                                listViewUserWorkoutsRecord
                                                                    .workoutType,
                                                            'duration_minutes':
                                                                listViewUserWorkoutsRecord
                                                                    .durationMinutes,
                                                            'rounds':
                                                                listViewUserWorkoutsRecord
                                                                    .rounds,
                                                            'title':
                                                                listViewUserWorkoutsRecord
                                                                    .title,
                                                            'description':
                                                                listViewUserWorkoutsRecord
                                                                    .description,
                                                            'stimulus':
                                                                listViewUserWorkoutsRecord
                                                                    .stimulus,
                                                            'coach_notes':
                                                                listViewUserWorkoutsRecord
                                                                    .coachNotes,
                                                            'exercises':
                                                                listViewUserWorkoutsRecord
                                                                    .exercises
                                                                    .map((e) =>
                                                                        e.toMap())
                                                                    .toList(),
                                                          },
                                                        );
                                                        if (success) {
                                                          await listViewUserWorkoutsRecord
                                                              .reference
                                                              .update({
                                                            'pushed_to_garmin':
                                                                true,
                                                          });
                                                        }
                                                      }
                                                    : null,
                                          ),
                                        ),
                                        if (listViewUserWorkoutsRecord
                                                .createdAt !=
                                            null)
                                          Align(
                                            alignment:
                                                const AlignmentDirectional(1.0, 0.0),
                                            child: Text(
                                              dateTimeFormat(
                                                  "relative",
                                                  listViewUserWorkoutsRecord
                                                      .createdAt!),
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .labelSmall
                                                  .override(
                                                    font: GoogleFonts.inter(
                                                      fontWeight:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .labelSmall
                                                              .fontWeight,
                                                      fontStyle:
                                                          FlutterFlowTheme.of(
                                                                  context)
                                                              .labelSmall
                                                              .fontStyle,
                                                    ),
                                                    letterSpacing: 0.0,
                                                    fontWeight:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .labelSmall
                                                            .fontWeight,
                                                    fontStyle:
                                                        FlutterFlowTheme.of(
                                                                context)
                                                            .labelSmall
                                                            .fontStyle,
                                                  ),
                                            ),
                                          ),
                                      ].divide(const SizedBox(height: 4.0)),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
