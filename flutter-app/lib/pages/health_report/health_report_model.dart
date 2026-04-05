import 'dart:async';

import 'package:flutter/material.dart';

import '/flutter_flow/flutter_flow_model.dart';
import 'health_report_widget.dart';

class HealthReportModel extends FlutterFlowModel<HealthReportWidget> {
  List<Map<String, dynamic>> steps = [];
  String? errorMessage;
  bool reportReady = false;
  bool isStreaming = false;
  StreamSubscription<Map<String, dynamic>>? reportSub;

  // Structured data from SSE 'data' event
  Map<String, dynamic>? stats;

  // AI insights from SSE 'insights' event
  Map<String, dynamic>? insights;

  // Fresh workout data (set on regenerate)
  List<Map<String, dynamic>>? workouts;

  // Track active CIBA approval requests from SSE step events
  String? pendingCibaDataType;
  bool cibaApprovalVisible = false;
  String? pendingCibaAuthReqId;
  String? pendingCibaBindingMessage;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    reportSub?.cancel();
  }
}
