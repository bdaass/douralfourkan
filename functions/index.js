const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {onValueWritten} = require("firebase-functions/v2/database");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue, Timestamp} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");

initializeApp();

const db = getFirestore();
const messaging = getMessaging();

const MESSAGE_RETENTION_DAYS = 60;
const PURGE_BATCH = 400;

function fcmTopicForAudienceKey(key) {
  return `m_${key}`;
}

function matchesDeviceAudience(deviceKeys, targetKeys) {
  if (!Array.isArray(deviceKeys) || !Array.isArray(targetKeys)) return false;
  return targetKeys.some((key) => deviceKeys.includes(key));
}

/**
 * Deliver message notifications via user_notifications (same proven path as homework).
 * Each item triggers onUserNotification → direct FCM token push.
 */
async function deliverAnnouncementNotifications(
    audienceKeys,
    title,
    body,
    announcementId,
) {
  if (!audienceKeys.length) return 0;

  const matchedDocs = new Map();
  for (let i = 0; i < audienceKeys.length; i += 10) {
    const chunk = audienceKeys.slice(i, i + 10);
    const snap = await db
        .collection("device_tokens")
        .where("audienceKeys", "array-contains-any", chunk)
        .get();
    for (const doc of snap.docs) {
      matchedDocs.set(doc.id, doc);
    }
  }

  let batch = db.batch();
  let batchCount = 0;
  let delivered = 0;

  for (const doc of matchedDocs.values()) {
    const data = doc.data();
    if (!matchesDeviceAudience(data.audienceKeys || [], audienceKeys)) continue;

    const userKey = doc.id;
    const itemRef = db
        .collection("user_notifications")
        .doc(userKey)
        .collection("items")
        .doc();

    batch.set(itemRef, {
      title: title || "رسالة جديدة",
      body: body || "",
      type: "message",
      read: false,
      announcementId: String(announcementId),
      createdAt: FieldValue.serverTimestamp(),
    });
    batchCount++;
    delivered++;

    if (batchCount >= 400) {
      await batch.commit();
      batch = db.batch();
      batchCount = 0;
    }
  }

  if (batchCount > 0) await batch.commit();
  return delivered;
}

/** Homework / single-user notifications (one doc → one push). */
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
      if (!token) return;

      try {
        await messaging.send({
          token,
          notification: {
            title: data.title || "إشعار",
            body: data.body || "",
          },
          data: {
            type: data.type || "",
            itemId: event.params.itemId,
            announcementId: data.announcementId?.toString() || "",
            title: data.title?.toString() || "",
            body: data.body?.toString() || "",
          },
          android: {
            priority: "high",
            notification: {channelId: "flutterdour_default"},
          },
        });
      } catch (error) {
        console.warn("FCM token send failed:", error.message);
      }
    },
);

/** Homework push when Realtime Database homework node changes. */
exports.onStudentHomeworkUpdate = onValueWritten(
    {
      region: "europe-west1",
      ref: "/homeworks/branches/{userBranch}/sections/{sectionName}/students/{studentID}/{studentName}",
    },
    async (event) => {
      const before = event.data.before.val();
      const after = event.data.after.val();
      if (after === before || after == null) return;

      const {studentID} = event.params;
      let homeworkText = "لديك واجب جديد";

      if (typeof after === "object") {
        const latestDateKey = Object.keys(after).sort().pop();
        if (latestDateKey && Array.isArray(after[latestDateKey])) {
          const last = after[latestDateKey].slice(-1)[0];
          if (last) homeworkText = String(last);
        }
      } else if (typeof after === "string" && after.trim()) {
        homeworkText = after.trim();
      }

      const body =
        homeworkText.length > 120 ?
          `${homeworkText.slice(0, 120)}...` :
          homeworkText;

      try {
        await messaging.send({
          topic: `homework_${studentID}`,
          notification: {
            title: "واجب جديد",
            body,
          },
          android: {
            priority: "high",
            notification: {channelId: "flutterdour_default"},
          },
        });
      } catch (error) {
        console.warn("Homework FCM failed:", error.message);
      }
    },
);

/** Push announcement to matching registered devices. */
exports.onAnnouncementCreated = onDocumentCreated(
    "announcements/{announcementId}",
    async (event) => {
      const snap = event.data;
      if (!snap) return;

      const data = snap.data();
      const audienceKeys = data.audienceKeys || [];
      if (!Array.isArray(audienceKeys) || audienceKeys.length === 0) {
        console.warn("Announcement missing audienceKeys:", event.params.announcementId);
        return;
      }

      const title = data.title || "رسالة جديدة";
      const body = data.body || "";
      const sent = await deliverAnnouncementNotifications(
          audienceKeys,
          title,
          body,
          event.params.announcementId,
      );
      console.log(
          `Announcement ${event.params.announcementId}: notified ${sent} user(s)`,
      );
    },
);

/** Delete announcements older than 60 days (runs daily). */
exports.purgeOldAnnouncements = onSchedule(
    {
      schedule: "every day 03:00",
      timeZone: "Asia/Beirut",
    },
    async () => {
      const cutoff = Timestamp.fromDate(
          new Date(Date.now() - MESSAGE_RETENTION_DAYS * 24 * 60 * 60 * 1000),
      );

      const snap = await db
          .collection("announcements")
          .where("createdAt", "<", cutoff)
          .limit(PURGE_BATCH)
          .get();

      if (snap.empty) return;

      const batch = db.batch();
      for (const doc of snap.docs) {
        batch.delete(doc.ref);
      }
      await batch.commit();
      console.log(`Purged ${snap.size} old announcements`);
    },
);

/** Trim per-user message state arrays (runs weekly). */
exports.trimMessageState = onSchedule(
    {
      schedule: "every sunday 04:00",
      timeZone: "Asia/Beirut",
    },
    async () => {
      const snap = await db.collection("message_state").limit(200).get();
      if (snap.empty) return;

      const batch = db.batch();
      let updates = 0;
      for (const doc of snap.docs) {
        const data = doc.data();
        const readIds = Array.isArray(data.readIds) ? data.readIds : [];
        const hiddenIds = Array.isArray(data.hiddenIds) ? data.hiddenIds : [];
        const maxKeep = 120;
        if (readIds.length <= maxKeep && hiddenIds.length <= maxKeep) continue;

        batch.set(
            doc.ref,
            {
              readIds: readIds.slice(-maxKeep),
              hiddenIds: hiddenIds.slice(-maxKeep),
              updatedAt: FieldValue.serverTimestamp(),
            },
            {merge: true},
        );
        updates++;
        if (updates >= 200) break;
      }
      if (updates > 0) {
        await batch.commit();
        console.log(`Trimmed ${updates} message_state docs`);
      }
    },
);
