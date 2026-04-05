import '/backend/api_requests/api_calls.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'login_form_widget.dart' show LoginFormWidget;
import 'package:flutter/material.dart';

class LoginFormModel extends FlutterFlowModel<LoginFormWidget> {
  ///  State fields for stateful widgets in this component.

  // State field(s) for TextField widget.
  FocusNode? textFieldFocusNode;
  TextEditingController? emailTextController;
  String? Function(BuildContext, String?)? emailTextControllerValidator;

  // Verification code value (no controller — PinCodeTextField manages its own)
  String codeValue = '';

  // Stores action output result for [Backend Call - API (Get Firebase Token)] action in Button widget.
  ApiCallResponse? firebaseTokenResult;

  // State machine
  String authState = 'idle'; // idle/checking/code_entry/verifying/verified/passkey_prompt/exchanging/error
  String? errorMessage;
  String? pendingEmail;
  bool isExistingUser = false;
  bool passkeysAvailable = false;
  int? attemptsRemaining;

  // Rate limiting
  DateTime? lastActionTime;
  static const actionCooldown = Duration(seconds: 3);

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    textFieldFocusNode?.dispose();
    emailTextController?.dispose();
  }
}
