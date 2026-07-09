const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {initializeApp, cert, getApps} = require("firebase-admin/app");
const {getFirestore, FieldValue, Timestamp} = require("firebase-admin/firestore");
const {getMessaging} = require("firebase-admin/messaging");
const {getAuth} = require("firebase-admin/auth");
const crypto = require("crypto");
const fs = require("fs");
const path = require("path");

const projectId = process.env.GCLOUD_PROJECT || "flutterdour";
const adminServiceAccountEmail =
  "firebase-adminsdk-ko7bi@flutterdour.iam.gserviceaccount.com";

function initAdminApp() {
  if (getApps().length) return;

  const keyPath = path.join(__dirname, "serviceAccountKey.json");
  if (fs.existsSync(keyPath)) {
    // Sign custom tokens locally with the private key (no IAM signBlob needed).
    initializeApp({
      credential: cert(require(keyPath)),
    });
    console.log("Firebase Admin initialized with serviceAccountKey.json");
    return;
  }

  console.warn(
      "serviceAccountKey.json missing in functions bundle; " +
      "custom-token login will fail until it is deployed.",
  );
  initializeApp();
}

initAdminApp();

const db = getFirestore();
const messaging = getMessaging();
const auth = getAuth();

const ALL_ROLES = new Set([
  "teacher",
  "supervisor",
  "director",
  "student",
  "admin",
]);

function normalizeBranch(branch) {
  if (!branch || branch === "NaN") return "";
  return String(branch).trim();
}

function buildUserKey(role, branch, username) {
  return `${role}::${normalizeBranch(branch)}::${username}`;
}

function stableUid(userKey) {
  return crypto.createHash("sha256").update(userKey).digest("hex").slice(0, 28);
}

async function findBranchUserRecord(branch, username, collection) {
  const prefix = `branches/${branch}/sections/`;
  const snapshot = await db
      .collectionGroup(collection)
      .where("name", "==", username)
      .limit(15)
      .get();

  for (const doc of snapshot.docs) {
    const path = doc.ref.path;
    if (!path.startsWith(prefix)) continue;
    const remainder = path.substring(prefix.length);
    const section = remainder.split("/")[0];
    if (!section) continue;
    return {section, docId: doc.id, data: doc.data()};
  }

  const sectionsSnap = await db
      .collection("branches")
      .doc(branch)
      .collection("sections")
      .get();

  const sections = sectionsSnap.docs;
  const concurrency = 8;
  for (let i = 0; i < sections.length; i += concurrency) {
    const chunk = sections.slice(i, i + concurrency);
    const results = await Promise.all(chunk.map(async (sectionDoc) => {
      const query = await db
          .collection("branches")
          .doc(branch)
          .collection("sections")
          .doc(sectionDoc.id)
          .collection(collection)
          .where("name", "==", username)
          .limit(1)
          .get();
      if (query.empty) return null;
      const doc = query.docs[0];
      return {
        section: sectionDoc.id,
        docId: doc.id,
        data: doc.data(),
      };
    }));
    const hit = results.find((record) => record != null);
    if (hit) return hit;
  }

  return null;
}

async function validateRoleCredentials(role, username, password, branch) {
  const cleanUser = String(username || "").trim();
  const cleanPass = String(password || "").trim();
  if (!cleanUser || !cleanPass) {
    throw new HttpsError("invalid-argument", "Missing username or password.");
  }

  if (role === "teacher" || role === "student") {
    const cleanBranch = normalizeBranch(branch);
    if (!cleanBranch) {
      throw new HttpsError("invalid-argument", "Branch is required.");
    }
    const collection = role === "teacher" ? "teachers" : "students";
    const record = await findBranchUserRecord(cleanBranch, cleanUser, collection);
    if (!record) {
      throw new HttpsError("not-found", "User not found.");
    }
    if (record.data.password?.toString() !== cleanPass) {
      throw new HttpsError("permission-denied", "Wrong password.");
    }
    return {
      branch: cleanBranch,
      section: record.section,
      docId: record.docId,
    };
  }

  if (role === "supervisor") {
    const cleanBranch = normalizeBranch(branch);
    if (!cleanBranch) {
      throw new HttpsError("invalid-argument", "Branch is required.");
    }
    const snap = await db
        .collection("branches")
        .doc(cleanBranch)
        .collection("supervisors")
        .where("name", "==", cleanUser)
        .limit(1)
        .get();
    if (snap.empty) {
      throw new HttpsError("not-found", "User not found.");
    }
    const data = snap.docs[0].data();
    if (data.password?.toString() !== cleanPass) {
      throw new HttpsError("permission-denied", "Wrong password.");
    }
    return {branch: cleanBranch, section: "", docId: snap.docs[0].id};
  }

  if (role === "director") {
    const snap = await db
        .collection("directors")
        .where("name", "==", cleanUser)
        .limit(1)
        .get();
    if (snap.empty) {
      throw new HttpsError("not-found", "User not found.");
    }
    const data = snap.docs[0].data();
    if (data.password?.toString() !== cleanPass) {
      throw new HttpsError("permission-denied", "Wrong password.");
    }
    return {branch: "", section: "", docId: snap.docs[0].id};
  }

  if (role === "admin") {
    const snap = await db
        .collection("admin")
        .where("name", "==", cleanUser)
        .limit(1)
        .get();
    if (snap.empty) {
      throw new HttpsError("not-found", "User not found.");
    }
    const data = snap.docs[0].data();
    if (data.password?.toString() !== cleanPass) {
      throw new HttpsError("permission-denied", "Wrong password.");
    }
    return {branch: "", section: "", docId: snap.docs[0].id};
  }

  throw new HttpsError("invalid-argument", "Unsupported role.");
}

/**
 * Username/password login → Firebase custom token with role claims.
 * Enables Firestore rules: read open, writes for staff roles only.
 */
exports.signInWithRole = onCall(
    {
      serviceAccount: adminServiceAccountEmail,
      cors: true,
    },
    async (request) => {
      try {
        const role = String(request.data?.role || "").trim();
        const username = String(request.data?.username || "").trim();
        const password = String(request.data?.password || "").trim();
        const branch = normalizeBranch(request.data?.branch);

        if (!ALL_ROLES.has(role)) {
          throw new HttpsError("invalid-argument", "Invalid role.");
        }

        const validated = await validateRoleCredentials(
            role, username, password, branch,
        );
        const userKey = buildUserKey(role, validated.branch, username);
        const uid = stableUid(userKey);
        const claims = {
          role,
          username,
          branch: validated.branch,
          section: validated.section || "",
          userKey,
          docId: validated.docId || "",
        };

        const token = await auth.createCustomToken(uid, claims);
        return {
          token,
          role,
          userKey,
          branch: validated.branch || "",
          section: validated.section || "",
          docId: validated.docId || "",
        };
      } catch (error) {
        if (error instanceof HttpsError) throw error;
        console.error("signInWithRole failed:", error);
        throw new HttpsError(
            "internal",
            "Failed to create auth session.",
            {code: error.code || "unknown"},
        );
      }
    },
);

const MESSAGE_RETENTION_DAYS = 60;
const NOTIFICATION_RETENTION_DAYS = 30;
const PURGE_BATCH = 400;

function matchesDeviceAudience(deviceKeys, targetKeys) {
  if (!Array.isArray(deviceKeys) || !Array.isArray(targetKeys)) return false;
  return targetKeys.some((key) => deviceKeys.includes(key));
}

async function collectMatchedDeviceDocs(audienceKeys) {
  const matchedDocs = new Map();
  if (!audienceKeys.length) return matchedDocs;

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
  return matchedDocs;
}

async function sendFcmToMatchedDevices(
    matchedDocs,
    audienceKeys,
    title,
    body,
    data,
) {
  let sent = 0;
  for (const doc of matchedDocs.values()) {
    const device = doc.data();
    if (!matchesDeviceAudience(device.audienceKeys || [], audienceKeys)) continue;

    const token = device.token;
    if (!token) continue;

    try {
      await messaging.send({
        token,
        notification: {
          title: title || "رسالة جديدة",
          body: body || "",
        },
        data: {
          ...data,
          title: title?.toString() || "",
          body: body?.toString() || "",
        },
        android: {
          priority: "high",
          notification: {channelId: "flutterdour_default"},
        },
      });
      sent++;
    } catch (error) {
      console.warn(`FCM send failed for ${doc.id}:`, error.message);
      const code = error.code || "";
      if (
        code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token"
      ) {
        try {
          await db.collection("device_tokens").doc(doc.id).delete();
        } catch (deleteError) {
          console.warn("Stale token cleanup failed:", deleteError.message);
        }
      }
    }
  }
  return sent;
}

/**
 * Deliver message notifications via user_notifications.
 * Deterministic doc ids prevent duplicate pushes on function retry.
 */
async function deliverAnnouncementNotifications(
    audienceKeys,
    title,
    body,
    announcementId,
) {
  if (!audienceKeys.length) return 0;

  const matchedDocs = await collectMatchedDeviceDocs(audienceKeys);

  let batch = db.batch();
  let batchCount = 0;
  let delivered = 0;
  const itemDocId = `msg_${announcementId}`;

  for (const doc of matchedDocs.values()) {
    const data = doc.data();
    if (!matchesDeviceAudience(data.audienceKeys || [], audienceKeys)) continue;

    const userKey = doc.id;
    const itemRef = db
        .collection("user_notifications")
        .doc(userKey)
        .collection("items")
        .doc(itemDocId);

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

/** Homework / message notifications (one doc → one push). */
exports.onUserNotification = onDocumentCreated(
    "user_notifications/{userKey}/items/{itemId}",
    async (event) => {
      const snap = event.data;
      if (!snap) return;

      const data = snap.data();
      const userKey = event.params.userKey;

      // Message pushes are sent directly from onAnnouncementCreated.
      if (data.announcementId) return;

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
        const code = error.code || "";
        if (
          code === "messaging/registration-token-not-registered" ||
          code === "messaging/invalid-registration-token"
        ) {
          try {
            await db.collection("device_tokens").doc(userKey).delete();
          } catch (deleteError) {
            console.warn("Stale token cleanup failed:", deleteError.message);
          }
        }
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
      const announcementId = event.params.announcementId;

      const matchedDocs = await collectMatchedDeviceDocs(audienceKeys);
      const fcmSent = await sendFcmToMatchedDevices(
          matchedDocs,
          audienceKeys,
          title,
          body,
          {
            type: "message",
            announcementId: String(announcementId),
          },
      );
      console.log(
          `Announcement ${announcementId}: FCM sent to ${fcmSent} device(s)`,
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

      let totalPurged = 0;
      for (;;) {
        const snap = await db
            .collection("announcements")
            .where("createdAt", "<", cutoff)
            .limit(PURGE_BATCH)
            .get();

        if (snap.empty) break;

        const batch = db.batch();
        for (const doc of snap.docs) {
          batch.delete(doc.ref);
        }
        await batch.commit();
        totalPurged += snap.size;
        if (snap.size < PURGE_BATCH) break;
      }

      if (totalPurged > 0) {
        console.log(`Purged ${totalPurged} old announcements`);
      }
    },
);

/** Delete old per-user notification queue items (runs daily). */
exports.purgeUserNotifications = onSchedule(
    {
      schedule: "every day 04:30",
      timeZone: "Asia/Beirut",
    },
    async () => {
      const cutoff = Timestamp.fromDate(
          new Date(
              Date.now() - NOTIFICATION_RETENTION_DAYS * 24 * 60 * 60 * 1000,
          ),
      );

      let totalPurged = 0;
      for (;;) {
        const snap = await db
            .collectionGroup("items")
            .where("createdAt", "<", cutoff)
            .limit(PURGE_BATCH)
            .get();

        if (snap.empty) break;

        const batch = db.batch();
        for (const doc of snap.docs) {
          batch.delete(doc.ref);
        }
        await batch.commit();
        totalPurged += snap.size;
        if (snap.size < PURGE_BATCH) break;
      }

      if (totalPurged > 0) {
        console.log(`Purged ${totalPurged} old user notification items`);
      }
    },
);

/** Trim per-user message state arrays (runs weekly). */
exports.trimMessageState = onSchedule(
    {
      schedule: "every sunday 04:00",
      timeZone: "Asia/Beirut",
    },
    async () => {
      let totalTrimmed = 0;
      let lastDoc = null;

      for (;;) {
        let query = db.collection("message_state").limit(PURGE_BATCH);
        if (lastDoc) query = query.startAfter(lastDoc);

        const snap = await query.get();
        if (snap.empty) break;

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
        }

        if (updates > 0) {
          await batch.commit();
          totalTrimmed += updates;
        }

        lastDoc = snap.docs[snap.docs.length - 1];
        if (snap.size < PURGE_BATCH) break;
      }

      if (totalTrimmed > 0) {
        console.log(`Trimmed ${totalTrimmed} message_state docs`);
      }
    },
);
