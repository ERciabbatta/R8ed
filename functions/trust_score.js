const admin = require("firebase-admin");

const PROFILE_FIELDS = [
  "company",
  "vat_number",
  "address",
  "first_name",
  "last_name",
  "phone",
  "birth_date",
];

function fieldValue(employer, privateUser, privateEmployer, field) {
  const source = ["phone", "birth_date"].includes(field)
    ? privateUser
    : field === "address" ? privateEmployer : employer;
  const aliases = {
    company: ["company", "company_name", "business_name", "name"],
    phone: ["phone", "phone_number", "personal_phone", "telefono"],
    birth_date: ["birth_date", "birthDate", "date_of_birth"],
  };
  for (const key of aliases[field] || [field]) {
    if (source[key] != null && text(source[key]) !== "") return source[key];
  }
  return null;
}

function text(value) {
  return value == null ? "" : String(value).trim();
}

function normalizedStatus(value) {
  return text(value).toLowerCase().replaceAll(" ", "_");
}

function calculateTrustScore(
  employer,
  privateUser,
  privateEmployer,
  reviews,
  engagements
) {
  let count = 0;
  let weightedScoreSum = 0;
  let weightSum = 0;
  for (const review of reviews) {
    if (review.moderation_status === "hidden") continue;
    const score = Number(review.score ?? review.rating);
    if (!Number.isFinite(score) || score < 1 || score > 5) continue;
    const weight = Math.max(0.1, Math.min(Number(review.calculated_weight) || 1, 3));
    count++;
    weightedScoreSum += score * weight;
    weightSum += weight;
  }

  let completed = 0;
  let cancelled = 0;
  for (const engagement of engagements) {
    const status = normalizedStatus(engagement.status);
    if (["completed", "completato", "closed", "chiuso"].includes(status)) {
      completed++;
    } else if (["cancelled", "canceled", "annullato"].includes(status)) {
      cancelled++;
    }
  }

  return calculateTrustScoreFromStats(
    employer,
    privateUser,
    privateEmployer,
    { count, weighted_score_sum: weightedScoreSum, weight_sum: weightSum },
    { completed_engagements: completed, cancelled_engagements: cancelled }
  );
}

function calculateTrustScoreFromStats(
  employer,
  privateUser,
  privateEmployer,
  reviewStats,
  engagementStats
) {
  const profileFields = PROFILE_FIELDS.filter((field) => {
    const value = fieldValue(employer, privateUser, privateEmployer, field);
    return value != null && text(value) !== "";
  }).length;
  const profileScore = (profileFields / PROFILE_FIELDS.length) * 20;

  const weightedTotal = Number(reviewStats.weighted_score_sum) || 0;
  const weightTotal = Number(reviewStats.weight_sum) || 0;
  const validReviewCount = Number(reviewStats.count) || 0;
  let reviewScore = 0;
  if (weightTotal > 0) {
    reviewScore = (weightedTotal / weightTotal / 5) * 40;
  }

  const completed = Number(engagementStats.completed_engagements) || 0;
  const cancelled = Number(engagementStats.cancelled_engagements) || 0;
  const completedScore = Math.min(completed / 10, 1) * 25;
  const reliabilityScore = completed + cancelled === 0
    ? 0
    : (completed / (completed + cancelled)) * 15;
  const score = Math.round(
    Math.max(0, Math.min(100, profileScore + reviewScore +
      completedScore + reliabilityScore))
  );

  return {
    trust_score: score,
    trust_score_breakdown: {
      profile: Math.round(profileScore * 100) / 100,
      reviews: Math.round(reviewScore * 100) / 100,
      completed_engagements: Math.round(completedScore * 100) / 100,
      reliability: Math.round(reliabilityScore * 100) / 100,
      reviews_count: validReviewCount,
      completed_count: completed,
      cancelled_count: cancelled,
    },
    trust_score_updated_at: admin.firestore.FieldValue.serverTimestamp(),
  };
}

async function recalculateTrustScore(employerId) {
  if (!employerId) return;
  const db = admin.firestore();
  const employerRef = db.doc(`employers/${employerId}`);
  const privateUserRef = db.doc(`private_users/${employerId}`);
  const privateEmployerRef = db.doc(`private_employers/${employerId}`);
  const [employerSnap, privateUserSnap, privateEmployerSnap, reviewStatsSnap,
    engagementStatsSnap] =
    await Promise.all([
      employerRef.get(),
      privateUserRef.get(),
      privateEmployerRef.get(),
      db.doc(`review_stats/employer_${employerId}`).get(),
      db.doc(`engagement_stats/${employerId}`).get(),
    ]);
  if (!employerSnap.exists) return;

  const result = calculateTrustScoreFromStats(
    employerSnap.data() || {},
    privateUserSnap.data() || {},
    privateEmployerSnap.data() || {},
    reviewStatsSnap.data() || {},
    engagementStatsSnap.data() || {}
  );
  const current = employerSnap.data() || {};
  if (
    current.trust_score === result.trust_score &&
    JSON.stringify(current.trust_score_breakdown || {}) ===
      JSON.stringify(result.trust_score_breakdown || {})
  ) {
    return;
  }
  await employerRef.set(result, {merge: true});
}

module.exports = {
  calculateTrustScore,
  calculateTrustScoreFromStats,
  recalculateTrustScore,
};
