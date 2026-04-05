import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:camelback_crossfit_design_system_xjikad/custom_code/actions/index.dart'
    as camelback_actions;
import '/auth/auth0_service.dart';
import '/backend/api_requests/api_calls.dart';

class GarminService {
  GarminService._();

  /// Stream of Garmin connection status from Firestore.
  static Stream<bool> connectionStream(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('user_integrations')
        .doc('garmin')
        .snapshots()
        .map((snapshot) => snapshot.data()?['connected'] == true);
  }

  /// Initiate Garmin connection via Auth0 Connected Accounts (Token Vault).
  /// Sends refresh token to backend, which initiates the Connected Accounts
  /// flow and returns a connect URL. Opens browser for Garmin consent.
  /// Tokens are stored in Auth0 Token Vault, retrieved via federated token exchange.
  ///
  /// BACKUP: Direct OAuth flow via GarminGetAuthorizeUrlCall (stores tokens in Firestore).
  /// To use backup, replace GarminConnectAccountCall with GarminGetAuthorizeUrlCall
  /// and remove the refreshToken logic.
  static Future<void> connect(BuildContext context) async {
    try {
      debugPrint('[GarminService] Starting Auth0 Connected Accounts flow...');

      final token = await Auth0Service.instance.accessToken;
      debugPrint('[GarminService] Got access token');

      // Get the refresh token for the My Account API exchange
      final creds =
          await Auth0Service.instance.client.credentials.getCredentials();
      final refreshToken = creds?.refreshToken;

      if (refreshToken == null) {
        debugPrint('[GarminService] No refresh token — falling back to direct OAuth');
        // BACKUP: Fall back to direct OAuth flow
        final directResponse = await GarminGetAuthorizeUrlCall.call(
          accessToken: token,
        );
        if (directResponse.succeeded) {
          final url = GarminGetAuthorizeUrlCall.authorizeUrl(directResponse.jsonBody);
          if (url != null) {
            await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
          }
        }
        return;
      }
      debugPrint('[GarminService] Got refresh token, calling connect-account...');

      final response = await GarminConnectAccountCall.call(
        accessToken: token,
        refreshToken: refreshToken,
      );

      debugPrint('[GarminService] Response status: ${response.statusCode}');
      debugPrint('[GarminService] Response body: ${response.jsonBody}');

      if (!response.succeeded) {
        final errorMsg = response.jsonBody?['details'] ??
            response.jsonBody?['error'] ??
            'Unknown error (status ${response.statusCode})';
        debugPrint('[GarminService] Connect failed: $errorMsg');
        if (context.mounted) {
          await camelback_actions.showToastNotification(
            context,
            'Garmin: $errorMsg',
            'error',
          );
        }
        return;
      }

      final url = GarminConnectAccountCall.connectUrl(response.jsonBody);
      debugPrint('[GarminService] Connect URL: $url');

      if (url != null) {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.inAppBrowserView,
        );
      } else {
        debugPrint('[GarminService] No connectUrl in response');
        if (context.mounted) {
          await camelback_actions.showToastNotification(
            context,
            'No connect URL returned from server',
            'error',
          );
        }
      }
    } catch (e, stackTrace) {
      debugPrint('[GarminService] Connect failed: $e');
      debugPrint('[GarminService] Stack trace: $stackTrace');
      if (context.mounted) {
        await camelback_actions.showToastNotification(
          context,
          'Garmin connect error: ${e.toString().length > 80 ? '${e.toString().substring(0, 80)}...' : e}',
          'error',
        );
      }
    }
  }

  /// Disconnect Garmin account.
  static Future<void> disconnect(BuildContext context) async {
    try {
      final token = await Auth0Service.instance.accessToken;
      final response = await GarminDisconnectCall.call(accessToken: token);

      if (context.mounted) {
        if (response.succeeded) {
          await camelback_actions.showToastNotification(
            context,
            'Garmin disconnected',
            'success',
          );
        } else {
          await camelback_actions.showToastNotification(
            context,
            'Failed to disconnect Garmin',
            'error',
          );
        }
      }
    } catch (e) {
      debugPrint('[GarminService] Disconnect failed: $e');
      if (context.mounted) {
        await camelback_actions.showToastNotification(
          context,
          'Failed to disconnect Garmin',
          'error',
        );
      }
    }
  }

  /// Push a workout to Garmin Connect.
  /// Returns true on success.
  static Future<bool> pushWorkout(
    BuildContext context,
    Map<String, dynamic> workout,
  ) async {
    try {
      debugPrint('[GarminService] pushWorkout called with keys: ${workout.keys.toList()}');
      debugPrint('[GarminService] exercises count: ${(workout['exercises'] as List?)?.length ?? 0}');

      final token = await Auth0Service.instance.accessToken;
      debugPrint('[GarminService] Got token, calling push-workout API...');

      final response = await GarminPushWorkoutCall.call(
        accessToken: token,
        workout: workout,
      );

      debugPrint('[GarminService] Push response status: ${response.statusCode}');
      debugPrint('[GarminService] Push response body: ${response.jsonBody}');

      if (context.mounted) {
        if (response.succeeded) {
          await camelback_actions.showToastNotification(
            context,
            'Workout sent to Garmin!',
            'success',
          );
          return true;
        } else {
          final statusCode = response.statusCode;
          final errorDetail = response.jsonBody?['error'] ?? 'Unknown error';
          final message = statusCode == 401
              ? 'Garmin session expired. Please reconnect.'
              : 'Garmin push failed: $errorDetail';
          debugPrint('[GarminService] Push failed: $statusCode - $errorDetail');
          await camelback_actions.showToastNotification(
            context,
            message,
            'error',
          );
        }
      }
    } catch (e, stackTrace) {
      debugPrint('[GarminService] Push workout exception: $e');
      debugPrint('[GarminService] Stack trace: $stackTrace');
      if (context.mounted) {
        await camelback_actions.showToastNotification(
          context,
          'Garmin error: ${e.toString().length > 60 ? '${e.toString().substring(0, 60)}...' : e}',
          'error',
        );
      }
    }
    return false;
  }
}
