const {
  onDocumentCreated,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const { recalculateTrustScore } = require("./trust_score");

admin.initializeApp();

exports.deleteAccount = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }

  await admin.auth().deleteUser(request.auth.uid);
  return { success: true };
});

async function pushToUser(uid, notification, data) {
  if (!uid) return;
  const db = admin.firestore();
  const userRef = db.doc(`users/${uid}`);
  const user = await userRef.get();
  const role = user.get("role");
  const roleRef = db.doc(`${role === "employer" ? "employers" : "workers"}/${uid}`);
  const roleDoc = await roleRef.get();
  const tokens = [
    ...(user.get("fcm_tokens") || []),
    ...(roleDoc.get("fcm_tokens") || []),
  ].filter((token, index, all) => all.indexOf(token) === index);
  if (tokens.length === 0) return;

  const res = await admin.messaging().sendEachForMulticast({
    tokens,
    notification,
    data,
    android: { priority: "high" },
  });

  const bad = [];
  res.responses.forEach((r, i) => {
    const code = r.error && r.error.code;
    if (
      !r.success &&
      (code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token")
    ) {
      bad.push(tokens[i]);
    }
  });
  if (bad.length > 0) {
    await userRef.set({
      fcm_tokens: admin.firestore.FieldValue.arrayRemove(...bad),
    }, { merge: true });
    await roleRef.set({
      fcm_tokens: admin.firestore.FieldValue.arrayRemove(...bad),
    }, { merge: true });
  }
}

exports.sendPush = onDocumentCreated("notifications/{id}", async (event) => {
  const n = event.data.data();
  if (!n || !n.user_id) return;
  await pushToUser(
    n.user_id,
    { title: n.title || "", body: n.body || "" },
    { type: n.type || "", notification_id: event.params.id }
  );
});

exports.sendMessagePush = onDocumentCreated(
  "conversations/{convId}/messages/{msgId}",
  async (event) => {
    const m = event.data.data();
    if (!m || !m.sender_id) return;
    const conv = await admin
      .firestore()
      .doc(`conversations/${event.params.convId}`)
      .get();
    const participants = conv.get("participants") || [];
    const recipient = participants.find((p) => p !== m.sender_id);
    if (!recipient) return;
    await pushToUser(
      recipient,
      {
        title: conv.get("employer_name") || "Nuovo messaggio",
        body: m.text || "",
      },
      { type: "message", conversation_id: event.params.convId }
    );
  }
);

exports.notifyMatch = onDocumentCreated("job_matches/{id}", async (event) => {
  const m = event.data.data();
  if (!m || !m.worker_id) return;
  await admin.firestore().collection("notifications").add({
    user_id: m.worker_id,
    type: "match",
    title: `Nuovo match: ${m.job_title || "lavoro"}${m.match ? " " + m.match + "%" : ""}`,
    body: `Il tuo profilo è perfetto per questo lavoro${m.company ? " presso " + m.company : ""}.`,
    read: false,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  });
});

async function updateTrustScoreFromEvent(event) {
  const before = event.data?.before?.data() || {};
  const after = event.data?.after?.data() || {};
  const valuesEqual = (a, b) => a === b ||
    (a && typeof a.isEqual === "function" && a.isEqual(b)) ||
    JSON.stringify(a) === JSON.stringify(b);
  const changedFields = new Set([
    ...Object.keys(before),
    ...Object.keys(after),
  ].filter((field) => !valuesEqual(before[field], after[field])));
  const path = event.data?.after?.ref?.path ||
    event.data?.before?.ref?.path || "";
  const trustFields = new Set([
    "trust_score",
    "trust_score_breakdown",
    "trust_score_updated_at",
  ]);
  const userFields = new Set([
    "first_name",
    "last_name",
    "phone",
    "birth_date",
  ]);
  if (
    path.startsWith("employers/") &&
    changedFields.size > 0 &&
    [...changedFields].every((field) => trustFields.has(field))
  ) {
    return;
  }
  if (
    path.startsWith("users/") &&
    changedFields.size > 0 &&
    ![...changedFields].some((field) => userFields.has(field))
  ) {
    return;
  }
  const employerId = event.params.employerId ||
    after.employer_id ||
    before.employer_id;
  await recalculateTrustScore(employerId);
}

exports.recalculateTrustScoreOnEmployerWrite = onDocumentWritten(
  "employers/{employerId}",
  updateTrustScoreFromEvent
);

exports.recalculateTrustScoreOnUserWrite = onDocumentWritten(
  "users/{employerId}",
  updateTrustScoreFromEvent
);

exports.recalculateTrustScoreOnReviewWrite = onDocumentWritten(
  "reviews/{reviewId}",
  updateTrustScoreFromEvent
);

exports.recalculateTrustScoreOnEngagementWrite = onDocumentWritten(
  "engagements/{engagementId}",
  updateTrustScoreFromEvent
);