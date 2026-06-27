const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");

initializeApp();

const db = getFirestore();

function matchesTarget(device, targetRoles, targetBranch, targetSection) {
  if (!targetRoles.includes(device.role)) return false;
  if (targetBranch !== "all" && device.branch !== targetBranch) return false;
  if (targetSection && targetSection.length > 0) {
    if (!device.section || device.section !== targetSection) return false;
  }
  return true;
}

async function sendPush(token, title, body, data) {
  if (!token) return;
  const payload = {};
  for (const [key, value] of Object.entries(data || {})) {
    payload[key] = String(value ?? "");
  }
  try {
    await getMessaging().send({
      token,
      notification: {title, body},
      data: payload,
      android: {
        priority: "high",
        notification: {channelId: "flutterdour_default"},
      },
    });
  } catch (error) {
    console.warn("FCM send failed:", error.message);
  }
}

exports.onUserNotification = onDocumentCreated(
    "user_notifications/{userKey}/items/{itemId}",
    async (event) => {
      const snap = event.data;
      if (!snap) return;

      const data = snap.data();
      const userKey = event.params.userKey;
      const tokenDoc = await db.collection("device_tokens").doc(userKey).get();
      if (!tokenDoc.exists) return;

      const token = tokenDoc.data().token;
      await sendPush(token, data.title, data.body, {
        type: data.type || "",
        itemId: event.params.itemId,
      });
    },
);

exports.onNotificationBroadcast = onDocumentCreated(
    "notification_broadcasts/{broadcastId}",
    async (event) => {
      const snap = event.data;
      if (!snap) return;

      const data = snap.data();
      if (data.processed) return;

      const {
        title,
        body,
        targetRoles = [],
        targetBranch = "all",
        targetSection,
        senderName = "",
        type = "message",
      } = data;

      const tokensSnap = await db.collection("device_tokens").get();
      let recipientCount = 0;

      for (const doc of tokensSnap.docs) {
        const device = doc.data();
        if (!matchesTarget(device, targetRoles, targetBranch, targetSection)) {
          continue;
        }

        const userKey = doc.id;
        await db
            .collection("user_notifications")
            .doc(userKey)
            .collection("items")
            .add({
              title: title || "رسالة جديدة",
              body: body || "",
              type,
              senderName,
              read: false,
              createdAt: FieldValue.serverTimestamp(),
            });
        recipientCount += 1;
      }

      await snap.ref.update({
        processed: true,
        recipientCount,
        processedAt: FieldValue.serverTimestamp(),
      });
    },
);
