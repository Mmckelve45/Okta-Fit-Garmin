import '/flutter_flow/flutter_flow_util.dart';
import 'package:ff_commons/api_requests/api_manager.dart';



export 'package:ff_commons/api_requests/api_manager.dart' show ApiCallResponse;


/// Start OktaFit Cloud Functions Group Code

class OktaFitCloudFunctionsGroup {
  static String getBaseUrl({
    String? idToken = '',
  }) =>
      'https://us-central1-okta-fit-trd5du.cloudfunctions.net';
  static Map<String, String> headers = {
    'Authorization': 'Bearer [idToken]',
  };
  static GetChallengersDailyStepsCall getChallengersDailyStepsCall =
      GetChallengersDailyStepsCall();
  static GenerateWorkoutChallengeImageCall generateWorkoutChallengeImageCall =
      GenerateWorkoutChallengeImageCall();
  static GetWorkoutChallengeParticipantsCall
      getWorkoutChallengeParticipantsCall =
      GetWorkoutChallengeParticipantsCall();
  static CalculateWorkoutChallengeWinningsCall
      calculateWorkoutChallengeWinningsCall =
      CalculateWorkoutChallengeWinningsCall();
  static CalculateSleepChallengeWinningsCall
      calculateSleepChallengeWinningsCall =
      CalculateSleepChallengeWinningsCall();
}

class GetChallengersDailyStepsCall {
  Future<ApiCallResponse> call({
    String? challengeId = '',
    String? userStepId = '',
    String? idToken = '',
  }) async {
    final baseUrl = OktaFitCloudFunctionsGroup.getBaseUrl(
      idToken: idToken,
    );

    final ffApiRequestBody = '''
{
  "challengeId": "${escapeStringForJson(challengeId)}",
  "userStepId": "${escapeStringForJson(userStepId)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'Get Challengers Daily Steps',
      apiUrl: '$baseUrl/getChallengeParticipantsDailySteps',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  int? totalParticipants(dynamic response) => castToType<int>(getJsonField(
        response,
        r'''$.totalParticipants''',
      ));
  List? participants(dynamic response) => getJsonField(
        response,
        r'''$.participants''',
        true,
      ) as List?;
}

class GenerateWorkoutChallengeImageCall {
  Future<ApiCallResponse> call({
    String? name = '',
    String? description = '',
    String? idToken = '',
  }) async {
    final baseUrl = OktaFitCloudFunctionsGroup.getBaseUrl(
      idToken: idToken,
    );

    final ffApiRequestBody = '''
{
  "name": "${escapeStringForJson(name)}",
  "description": "${escapeStringForJson(description)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'Generate Workout Challenge Image',
      apiUrl: '$baseUrl/generateWorkoutChallengeImage',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  dynamic imageUrl(dynamic response) => getJsonField(
        response,
        r'''$.imageUrl''',
      );
  dynamic blurHash(dynamic response) => getJsonField(
        response,
        r'''$.blurHash''',
      );
}

class GetWorkoutChallengeParticipantsCall {
  Future<ApiCallResponse> call({
    String? challengeId = '',
    String? idToken = '',
  }) async {
    final baseUrl = OktaFitCloudFunctionsGroup.getBaseUrl(
      idToken: idToken,
    );

    return ApiManager.instance.makeApiCall(
      callName: 'Get Workout Challenge Participants',
      apiUrl: '$baseUrl/getWorkoutChallengeParticipants',
      callType: ApiCallType.GET,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {
        'challengeId': challengeId,
      },
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  List? participants(dynamic response) => getJsonField(
        response,
        r'''$.participants''',
        true,
      ) as List?;
  bool? success(dynamic response) => castToType<bool>(getJsonField(
        response,
        r'''$.success''',
      ));
}

class CalculateWorkoutChallengeWinningsCall {
  Future<ApiCallResponse> call({
    String? challengeId = '',
    String? idToken = '',
  }) async {
    final baseUrl = OktaFitCloudFunctionsGroup.getBaseUrl(
      idToken: idToken,
    );

    final ffApiRequestBody = '''
{
  "challengeId": "${escapeStringForJson(challengeId)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'Calculate Workout Challenge Winnings',
      apiUrl: '$baseUrl/calculateWorkoutChallengeWinnings',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class CalculateSleepChallengeWinningsCall {
  Future<ApiCallResponse> call({
    String? challengeId = '',
    String? idToken = '',
  }) async {
    final baseUrl = OktaFitCloudFunctionsGroup.getBaseUrl(
      idToken: idToken,
    );

    final ffApiRequestBody = '''
{
  "challengeId": "${escapeStringForJson(challengeId)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'Calculate Sleep Challenge Winnings',
      apiUrl: '$baseUrl/calculateSleepChallengeWinnings',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

/// End OktaFit Cloud Functions Group Code

class GetPostsCall {
  static Future<ApiCallResponse> call({
    int? limit = 15,
    int? offset = 0,
    String? idToken = '',
  }) async {
    return ApiManager.instance.makeApiCall(
      callName: 'Get Posts',
      apiUrl:
          'https://getposts-kl7mpgvghq-uc.a.run.app/getPosts?limit=$limit&offset=$offset',
      callType: ApiCallType.GET,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  static List? posts(dynamic response) => getJsonField(
        response,
        r'''$.posts''',
        true,
      ) as List?;
  static List<String>? postType(dynamic response) => (getJsonField(
        response,
        r'''$.posts[:].postType''',
        true,
      ) as List?)
          ?.withoutNulls
          .map((x) => castToType<String>(x))
          .withoutNulls
          .toList();
  static bool? hasMore(dynamic response) => castToType<bool>(getJsonField(
        response,
        r'''$.pagination.hasMore''',
      ));
}

class AnalyzeVideoCall {
  static Future<ApiCallResponse> call({
    String? idToken = '',
    String? video = '',
    String? userMessage = '',
  }) async {
    final agentApiUrl = FFDevEnvironmentValues().agentApiUrl;
    final ffApiRequestBody = '''
{
  "videoUrl": "${escapeStringForJson(video)}",
  "userMessage": "${escapeStringForJson(userMessage)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'analyzeVideo',
      apiUrl: '$agentApiUrl/api/agents/analyze-video',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class GenerateWorkoutCall {
  static Future<ApiCallResponse> call({
    required String accessToken,
    required String prompt,
  }) async {
    final agentApiUrl = FFDevEnvironmentValues().agentApiUrl;
    final ffApiRequestBody = '''
{
  "prompt": "${escapeStringForJson(prompt)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'generateWorkout',
      apiUrl: '$agentApiUrl/api/agents/generate-workout',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class UpdateWorkoutCall {
  static Future<ApiCallResponse> call({
    required String accessToken,
    required String prompt,
  }) async {
    final agentApiUrl = FFDevEnvironmentValues().agentApiUrl;
    final ffApiRequestBody = '''
{
  "prompt": "${escapeStringForJson(prompt)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'updateWorkout',
      apiUrl: '$agentApiUrl/api/agents/generate-workout/update',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class FormatAnnouncementCall {
  static Future<ApiCallResponse> call({
    required String accessToken,
    required String message,
    String mode = 'announcement',
  }) async {
    final ffApiRequestBody = '''
{
  "message": "${escapeStringForJson(message)}",
  "mode": "$mode"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'formatAnnouncement',
      apiUrl: 'https://us-central1-okta-fit-trd5du.cloudfunctions.net/formatAnnouncement',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class CancelSubscriptionCall {
  static Future<ApiCallResponse> call({
    String? idToken = '',
  }) async {
    return ApiManager.instance.makeApiCall(
      callName: 'Cancel Subscription',
      apiUrl:
          'https://us-central1-okta-fit-trd5du.cloudfunctions.net/cancelSubscription',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class GetPostByIDCall {
  static Future<ApiCallResponse> call({
    String? postId = '',
    String? idToken = '',
  }) async {
    return ApiManager.instance.makeApiCall(
      callName: 'Get Post By ID',
      apiUrl:
          'https://us-central1-okta-fit-trd5du.cloudfunctions.net/getPostById?id=$postId',
      callType: ApiCallType.GET,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  static String? postType(dynamic response) => castToType<String>(getJsonField(
        response,
        r'''$.postType''',
      ));
}

class AnalyzeOktaFitWorkoutsInTimePeriodCall {
  static Future<ApiCallResponse> call({
    String? startDate = '',
    String? endDate = '',
    String? idToken = '',
  }) async {
    return ApiManager.instance.makeApiCall(
      callName: 'Analyze OktaFit Workouts in Time Period',
      apiUrl:
          'https://us-central1-okta-fit-trd5du.cloudfunctions.net/analyzeWordpressWorkouts?startDate=$startDate&endDate=$endDate',
      callType: ApiCallType.GET,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class CheckEmailCall {
  static Future<ApiCallResponse> call({
    required String email,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final ffApiRequestBody = '''
{
  "email": "${escapeStringForJson(normalizedEmail)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'Check Email',
      apiUrl:
          'https://us-central1-okta-fit-trd5du.cloudfunctions.net/checkEmail',
      callType: ApiCallType.POST,
      headers: {},
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  static String? status(dynamic response) => castToType<String>(getJsonField(
        response,
        r'''$.status''',
      ));
  static String? expiresAt(dynamic response) =>
      castToType<String>(getJsonField(
        response,
        r'''$.expiresAt''',
      ));
}

class VerifyEmailCodeCall {
  static Future<ApiCallResponse> call({
    required String email,
    required String code,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final ffApiRequestBody = '''
{
  "email": "${escapeStringForJson(normalizedEmail)}",
  "code": "${escapeStringForJson(code)}"
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'Verify Email Code',
      apiUrl:
          'https://us-central1-okta-fit-trd5du.cloudfunctions.net/verifyEmailCode',
      callType: ApiCallType.POST,
      headers: {},
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  static String? status(dynamic response) => castToType<String>(getJsonField(
        response,
        r'''$.status''',
      ));
  static int? attemptsRemaining(dynamic response) =>
      castToType<int>(getJsonField(
        response,
        r'''$.attemptsRemaining''',
      ));
}

class GetFirebaseTokenCall {
  static Future<ApiCallResponse> call({
    String? auth0Token = '',
  }) async {
    return ApiManager.instance.makeApiCall(
      callName: 'Get Firebase Token',
      apiUrl:
          'https://us-central1-okta-fit-trd5du.cloudfunctions.net/exchangeAuth0Token',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $auth0Token',
      },
      params: {},
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  static dynamic firebaseToken(dynamic response) => getJsonField(
        response,
        r'''$.token''',
      );
}

class SetFgaPermissionCall {
  static Future<ApiCallResponse> call({
    required String idToken,
    required String dataType,
    required bool allowed,
    bool? cibaRequired,
  }) async {
    final cibaField =
        cibaRequired != null ? ',\n  "cibaRequired": $cibaRequired' : '';
    final ffApiRequestBody = '''
{
  "dataType": "${escapeStringForJson(dataType)}",
  "allowed": $allowed$cibaField
}''';
    return ApiManager.instance.makeApiCall(
      callName: 'setFgaPermission',
      apiUrl:
          'https://us-central1-okta-fit-trd5du.cloudfunctions.net/setFgaPermission',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class GetFgaPermissionsCall {
  static Future<ApiCallResponse> call({
    required String idToken,
  }) async {
    const ffApiRequestBody = '{}';
    return ApiManager.instance.makeApiCall(
      callName: 'getFgaPermissions',
      apiUrl:
          'https://us-central1-okta-fit-trd5du.cloudfunctions.net/getFgaPermissions',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $idToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

/// ── Garmin Integration ──

class GarminConnectAccountCall {
  static Future<ApiCallResponse> call({
    required String accessToken,
    required String refreshToken,
  }) async {
    final agentApiUrl = FFDevEnvironmentValues().agentApiUrl;
    final ffApiRequestBody = jsonEncode({'refreshToken': refreshToken});
    return ApiManager.instance.makeApiCall(
      callName: 'garminConnectAccount',
      apiUrl: '$agentApiUrl/api/garmin/connect-account',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  static String? connectUrl(dynamic response) =>
      castToType<String>(getJsonField(
        response,
        r'''$.connectUrl''',
      ));
}

class GarminGetAuthorizeUrlCall {
  static Future<ApiCallResponse> call({
    required String accessToken,
  }) async {
    final agentApiUrl = FFDevEnvironmentValues().agentApiUrl;
    return ApiManager.instance.makeApiCall(
      callName: 'garminGetAuthorizeUrl',
      apiUrl: '$agentApiUrl/api/garmin/authorize-url',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
      params: {},
      bodyType: BodyType.NONE,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  static String? authorizeUrl(dynamic response) =>
      castToType<String>(getJsonField(
        response,
        r'''$.authorizeUrl''',
      ));
}

class GarminPushWorkoutCall {
  static Future<ApiCallResponse> call({
    required String accessToken,
    required Map<String, dynamic> workout,
  }) async {
    final agentApiUrl = FFDevEnvironmentValues().agentApiUrl;
    final ffApiRequestBody = jsonEncode({'workout': workout});
    return ApiManager.instance.makeApiCall(
      callName: 'garminPushWorkout',
      apiUrl: '$agentApiUrl/api/garmin/push-workout',
      callType: ApiCallType.POST,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }

  static bool? success(dynamic response) => castToType<bool>(getJsonField(
        response,
        r'''$.success''',
      ));
  static String? message(dynamic response) =>
      castToType<String>(getJsonField(
        response,
        r'''$.message''',
      ));
}

class GarminDisconnectCall {
  static Future<ApiCallResponse> call({
    required String accessToken,
  }) async {
    final agentApiUrl = FFDevEnvironmentValues().agentApiUrl;
    return ApiManager.instance.makeApiCall(
      callName: 'garminDisconnect',
      apiUrl: '$agentApiUrl/api/garmin/disconnect',
      callType: ApiCallType.DELETE,
      headers: {
        'Authorization': 'Bearer $accessToken',
      },
      params: {},
      bodyType: BodyType.NONE,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

String? escapeStringForJson(String? input) {
  if (input == null) {
    return null;
  }
  return input
      .replaceAll('\\', '\\\\')
      .replaceAll('"', '\\"')
      .replaceAll('\n', '\\n')
      .replaceAll('\t', '\\t');
}
