const crypto = require("node:crypto");
const admin = require("firebase-admin");

const REASON_SCORES = {
  spam: 1,
  fake_account: 3,
  impersonation: 4,
  fraud: 4,
  inappropriate_behavior: 3,
  harassment: 4,
  offensive_content: 3,
  misleading_info: 3,
  terms_violation: 2,
  fake_review: 2,
  irrelevant: 1,
  offensive_language: 3,
  defamation: 2,
  personal_info: 5,
  conflict_interest: 2,
  extortion: 5,
  duplicate: 2,
  other: 1,
};

function stableId(value) {
  return crypto.createHash("sha256").update(value).digest("hex");
}

function targetPath(targetType, targetId) {
  if (targetType === "review") return `reviews/${targetId}`;
  if (targetType === "worker") return `workers/${targetId}`;
  if (targetType === "employer" || targetType === "employer_person") {
    return `employers/${targetId}`;
  }
  return null;
}

function getDisposition(targetType, reason, score, reporterCount) {
  const urgentReason = ["personal_info", "extortion", "fraud", "impersonation"]
    .includes(reason);
  const autoHide = targetType === "review" &&
    (reporterCount >= 3 || (score >= 8 && reporterCount >= 2));
  return {
    autoHide,
    priority: urgentReason || score >= 8 ? "high" : "normal",
    action: autoHide ? "hidden_after_independent_reports" : "manual_review",
  };
}

async function processReport(event) {
  const reportRef = event.data?.ref;
  const report = event.data?.data();
  if (!reportRef || !report) return;

  const db = admin.firestore();
  const { reporterId, targetType, targetId, reason } = report;
  const targetDocPath = targetPath(targetType, targetId);
  const score = REASON_SCORES[reason];
  if (!reporterId || !targetDocPath || !score) {
    await reportRef.update({ status: "rejected", moderation_reason: "invalid_report" });
    return;
  }

  const caseId = stableId(`${targetType}:${targetId}`);
  const caseRef = db.doc(`moderation_cases/${caseId}`);
  const reporterRef = caseRef.collection("reporters").doc(reporterId);
  const targetRef = db.doc(targetDocPath);

  await db.runTransaction(async (transaction) => {
    const [reportSnap, targetSnap, caseSnap, reporterSnap] = await Promise.all([
      transaction.get(reportRef),
      transaction.get(targetRef),
      transaction.get(caseRef),
      transaction.get(reporterRef),
    ]);
    if (!reportSnap.exists || reportSnap.get("status") !== "open") return;
    if (!targetSnap.exists) {
      transaction.update(reportRef, {
        status: "rejected",
        moderation_reason: "target_not_found",
        processed_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      return;
    }

    const oldCount = Number(caseSnap.get("distinct_reporters")) || 0;
    const oldScore = Number(caseSnap.get("risk_score")) || 0;
    const isNewReporter = !reporterSnap.exists;
    const reporterCount = oldCount + (isNewReporter ? 1 : 0);
    const riskScore = oldScore + (isNewReporter ? score : 0);
    const disposition = getDisposition(targetType, reason, riskScore, reporterCount);
    const priority = caseSnap.get("priority") === "high" ||
      disposition.priority === "high" ? "high" : "normal";
    const now = admin.firestore.FieldValue.serverTimestamp();

    if (isNewReporter) {
      transaction.create(reporterRef, { reporter_id: reporterId, score, created_at: now });
    }
    transaction.set(caseRef, {
      target_type: targetType,
      target_id: targetId,
      distinct_reporters: reporterCount,
      risk_score: riskScore,
      priority,
      status: disposition.autoHide ? "auto_hidden" : "open",
      recommended_action: disposition.action,
      updated_at: now,
      created_at: caseSnap.exists ? caseSnap.get("created_at") : now,
    }, { merge: true });

    if (disposition.autoHide && targetType === "review") {
      transaction.update(targetRef, {
        moderation_status: "hidden",
        moderation_reason: "multiple_independent_reports",
        moderation_updated_at: now,
      });
    }
    transaction.update(reportRef, {
      status: disposition.autoHide ? "action_taken" : "triaged",
      risk_score: score,
      case_id: caseId,
      processed_at: now,
    });
  });
}

module.exports = { processReport, REASON_SCORES, getDisposition };
