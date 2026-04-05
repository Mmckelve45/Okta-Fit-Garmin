import '/auth/firebase_auth/auth_util.dart';
import '/auth/auth0_service.dart';
import '/backend/api_requests/api_calls.dart';
import '/backend/backend.dart';
import '/backend/schema/enums/enums.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/index.dart';
import 'package:auth0_flutter_auth/auth0_flutter_auth.dart';
import 'package:camelback_crossfit_design_system_xjikad/custom_code/actions/index.dart'
    as camelback_crossfit_design_system_xjikad_actions;
import 'package:ff_theme/flutter_flow/flutter_flow_theme.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'login_form_model.dart';
export 'login_form_model.dart';

class LoginFormWidget extends StatefulWidget {
  const LoginFormWidget({
    super.key,
    required this.showForm,
  });

  final Future Function()? showForm;

  @override
  State<LoginFormWidget> createState() => _LoginFormWidgetState();
}

class _LoginFormWidgetState extends State<LoginFormWidget> {
  late LoginFormModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => LoginFormModel());

    _model.emailTextController ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();

    _model.emailTextControllerValidator = (context, val) {
      if (val == null || val.trim().isEmpty) {
        return 'Email is required';
      }
      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(val.trim())) {
        return 'Please enter a valid email address';
      }
      return null;
    };

    // Check passkey availability
    Auth0Service.instance.isPasskeysAvailable().then((available) {
      if (mounted) {
        setState(() => _model.passkeysAvailable = available);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();
    super.dispose();
  }

  // ── Helpers ──

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: FlutterFlowTheme.of(context).bodyMedium.override(
            font: GoogleFonts.inter(
              fontWeight:
                  FlutterFlowTheme.of(context).bodyMedium.fontWeight,
              fontStyle:
                  FlutterFlowTheme.of(context).bodyMedium.fontStyle,
            ),
            color: FlutterFlowTheme.of(context).secondaryText,
            letterSpacing: 0.0,
            fontWeight:
                FlutterFlowTheme.of(context).bodyMedium.fontWeight,
            fontStyle:
                FlutterFlowTheme.of(context).bodyMedium.fontStyle,
          ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: FlutterFlowTheme.of(context).alternate,
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(8.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: FlutterFlowTheme.of(context).primary,
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(8.0),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: FlutterFlowTheme.of(context).error,
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(8.0),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: FlutterFlowTheme.of(context).error,
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(8.0),
      ),
      filled: true,
      fillColor: FlutterFlowTheme.of(context).loadingSkeleton,
      contentPadding:
          const EdgeInsetsDirectional.fromSTEB(16.0, 16.0, 16.0, 16.0),
      prefixIcon: Icon(
        icon,
        color: FlutterFlowTheme.of(context).secondaryText,
        size: 20.0,
      ),
    );
  }

  TextStyle get _fieldTextStyle =>
      FlutterFlowTheme.of(context).bodyMedium.override(
            font: GoogleFonts.inter(
              fontWeight:
                  FlutterFlowTheme.of(context).bodyMedium.fontWeight,
              fontStyle:
                  FlutterFlowTheme.of(context).bodyMedium.fontStyle,
            ),
            color: FlutterFlowTheme.of(context).primaryText,
            letterSpacing: 0.0,
            fontWeight:
                FlutterFlowTheme.of(context).bodyMedium.fontWeight,
            fontStyle:
                FlutterFlowTheme.of(context).bodyMedium.fontStyle,
          );

  FFButtonOptions get _primaryButtonOptions => FFButtonOptions(
        width: double.infinity,
        height: 45.0,
        padding: const EdgeInsets.all(8.0),
        iconPadding:
            const EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
        color: FlutterFlowTheme.of(context).primary,
        textStyle: FlutterFlowTheme.of(context).titleSmall.override(
              font: GoogleFonts.albertSans(
                fontWeight: FontWeight.bold,
                fontStyle:
                    FlutterFlowTheme.of(context).titleSmall.fontStyle,
              ),
              color: FlutterFlowTheme.of(context).allWhite,
              letterSpacing: 0.0,
              fontWeight: FontWeight.bold,
              fontStyle:
                  FlutterFlowTheme.of(context).titleSmall.fontStyle,
            ),
        elevation: 0.0,
        borderSide: const BorderSide(
          color: Colors.transparent,
          width: 1.0,
        ),
        borderRadius: BorderRadius.circular(8.0),
      );

  // ── Token exchange + navigation (shared by all auth paths) ──

  Future<void> _exchangeAndNavigate(Credentials credentials) async {
    setState(() => _model.authState = 'exchanging');

    // Step 2: Exchange Auth0 token for Firebase custom token
    debugPrint('[LOGIN] Exchanging token...');
    _model.firebaseTokenResult = await GetFirebaseTokenCall.call(
      auth0Token: credentials.accessToken,
    );

    if (!(_model.firebaseTokenResult?.succeeded ?? false)) {
      debugPrint('[LOGIN] Token exchange failed');
      await camelback_crossfit_design_system_xjikad_actions
          .showToastNotification(context, 'Token Exchange Failed', 'error');
      setState(() {
        _model.authState = 'error';
        _model.errorMessage = 'Token exchange failed. Please try again.';
      });
      return;
    }

    // Step 3: Sign into Firebase
    final firebaseToken = GetFirebaseTokenCall.firebaseToken(
      (_model.firebaseTokenResult?.jsonBody ?? ''),
    ).toString();
    GoRouter.of(context).prepareAuthEvent();
    final user = await authManager.signInWithJwtToken(context, firebaseToken);
    if (user == null) {
      debugPrint('[LOGIN] signInWithJwtToken returned null');
      setState(() {
        _model.authState = 'error';
        _model.errorMessage = 'Firebase sign-in failed. Please try again.';
      });
      return;
    }

    // Step 4a: Backfill email from Auth0 if missing
    final auth0Email = credentials.user?.email;
    if (auth0Email != null &&
        auth0Email.isNotEmpty &&
        (currentUserDocument?.email == null ||
            currentUserDocument!.email.isEmpty)) {
      await currentUserReference!
          .update(createUsersRecordData(email: auth0Email));
    }

    // Step 5: Navigate based on user state
    if (currentUserDisplayName != '') {
      context.goNamedAuth(
        HomeWidget.routeName,
        context.mounted,
        queryParameters: {
          'initialPageIndex': serializeParam(
            FFAppConstants.homeIndex,
            ParamType.int,
          ),
        }.withoutNulls,
      );
    } else {
      context.pushNamedAuth(OnboardingWidget.routeName, context.mounted);
    }

    FFAppState().currPage = 'Home';
    FFAppState().currPageIndex = FFAppConstants.homeIndex;
    safeSetState(() {});
  }

  // ── Auth helpers ──

  /// Returns true if the exception is a user cancellation.
  bool _isCancellation(Object e) {
    if (e is PasskeyException && e.isCancelled) return true;
    final msg = e.toString();
    return msg.contains('CANCELLED') ||
        msg.contains('user_cancelled') ||
        msg.contains('a0.session.user_cancelled');
  }

  /// Maps raw Auth0/network exceptions to user-friendly messages.
  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('endpoint_disabled')) {
      return 'Passkey login is not yet available. Please try again shortly.';
    }
    if (msg.contains('not_available') || (e is PasskeyException && e.isNotAvailable)) {
      return 'Passkeys are not supported on this device.';
    }
    if (msg.contains('too_many_requests') || msg.contains('rate_limit')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (msg.contains('network') || msg.contains('SocketException')) {
      return 'Network error. Please check your connection and try again.';
    }
    if (msg.contains('not_approved')) {
      return 'Email verification expired. Please try again.';
    }
    return 'Something went wrong. Please try again.';
  }

  /// Universal Login — works for both existing and new users.
  /// Auth0 will present passkey enrollment/login within the browser sheet.
  /// Note: login_hint + screen_hint=signup together triggers a password prompt
  /// error on passkey-only database connections, so they must be mutually exclusive:
  ///   - New user:      screenHint='signup' (no loginHint) → signup tab
  ///   - Existing user: loginHint=email (no screenHint) → pre-filled login
  Future<void> _loginWithUniversalLogin({
    String? loginHint,
    String? screenHint,
  }) async {
    setState(() => _model.authState = 'passkey_prompt');
    try {
      final credentials = await Auth0Service.instance.login(
        loginHint: loginHint,
        screenHint: screenHint,
      );
      await _exchangeAndNavigate(credentials);
    } catch (e) {
      debugPrint('[LOGIN] Universal Login error: $e');
      if (!mounted) return;
      if (_isCancellation(e)) {
        setState(() => _model.authState =
            _model.isExistingUser ? 'idle' : 'verified');
        return;
      }
      setState(() {
        _model.authState = 'error';
        _model.errorMessage = _friendlyError(e);
      });
    }
  }

  // ── Native passkeys (reserved for when Early Access is granted) ──

  Future<void> _loginExistingUserNative() async {
    setState(() => _model.authState = 'passkey_prompt');
    try {
      final credentials = await Auth0Service.instance.loginWithPasskey();
      await _exchangeAndNavigate(credentials);
    } on PasskeyException catch (e) {
      if (e.isCancelled) {
        setState(() => _model.authState = 'idle');
        return;
      }
      debugPrint('[LOGIN] Passkey login failed: $e');
      rethrow;
    }
  }

  Future<void> _signupNewUserNative(String email) async {
    setState(() => _model.authState = 'passkey_prompt');
    try {
      final credentials = await Auth0Service.instance.signupWithPasskey(email);
      await _exchangeAndNavigate(credentials);
    } on PasskeyException catch (e) {
      if (e.isCancelled) {
        setState(() => _model.authState = 'verified');
        return;
      }
      debugPrint('[LOGIN] Passkey signup failed: $e');
      rethrow;
    }
  }

  // ── Handlers ──

  /// Returns true if the cooldown period has not elapsed since the last action.
  bool _isThrottled() {
    final now = DateTime.now();
    if (_model.lastActionTime != null &&
        now.difference(_model.lastActionTime!) < LoginFormModel.actionCooldown) {
      return true;
    }
    _model.lastActionTime = now;
    return false;
  }

  Future<void> _onContinue() async {
    // Validate email field (shows inline error on the TextFormField)
    final isValid = _model.emailTextControllerValidator
            ?.call(context, _model.emailTextController?.text) ==
        null;
    if (!isValid) {
      // Trigger form validation display
      safeSetState(() {});
      return;
    }

    final email = _model.emailTextController?.text.trim().toLowerCase() ?? '';
    if (email.isEmpty || _isThrottled()) return;

    FocusScope.of(context).unfocus();
    logFirebaseEvent('LOGIN_FORM_COMP_CONTINUE_BTN_ON_TAP');

    setState(() {
      _model.authState = 'checking';
      _model.pendingEmail = email;
      _model.errorMessage = null;
    });

    try {
      final response = await CheckEmailCall.call(email: email);
      if (!(response.succeeded)) {
        setState(() {
          _model.authState = 'error';
          _model.errorMessage = 'Could not check email. Please try again.';
        });
        return;
      }

      // Handle 429 rate limit before checking status
      if (response.statusCode == 429) {
        setState(() {
          _model.authState = 'error';
          _model.errorMessage =
              'Too many requests. Please wait a moment and try again.';
        });
        return;
      }

      final status = CheckEmailCall.status(response.jsonBody);

      switch (status) {
        case 'existing':
          _model.isExistingUser = true;
          await _loginWithUniversalLogin(loginHint: email);
          break;
        case 'verification_sent':
        case 'pending':
          setState(() => _model.authState = 'code_entry');
          break;
        case 'denied':
          setState(() {
            _model.authState = 'error';
            _model.errorMessage =
                'Please use your work email to sign in.';
          });
          break;
        default:
          setState(() {
            _model.authState = 'error';
            _model.errorMessage = 'Unexpected response. Please try again.';
          });
      }
    } catch (e) {
      debugPrint('[LOGIN] _onContinue error: $e');
      if (_isCancellation(e)) {
        setState(() => _model.authState = 'idle');
        return;
      }
      setState(() {
        _model.authState = 'error';
        _model.errorMessage = _friendlyError(e);
      });
    }
  }

  Future<void> _onVerify() async {
    final code = _model.codeValue.trim();
    if (code.isEmpty || _isThrottled()) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _model.authState = 'verifying';
      _model.errorMessage = null;
    });

    try {
      final response = await VerifyEmailCodeCall.call(
        email: _model.pendingEmail!,
        code: code,
      );

      if (!(response.succeeded)) {
        setState(() {
          _model.authState = 'code_entry';
          _model.errorMessage = 'Verification failed. Please try again.';
        });
        return;
      }

      final status = VerifyEmailCodeCall.status(response.jsonBody);

      switch (status) {
        case 'verified':
          _model.isExistingUser = false;
          setState(() => _model.authState = 'verified');
          break;
        case 'invalid':
          final remaining =
              VerifyEmailCodeCall.attemptsRemaining(response.jsonBody);
          setState(() {
            _model.authState = 'code_entry';
            _model.attemptsRemaining = remaining;
            _model.errorMessage =
                'Invalid code. ${remaining ?? 0} attempt${remaining == 1 ? '' : 's'} remaining.';
          });
          break;
        case 'locked':
          setState(() {
            _model.authState = 'error';
            _model.errorMessage =
                'Too many failed attempts. Please request a new code.';
          });
          break;
        case 'expired':
          setState(() {
            _model.authState = 'error';
            _model.errorMessage =
                'Verification code expired. Please request a new code.';
          });
          break;
        default:
          setState(() {
            _model.authState = 'code_entry';
            _model.errorMessage = 'Unexpected response. Please try again.';
          });
      }
    } catch (e) {
      debugPrint('[LOGIN] _onVerify error: $e');
      if (_isCancellation(e)) {
        setState(() => _model.authState = 'code_entry');
        return;
      }
      setState(() {
        _model.authState = 'error';
        _model.errorMessage = _friendlyError(e);
      });
    }
  }

  Future<void> _onResendCode() async {
    if (_isThrottled()) return;

    final email = _model.pendingEmail ?? _model.emailTextController?.text.trim().toLowerCase() ?? '';
    if (email.isEmpty) return;

    setState(() {
      _model.authState = 'checking';
      _model.errorMessage = null;
      _model.attemptsRemaining = null;
    });

    try {
      final response = await CheckEmailCall.call(email: email);
      if (!mounted) return;

      if (response.statusCode == 429) {
        setState(() {
          _model.authState = 'error';
          _model.errorMessage = 'Too many requests. Please wait a moment and try again.';
        });
        return;
      }

      _model.codeValue = '';
      setState(() {
        _model.authState = 'code_entry';
        _model.errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _model.authState = 'error';
        _model.errorMessage = _friendlyError(e);
      });
    }
  }

  void _onUseDifferentEmail() {
    _model.emailTextController ??= TextEditingController();
    _model.textFieldFocusNode ??= FocusNode();
    _model.codeValue = '';
    setState(() {
      _model.authState = 'idle';
      _model.pendingEmail = null;
      _model.errorMessage = null;
      _model.attemptsRemaining = null;
    });
  }

  // ── Build ──

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: FlutterFlowTheme.of(context).gradientBGColor2,
          boxShadow: [
            BoxShadow(
              blurRadius: 4.0,
              color: FlutterFlowTheme.of(context).shadowLight,
              offset: const Offset(0.0, 2.0),
            )
          ],
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_model.authState) {
      case 'idle':
        return _buildIdleState();
      case 'checking':
        return _buildLoadingState('Checking...');
      case 'code_entry':
        return _buildCodeEntryState();
      case 'verified':
        return _buildVerifiedState();
      case 'verifying':
        return _buildLoadingState('Verifying...');
      case 'passkey_prompt':
        return _buildLoadingState('Authenticating...');
      case 'exchanging':
        return _buildLoadingState('Setting up your account...');
      case 'error':
        return _buildErrorState();
      default:
        return _buildIdleState();
    }
  }

  Widget _buildIdleState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          controller: _model.emailTextController,
          focusNode: _model.textFieldFocusNode,
          autofocus: false,
          obscureText: false,
          decoration: _inputDecoration(hint: 'Email', icon: Icons.email),
          style: _fieldTextStyle,
          keyboardType: TextInputType.emailAddress,
          cursorColor: FlutterFlowTheme.of(context).allWhite,
          validator:
              _model.emailTextControllerValidator.asValidator(context),
        ),
        const SizedBox(height: 16.0),
        FFButtonWidget(
          onPressed: _onContinue,
          text: 'CONTINUE',
          options: _primaryButtonOptions,
        ),
      ],
    );
  }

  Widget _buildCodeEntryState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Read-only email field
        TextFormField(
          controller: _model.emailTextController,
          focusNode: null,
          autofocus: false,
          readOnly: true,
          obscureText: false,
          decoration: _inputDecoration(hint: 'Email', icon: Icons.email),
          style: _fieldTextStyle,
        ),
        const SizedBox(height: 12.0),
        Text(
          'Enter the 6-digit code sent to your email',
          style: FlutterFlowTheme.of(context).bodySmall.override(
                font: GoogleFonts.inter(
                  fontWeight:
                      FlutterFlowTheme.of(context).bodySmall.fontWeight,
                  fontStyle:
                      FlutterFlowTheme.of(context).bodySmall.fontStyle,
                ),
                color: FlutterFlowTheme.of(context).secondaryText,
                letterSpacing: 0.0,
              ),
        ),
        const SizedBox(height: 16.0),
        // Pin code input — no external controller to avoid disposed-controller bugs
        PinCodeTextField(
          key: ValueKey('pin_${_model.pendingEmail}'),
          appContext: context,
          length: 6,
          autoFocus: true,
          keyboardType: TextInputType.number,
          animationType: AnimationType.fade,
          animationDuration: const Duration(milliseconds: 150),
          enableActiveFill: true,
          cursorColor: FlutterFlowTheme.of(context).allWhite,
          textStyle: FlutterFlowTheme.of(context).headlineSmall.override(
                font: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                ),
                color: FlutterFlowTheme.of(context).primaryText,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w600,
              ),
          pinTheme: PinTheme(
            shape: PinCodeFieldShape.box,
            borderRadius: BorderRadius.circular(8.0),
            fieldHeight: 50.0,
            fieldWidth: 44.0,
            activeFillColor: FlutterFlowTheme.of(context).loadingSkeleton,
            inactiveFillColor: FlutterFlowTheme.of(context).loadingSkeleton,
            selectedFillColor: FlutterFlowTheme.of(context).loadingSkeleton,
            activeColor: FlutterFlowTheme.of(context).primary,
            inactiveColor: FlutterFlowTheme.of(context).alternate,
            selectedColor: FlutterFlowTheme.of(context).primary,
          ),
          onChanged: (value) => _model.codeValue = value,
          onCompleted: (_) => _onVerify(),
        ),
        if (_model.errorMessage != null) ...[
          const SizedBox(height: 8.0),
          Text(
            _model.errorMessage!,
            style: FlutterFlowTheme.of(context).bodySmall.override(
                  font: GoogleFonts.inter(
                    fontWeight:
                        FlutterFlowTheme.of(context).bodySmall.fontWeight,
                    fontStyle:
                        FlutterFlowTheme.of(context).bodySmall.fontStyle,
                  ),
                  color: FlutterFlowTheme.of(context).error,
                  letterSpacing: 0.0,
                ),
          ),
        ],
        const SizedBox(height: 16.0),
        FFButtonWidget(
          onPressed: _onVerify,
          text: 'VERIFY',
          options: _primaryButtonOptions,
        ),
        const SizedBox(height: 12.0),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: _onResendCode,
              child: Text(
                'Resend Code',
                style: FlutterFlowTheme.of(context).bodySmall.override(
                      font: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontStyle:
                            FlutterFlowTheme.of(context).bodySmall.fontStyle,
                      ),
                      color: FlutterFlowTheme.of(context).primary,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            GestureDetector(
              onTap: _onUseDifferentEmail,
              child: Text(
                'Use different email',
                style: FlutterFlowTheme.of(context).bodySmall.override(
                      font: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontStyle:
                            FlutterFlowTheme.of(context).bodySmall.fontStyle,
                      ),
                      color: FlutterFlowTheme.of(context).secondaryText,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVerifiedState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.check_circle_outline,
          color: FlutterFlowTheme.of(context).primary,
          size: 40.0,
        ),
        const SizedBox(height: 12.0),
        Text(
          'Email verified!',
          style: FlutterFlowTheme.of(context).titleSmall.override(
                font: GoogleFonts.albertSans(
                  fontWeight: FontWeight.bold,
                ),
                color: FlutterFlowTheme.of(context).primaryText,
                letterSpacing: 0.0,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 4.0),
        Text(
          'Create your account to get started.',
          style: FlutterFlowTheme.of(context).bodySmall.override(
                font: GoogleFonts.inter(
                  fontWeight:
                      FlutterFlowTheme.of(context).bodySmall.fontWeight,
                  fontStyle:
                      FlutterFlowTheme.of(context).bodySmall.fontStyle,
                ),
                color: FlutterFlowTheme.of(context).secondaryText,
                letterSpacing: 0.0,
              ),
        ),
        const SizedBox(height: 20.0),
        FFButtonWidget(
          onPressed: () =>
              _loginWithUniversalLogin(screenHint: 'signup'),
          text: 'CREATE ACCOUNT',
          options: _primaryButtonOptions,
        ),
        const SizedBox(height: 12.0),
        // Native passkey button — disabled until Early Access is granted
        Opacity(
          opacity: 0.4,
          child: Column(
            children: [
              FFButtonWidget(
                onPressed: null,
                text: 'NATIVE PASSKEY SIGN IN',
                options: _primaryButtonOptions,
              ),
              const SizedBox(height: 4.0),
              Text(
                'Coming soon',
                style: FlutterFlowTheme.of(context).labelSmall.override(
                      font: GoogleFonts.inter(
                        fontWeight:
                            FlutterFlowTheme.of(context).labelSmall.fontWeight,
                        fontStyle:
                            FlutterFlowTheme.of(context).labelSmall.fontStyle,
                      ),
                      color: FlutterFlowTheme.of(context).secondaryText,
                      letterSpacing: 0.0,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState(String message) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16.0),
        SizedBox(
          width: 32.0,
          height: 32.0,
          child: CircularProgressIndicator(
            strokeWidth: 3.0,
            color: FlutterFlowTheme.of(context).primary,
          ),
        ),
        const SizedBox(height: 16.0),
        Text(
          message,
          style: FlutterFlowTheme.of(context).bodyMedium.override(
                font: GoogleFonts.inter(
                  fontWeight:
                      FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                  fontStyle:
                      FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                ),
                color: FlutterFlowTheme.of(context).secondaryText,
                letterSpacing: 0.0,
              ),
        ),
        const SizedBox(height: 16.0),
      ],
    );
  }

  Widget _buildErrorState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 8.0),
        Icon(
          Icons.error_outline,
          color: FlutterFlowTheme.of(context).error,
          size: 40.0,
        ),
        const SizedBox(height: 12.0),
        Text(
          _model.errorMessage ?? 'Something went wrong.',
          textAlign: TextAlign.center,
          style: FlutterFlowTheme.of(context).bodyMedium.override(
                font: GoogleFonts.inter(
                  fontWeight:
                      FlutterFlowTheme.of(context).bodyMedium.fontWeight,
                  fontStyle:
                      FlutterFlowTheme.of(context).bodyMedium.fontStyle,
                ),
                color: FlutterFlowTheme.of(context).primaryText,
                letterSpacing: 0.0,
              ),
        ),
        const SizedBox(height: 16.0),
        FFButtonWidget(
          onPressed: () {
            _model.emailTextController ??= TextEditingController();
            _model.textFieldFocusNode ??= FocusNode();
            _model.codeValue = '';
            setState(() {
              _model.authState = 'idle';
              _model.errorMessage = null;
              _model.attemptsRemaining = null;
            });
          },
          text: 'TRY AGAIN',
          options: _primaryButtonOptions,
        ),
      ],
    );
  }
}
