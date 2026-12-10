const {
  onDocumentCreated,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { processReport } = require("./report_moderation");
const admin = require("firebase-admin");
const { recalculateTrustScore } = require("./trust_score");
const {
  syncDashboardStats,
  syncReviewStats,
  syncEngagementStats,
  syncNotificationStats,
} = require("./summary_stats");

admin.initializeApp();

// Cancella tutti i documenti che soddisfano una query
async function deleteByQuery(query) {
  const writer = admin.firestore().bulkWriter();
  const snap = await query.get();
  snap.docs.forEach((d) => writer.delete(d.ref));
  await writer.close();
}

exports.deleteAccount = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  const uid = request.auth.uid;
  const db = admin.firestore();
  const userRef = db.doc(`users/${uid}`);
  const deletionRef = db.doc(`account_deletion_jobs/${uid}`);
  const [userDoc, deletionDoc] = await Promise.all([
    userRef.get(),
    deletionRef.get(),
  ]);
  const role = deletionDoc.exists
    ? deletionDoc.get("role")
    : userDoc.get("role");

  if (!["employer", "worker", "customer"].includes(role)) {
    throw new HttpsError(
      "failed-precondition",
      "Account role is missing or unsupported. No data was deleted."
    );
  }

  // Allows a retry to continue with the same role if a previous attempt failed.
  await deletionRef.set({ role, started_at: admin.firestore.FieldValue.serverTimestamp() });

  // 1. Chat con sottocollezione messages (vale per ogni ruolo)
  const convs = await db.collection("conversations")
    .where("participants", "array-contains", uid)
    .get();
  for (const c of convs.docs) {
    await db.recursiveDelete(c.ref);
  }

  // 2. Notifiche dell'utente
  await deleteByQuery(db.collection("notifications").where("user_id", "==", uid));

  // Keys and QR codes belong to the account regardless of its role.
  await db.doc(`public_keys/${uid}`).delete();
  await deleteByQuery(db.collection("qr_codes").where("worker_id", "==", uid));
  await deleteByQuery(db.collection("qr_codes").where("employer_id", "==", uid));

  if (role === "employer") {
    // 3a. Job pubblicati e dati collegati
    const jobs = await db.collection("jobs").where("employer_id", "==", uid).get();
    for (const job of jobs.docs) {
      for (const col of ["job_matches", "proposals", "engagements"]) {
        await deleteByQuery(db.collection(col).where("job_id", "==", job.id));
      }
      await job.ref.delete();
    }

    // Remove the VAT lookup only when it still points to this employer.
    const employerDoc = await db.doc(`employers/${uid}`).get();
    const vat = employerDoc.get("vat_number");
    if (typeof vat === "string" && vat.length > 0) {
      const vatRef = db.doc(`vat_numbers/${vat}`);
      const vatDoc = await vatRef.get();
      if (vatDoc.get("employer_id") === uid) await vatRef.delete();
    }

    await db.doc(`employers/${uid}`).delete();
    await db.doc(`private_employers/${uid}`).delete();
  } else if (role === "worker") {
    // 3b. Dati del worker e portfolio collegati alle schede.
    const cards = await db.collection("service_cards")
      .where("worker_id", "==", uid)
      .get();
    for (const card of cards.docs) {
      await deleteByQuery(
        db.collection("card_portfolios")
          .where("service_card_id", "==", card.id)
      );
      await card.ref.delete();
    }
    for (const col of ["job_matches", "proposals", "engagements"]) {
      await deleteByQuery(db.collection(col).where("worker_id", "==", uid));
    }
    await db.doc(`workers/${uid}`).delete();
    await db.doc(`private_workers/${uid}`).delete();
  }

  // 4. Private account data. Customer public name and surname are retained.
  await db.doc(`private_users/${uid}`).delete();
  if (role !== "customer") await userRef.delete();

  // Reviews and consent acceptances are intentionally retained.
  // 5. Account Authentication, sempre per ultimo
  await admin.auth().deleteUser(uid);
  await deletionRef.delete();
  return { success: true };
});

exports.updateDashboardStatsOnJobWrite = onDocumentWritten(
  "jobs/{jobId}",
  (event) => syncDashboardStats(event, "job")
);

exports.updateDashboardStatsOnProposalWrite = onDocumentWritten(
  "proposals/{proposalId}",
  (event) => syncDashboardStats(event, "proposal")
);

exports.updateReviewStats = onDocumentWritten(
  "reviews/{reviewId}",
  async (event) => {
    await syncReviewStats(event);
    const employerIds = new Set([
      event.data?.before?.data()?.employer_id,
      event.data?.after?.data()?.employer_id,
    ].filter(Boolean));
    await Promise.all([...employerIds].map(recalculateTrustScore));
  }
);

exports.updateEngagementStats = onDocumentWritten(
  "engagements/{engagementId}",
  async (event) => {
    await syncEngagementStats(event);
    const employerIds = new Set([
      event.data?.before?.data()?.employer_id,
      event.data?.after?.data()?.employer_id,
    ].filter(Boolean));
    await Promise.all([...employerIds].map(recalculateTrustScore));
  }
);

exports.updateNotificationStats = onDocumentWritten(
  "notifications/{id}",
  syncNotificationStats
);

exports.moderateNewReport = onDocumentCreated(
  { document: "reports/{reportId}", retry: true },
  processReport
);

async function pushToUser(uid, notification, data) {
  if (!uid) return;
  const db = admin.firestore();
  const privateUserRef = db.doc(`private_users/${uid}`);
  const privateUser = await privateUserRef.get();
  const preferences = privateUser.get("notification_preferences") || {};
  if (preferences.push_enabled === false) return;
  const categoryByType = {
    match: "match",
    new_application: "jobs",
    proposal_accepted: "jobs",
    proposal_rejected: "jobs",
    checkin: "jobs",
    opportunity: "jobs",
    review: "reviews",
    document: "system",
    system: "system",
    message: "messages",
  };
  const category = categoryByType[data.type];
  if (category && preferences[category] === false) return;
  const tokens = privateUser.get("fcm_tokens") || [];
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
    await privateUserRef.set({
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

exports.createEngagementsOnAssign = onDocumentWritten(
  "jobs/{jobId}",
  async (event) => {
    const job = event.data?.after?.data();
    if (!job) return; // job eliminato

    const db = admin.firestore();
    const jobId = event.params.jobId;
    const ids = Array.isArray(job.assigned_worker_ids)
      ? job.assigned_worker_ids
      : job.assigned_worker_id ? [job.assigned_worker_id] : [];

    const jobStatus = String(job.status || "").toLowerCase();
    const closed = ["completed", "cancelled", "closed"].includes(jobStatus);

    for (const workerId of ids) {
      const ref = db.doc(`engagements/${jobId}_${workerId}`);
      const snap = await ref.get();

      if (!snap.exists) {
        const w = await db.doc(`workers/${workerId}`).get();
        await ref.set({
          job_id: jobId,
          employer_id: job.employer_id || "",
          worker_id: workerId,
          worker_name: `${w.get("first_name") || ""} ${w.get("last_name") || ""}`.trim(),
          job_title: job.title || "",
          date: job.date || null,
          status: closed ? jobStatus : "active",
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      } else if (closed && snap.get("status") !== jobStatus) {
        await ref.update({ status: jobStatus });
      }
    }
  }
);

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
    "rating_average",
    "reviews_count",
    "employer_person_rating_average",
    "employer_person_reviews_count",
  ]);
  const userFields = new Set([
    "first_name",
    "last_name",
  ]);
  const privateUserFields = new Set(["phone", "birth_date"]);
  const privateEmployerFields = new Set(["address"]);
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
  if (
    path.startsWith("private_users/") &&
    changedFields.size > 0 &&
    ![...changedFields].some((field) => privateUserFields.has(field))
  ) {
    return;
  }
  if (
    path.startsWith("private_employers/") &&
    changedFields.size > 0 &&
    ![...changedFields].some((field) => privateEmployerFields.has(field))
  ) {
    return;
  }
  const employerId = event.params.employerId ||
    after.employer_id ||
    before.employer_id;
  if (!employerId) return;

  // Evita di ricreare il profilo di un account appena eliminato
  const employerDoc = await admin.firestore().doc(`employers/${employerId}`).get();
  if (!employerDoc.exists) return;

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

exports.recalculateTrustScoreOnPrivateUserWrite = onDocumentWritten(
  "private_users/{employerId}",
  updateTrustScoreFromEvent
);

exports.recalculateTrustScoreOnPrivateEmployerWrite = onDocumentWritten(
  "private_employers/{employerId}",
  updateTrustScoreFromEvent
);

