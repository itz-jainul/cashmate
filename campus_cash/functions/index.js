const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

/**
 * 1. Push Notification Trigger on New In-App Notification
 * Listens to Firestore: notifications/{notificationId}
 * Automatically pushes system notification to user's registered device.
 */
exports.sendPushNotificationOnNewAlert = functions.firestore
  .document("notifications/{notificationId}")
  .onCreate(async (snap, context) => {
    const data = snap.data();
    if (!data) return null;

    const userId = data.userId;
    if (!userId) return null;

    try {
      // Fetch user profile to get device token and preferences
      const userDoc = await admin.firestore().collection("users").doc(userId).get();
      if (!userDoc.exists) return null;

      const userData = userDoc.data() || {};
      const fcmToken = userData.fcmToken;
      if (!fcmToken) {
        console.log(`[FCM] No token found for user ${userId}. Skipping.`);
        return null;
      }

      // Check user preferences
      const prefs = userData.notificationPreferences || {};
      if (data.type === "match_found" && prefs.matchAlerts === false) {
        console.log(`[FCM] User ${userId} has matchAlerts disabled.`);
        return null;
      }
      if (
        (data.type === "connection_accepted" ||
          data.type === "exchange_completed" ||
          data.type === "connection_cancelled") &&
        prefs.statusAlerts === false
      ) {
        console.log(`[FCM] User ${userId} has statusAlerts disabled.`);
        return null;
      }

      const payload = {
        token: fcmToken,
        notification: {
          title: data.title || "CashMate Notification",
          body: data.message || "",
        },
        data: {
          type: data.type || "general",
          connectionId: data.connectionId || "",
          click_action: "FLUTTER_NOTIFICATION_CLICK",
        },
        android: {
          priority: "high",
          notification: {
            channelId: "cashmate_alerts",
            sound: "default",
          },
        },
        apns: {
          payload: {
            aps: {
              sound: "default",
              badge: 1,
            },
          },
        },
      };

      await admin.messaging().send(payload);
      console.log(`[FCM] Successfully delivered push alert to user ${userId}`);
    } catch (error) {
      console.error(`[FCM] Error sending push to user ${userId}:`, error);
    }

    return null;
  });

/**
 * 2. Push Notification Trigger on Chat Message
 * Listens to Firestore: exchangeChats/{chatId}/messages/{messageId}
 * Alerts the meetup partner about incoming coordination messages.
 */
exports.sendChatPushNotification = functions.firestore
  .document("exchangeChats/{chatId}/messages/{messageId}")
  .onCreate(async (snap, context) => {
    const message = snap.data();
    const chatId = context.params.chatId;
    if (!message || !chatId) return null;

    const senderId = message.senderId;
    const senderName = message.senderName || "Meetup Partner";
    const text = message.text || "New message";

    try {
      // Find the counterparty in connection
      const connDoc = await admin.firestore().collection("connections").doc(chatId).get();
      if (!connDoc.exists) return null;

      const connData = connDoc.data() || {};
      const recipientId = connData.userAId === senderId ? connData.userBId : connData.userAId;
      if (!recipientId) return null;

      const recipientDoc = await admin.firestore().collection("users").doc(recipientId).get();
      if (!recipientDoc.exists) return null;

      const recipientData = recipientDoc.data() || {};
      const fcmToken = recipientData.fcmToken;
      if (!fcmToken) return null;

      const prefs = recipientData.notificationPreferences || {};
      if (prefs.chatAlerts === false) return null;

      const payload = {
        token: fcmToken,
        notification: {
          title: senderName,
          body: text,
        },
        data: {
          type: "chat",
          connectionId: chatId,
          click_action: "FLUTTER_NOTIFICATION_CLICK",
        },
        android: {
          priority: "high",
          notification: {
            channelId: "cashmate_chat",
            sound: "default",
          },
        },
        apns: {
          payload: {
            aps: {
              sound: "default",
              badge: 1,
            },
          },
        },
      };

      await admin.messaging().send(payload);
      console.log(`[FCM] Chat notification delivered to ${recipientId}`);
    } catch (error) {
      console.error(`[FCM] Chat notification error:`, error);
    }

    return null;
  });
