const admin = require("firebase-admin");
const functions = require("firebase-functions/v1");
require('dotenv').config();
admin.initializeApp();

// Auth
const { exchangeAuth0Token } = require("./auth/exchangeAuth0Token");
exports.exchangeAuth0Token = exchangeAuth0Token;
exports.checkEmail = require('./auth/checkEmail').checkEmail;
exports.verifyEmailCode = require('./auth/verifyEmailCode').verifyEmailCode;
exports.checkEmailApproval = require('./auth/checkEmailApproval').checkEmailApproval;

// FGA
exports.setFgaPermission = require('./fga/setPermission').setFgaPermission;
exports.getFgaPermissions = require('./fga/getFgaPermissions').getFgaPermissions;

// --- Camelback Functions (migrated from CamelbackCrossfit_Functions) ---

// AI / Media
exports.analyzeVideo = require('./camelback/analyzeVideo').analyzeVideo;
exports.formatAnnouncement = require('./camelback/formatAnnouncement').formatAnnouncement;
exports.transformExerciseImage = require('./camelback/transformExerciseImage').transformExerciseImage;
exports.generateBirthdayImage = require('./camelback/generateBirthdayImage').generateBirthdayImage;
exports.generateDailyActivity = require('./camelback/generateDailyActivity').generateDailyActivity;
exports.generateDailyAttendanceActivity = require('./camelback/generateDailyAttendanceActivity').generateDailyAttendanceActivity;

// Posts
exports.getPosts = require('./camelback/getPosts').getPosts;
exports.getPostById = require('./camelback/getPostById').getPostById;

// Challenges
exports.getUserChallenges = require('./camelback/getUserChallenges').getUserChallenges;
exports.getChallengeParticipantsDailySteps = require('./camelback/getChallengeParticipantsDailySteps').getChallengeParticipantsDailySteps;
exports.getWorkoutChallengeParticipants = require('./camelback/getWorkoutChallengeParticipants').getWorkoutChallengeParticipants;
exports.calculateWorkoutChallengeWinnings = require('./camelback/calculateWorkoutChallengeWinnings').calculateWorkoutChallengeWinnings;
exports.createMonthlyStepChallenge = require('./camelback/createMonthlyStepChallenge').createMonthlyStepChallenge;
exports.generateStepChallengeWinnerPost = require('./camelback/generateStepChallengeWinnerPost').generateStepChallengeWinnerPost;
exports.generateTeamStepChallengeWinnerPost = require('./camelback/generateTeamStepChallengeWinnerPost').generateTeamStepChallengeWinnerPost;
exports.generateDailyStepRecap = require('./camelback/generateDailyStepRecap').generateDailyStepRecap;
exports.createMonthlySleepChallenge = require('./camelback/createMonthlySleepChallenge').createMonthlySleepChallenge;
exports.scoreDailySleep = require('./camelback/scoreDailySleep').scoreDailySleep;
exports.getSleepChallengeLeaderboard = require('./camelback/getSleepChallengeLeaderboard').getSleepChallengeLeaderboard;
exports.finalizeSleepChallenge = require('./camelback/finalizeSleepChallenge').finalizeSleepChallenge;
exports.calculateSleepChallengeWinnings = require('./camelback/calculateSleepChallengeWinnings').calculateSleepChallengeWinnings;
exports.generateSleepChallengeWinnerPost = require('./camelback/generateSleepChallengeWinnerPost').generateSleepChallengeWinnerPost;
exports.generateTeamSleepChallengeWinnerPost = require('./camelback/generateTeamSleepChallengeWinnerPost').generateTeamSleepChallengeWinnerPost;

// Challenge Reminders & Resets
exports.stepChallengeLastRegistrationReminder = require('./camelback/stepChallengeReminders').stepChallengeLastRegistrationReminder;
exports.stepChallengeThreeDaysLeftReminder = require('./camelback/stepChallengeReminders').stepChallengeThreeDaysLeftReminder;
exports.stepChallengeFinalDayReminder = require('./camelback/stepChallengeReminders').stepChallengeFinalDayReminder;
exports.sleepChallengeLastRegistrationReminder = require('./camelback/sleepChallengeReminders').sleepChallengeLastRegistrationReminder;
exports.sleepChallengeThreeDaysLeftReminder = require('./camelback/sleepChallengeReminders').sleepChallengeThreeDaysLeftReminder;
exports.sleepChallengeFinalDayReminder = require('./camelback/sleepChallengeReminders').sleepChallengeFinalDayReminder;
exports.resetDailyRewardClaimed = require('./camelback/resetDailyRewardClaimed').resetDailyRewardClaimed;

// Test/Admin functions (can be removed for production)
exports.testStepChallengeNotification = require('./camelback/testStepChallengeNotification').testStepChallengeNotification;
exports.testPopulateWorkoutChallengeParticipants = require('./camelback/testPopulateWorkoutChallengeParticipants').testPopulateWorkoutChallengeParticipants;
exports.testLastRegistrationReminder = require('./camelback/testStepChallengeReminders').testLastRegistrationReminder;
exports.testThreeDaysLeftReminder = require('./camelback/testStepChallengeReminders').testThreeDaysLeftReminder;
exports.testFinalDayReminder = require('./camelback/testStepChallengeReminders').testFinalDayReminder;
exports.testFlutterFlowNavigation = require('./camelback/testStepChallengeNotification').testFlutterFlowNavigation;
exports.testFlutterFlowNotification = require('./camelback/testStepChallengeNotification').testFlutterFlowNotification;
exports.testResetDailyRewardClaimed = require('./camelback/testResetDailyReward').testResetDailyRewardClaimed;

// --- FlutterFlow Push Notifications (migrated to v2) ---

const kFcmTokensCollection = "fcm_tokens";
const kPushNotificationsCollection = "ff_push_notifications";
const kUserPushNotificationsCollection = "ff_user_push_notifications";
const kSchedulerIntervalMinutes = 5;
const firestore = admin.firestore();

// v1 onCall — kept as v1 because existing deployed function can't upgrade in-place
exports.addFcmToken = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    return "Failed: Unauthenticated calls are not allowed.";
  }
  const userDocPath = data.userDocPath;
  const fcmToken = data.fcmToken;
  const deviceType = data.deviceType;
  if (
    typeof userDocPath === "undefined" ||
    typeof fcmToken === "undefined" ||
    typeof deviceType === "undefined" ||
    userDocPath.split("/").length <= 1 ||
    fcmToken.length === 0 ||
    deviceType.length === 0
  ) {
    return "Invalid arguments encoutered when adding FCM token.";
  }
  if (context.auth.uid != userDocPath.split("/")[1]) {
    return "Failed: Authenticated user doesn't match user provided.";
  }
  const existingTokens = await firestore
    .collectionGroup(kFcmTokensCollection)
    .where("fcm_token", "==", fcmToken)
    .get();
  var userAlreadyHasToken = false;
  for (var doc of existingTokens.docs) {
    const user = doc.ref.parent.parent;
    if (user.path != userDocPath) {
      // Should never have the same FCM token associated with multiple users.
      await doc.ref.delete();
    } else {
      userAlreadyHasToken = true;
    }
  }
  if (userAlreadyHasToken) {
    return "FCM token already exists for this user. Ignoring...";
  }
  await getUserFcmTokensCollection(userDocPath).doc().set({
    fcm_token: fcmToken,
    device_type: deviceType,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  });
  return "Successfully added FCM token!";
});

const kPushNotificationRuntimeOpts = {
  timeoutSeconds: 540,
  memory: "2GB",
};

exports.sendPushNotificationsTrigger = functions
  .runWith(kPushNotificationRuntimeOpts)
  .firestore.document(`${kPushNotificationsCollection}/{id}`)
  .onCreate(async (snapshot, _) => {
    try {
      const scheduledTime = snapshot.data().scheduled_time || "";
      if (scheduledTime) {
        return;
      }
      await sendPushNotifications(snapshot);
    } catch (e) {
      console.log(`Error: ${e}`);
      await snapshot.ref.update({ status: "failed", error: `${e}` });
    }
  });

exports.sendUserPushNotificationsTrigger = functions
  .runWith(kPushNotificationRuntimeOpts)
  .firestore.document(`${kUserPushNotificationsCollection}/{id}`)
  .onCreate(async (snapshot, _) => {
    try {
      const scheduledTime = snapshot.data().scheduled_time || "";
      if (scheduledTime) {
        return;
      }
      const userRefsStr = snapshot.data().user_refs || "";
      if (userRefsStr) {
        await sendPushNotifications(snapshot);
      }
    } catch (e) {
      console.log(`Error: ${e}`);
      await snapshot.ref.update({ status: "failed", error: `${e}` });
    }
  });

exports.sendScheduledPushNotifications = functions.pubsub
  .schedule(`every ${kSchedulerIntervalMinutes} minutes synchronized`)
  .onRun(async (_) => {
    const minutesToMilliseconds = (minutes) => minutes * 60 * 1000;
    function currentTimeDownToNearestMinute() {
      const currentTime = new Date(new Date().getTime() + 1000);
      currentTime.setSeconds(0, 0);
      return currentTime;
    }

    const intervalMs = minutesToMilliseconds(kSchedulerIntervalMinutes);
    const upperCutoffTime = currentTimeDownToNearestMinute();
    const lowerCutoffTime = new Date(upperCutoffTime.getTime() - intervalMs);

    const scheduledNotifications = await firestore
      .collection(kPushNotificationsCollection)
      .where("scheduled_time", ">", lowerCutoffTime)
      .where("scheduled_time", "<=", upperCutoffTime)
      .get();
    for (var snapshot of scheduledNotifications.docs) {
      try {
        await sendPushNotifications(snapshot);
      } catch (e) {
        console.log(`Error: ${e}`);
        await snapshot.ref.update({ status: "failed", error: `${e}` });
      }
    }

    const scheduledUserNotifications = await firestore
      .collection(kUserPushNotificationsCollection)
      .where("scheduled_time", ">", lowerCutoffTime)
      .where("scheduled_time", "<=", upperCutoffTime)
      .get();
    for (var snapshot of scheduledUserNotifications.docs) {
      try {
        const userRefsStr = snapshot.data().user_refs || "";
        if (userRefsStr) {
          await sendPushNotifications(snapshot);
        }
      } catch (e) {
        console.log(`Error: ${e}`);
        await snapshot.ref.update({ status: "failed", error: `${e}` });
      }
    }
  }
);

async function sendPushNotifications(snapshot) {
  const notificationData = snapshot.data();
  const title = notificationData.notification_title || "";
  const body = notificationData.notification_text || "";
  const imageUrl = notificationData.notification_image_url || "";
  const sound = notificationData.notification_sound || "";
  const parameterData = notificationData.parameter_data || "";
  const targetAudience = notificationData.target_audience || "";
  const initialPageName = notificationData.initial_page_name || "";
  const userRefsStr = notificationData.user_refs || "";
  const batchIndex = notificationData.batch_index || 0;
  const numBatches = notificationData.num_batches || 0;
  const status = notificationData.status || "";

  if (status !== "" && status !== "started") {
    console.log(`Already processed ${snapshot.ref.path}. Skipping...`);
    return;
  }

  if (title === "" || body === "") {
    await snapshot.ref.update({ status: "failed" });
    return;
  }

  const userRefs = userRefsStr === "" ? [] : userRefsStr.trim().split(",");
  var tokens = new Set();
  if (userRefsStr) {
    for (var userRef of userRefs) {
      const userTokens = await firestore
        .doc(userRef)
        .collection(kFcmTokensCollection)
        .get();
      userTokens.docs.forEach((token) => {
        if (typeof token.data().fcm_token !== undefined) {
          tokens.add(token.data().fcm_token);
        }
      });
    }
  } else {
    var userTokensQuery = firestore.collectionGroup(kFcmTokensCollection);
    if (numBatches > 0) {
      userTokensQuery = userTokensQuery
        .orderBy(admin.firestore.FieldPath.documentId())
        .startAt(getDocIdBound(batchIndex, numBatches))
        .endBefore(getDocIdBound(batchIndex + 1, numBatches));
    }
    const userTokens = await userTokensQuery.get();
    userTokens.docs.forEach((token) => {
      const data = token.data();
      const audienceMatches =
        targetAudience === "All" || data.device_type === targetAudience;
      if (audienceMatches && typeof data.fcm_token !== undefined) {
        tokens.add(data.fcm_token);
      }
    });
  }

  const tokensArr = Array.from(tokens);
  var messageBatches = [];
  for (let i = 0; i < tokensArr.length; i += 500) {
    const tokensBatch = tokensArr.slice(i, Math.min(i + 500, tokensArr.length));
    const messages = {
      notification: {
        title,
        body,
        ...(imageUrl && { imageUrl: imageUrl }),
      },
      data: {
        initialPageName,
        parameterData,
      },
      android: {
        notification: {
          ...(sound && { sound: sound }),
        },
      },
      apns: {
        payload: {
          aps: {
            ...(sound && { sound: sound }),
          },
        },
      },
      tokens: tokensBatch,
    };
    messageBatches.push(messages);
  }

  var numSent = 0;
  await Promise.all(
    messageBatches.map(async (messages) => {
      const response = await admin.messaging().sendEachForMulticast(messages);
      numSent += response.successCount;
    }),
  );

  await snapshot.ref.update({ status: "succeeded", num_sent: numSent });
}

function getUserFcmTokensCollection(userDocPath) {
  return firestore.doc(userDocPath).collection(kFcmTokensCollection);
}

function getDocIdBound(index, numBatches) {
  if (index <= 0) {
    return "users/(";
  }
  if (index >= numBatches) {
    return "users/}";
  }
  const numUidChars = 62;
  const twoCharOptions = Math.pow(numUidChars, 2);

  var twoCharIdx = (index * twoCharOptions) / numBatches;
  var firstCharIdx = Math.floor(twoCharIdx / numUidChars);
  var secondCharIdx = Math.floor(twoCharIdx % numUidChars);
  const firstChar = getCharForIndex(firstCharIdx);
  const secondChar = getCharForIndex(secondCharIdx);
  return "users/" + firstChar + secondChar;
}

function getCharForIndex(charIdx) {
  if (charIdx < 10) {
    return String.fromCharCode(charIdx + "0".charCodeAt(0));
  } else if (charIdx < 36) {
    return String.fromCharCode("A".charCodeAt(0) + charIdx - 10);
  } else {
    return String.fromCharCode("a".charCodeAt(0) + charIdx - 36);
  }
}

exports.onUserDeleted = functions.auth.user().onDelete(async (user) => {
  let firestore = admin.firestore();
  let userRef = firestore.doc("users/" + user.uid);
  await firestore
    .collectionGroup("activity_participants")
    .where("user_ref", "==", userRef)
    .get()
    .then(async (querySnapshot) => {
      for (var doc of querySnapshot.docs) {
        console.log(
          `Deleting document ${doc.id} from collection activity_participants`,
        );
        await doc.ref.delete();
      }
    });
  await firestore
    .collection("posts")
    .where("createdBy", "==", userRef)
    .get()
    .then(async (querySnapshot) => {
      for (var doc of querySnapshot.docs) {
        console.log(`Deleting document ${doc.id} from collection posts`);
        await doc.ref.delete();
      }
    });
  await firestore.collection("users").doc(user.uid).delete();
  await firestore
    .collection("images")
    .where("createdBy", "==", userRef)
    .get()
    .then(async (querySnapshot) => {
      for (var doc of querySnapshot.docs) {
        console.log(`Deleting document ${doc.id} from collection images`);
        await doc.ref.delete();
      }
    });
});
