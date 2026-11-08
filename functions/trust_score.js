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

function fieldValue(employer, user, field) {
  const source = ["first_name", "last_name", "phone", "birth_date"]
    .includes(field)
    ? user
    : employer;
  const aliases = {
    company: ["company", "company_name", "business_name", "name"],
    phone: ["phone", "phone_number"],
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

function calculateTrustScore(employer, user, reviews, engagements) {
  const profileFields = PROFILE_FIELDS.filter((field) => {
    const value = fieldValue(employer, user, field);
    return value != null && text(value) !== "";
  }).length;
  const profileScore = (profileFields / PROFILE_FIELDS.length) * 20;

  let reviewScore = 0;
  let weightedTotal = 0;
  let weightTotal = 0;
  let validReviewCount = 0;
  for (const review of reviews) {
    const score = Number(review.score ?? review.rating);
    if (!Number.isFinite(score) || score < 1 || score > 5) continue;
    const weight = Math.max(0.1, Math.min(Number(review.calculated_weight) || 1, 3));
    weightedTotal += score * weight;
    weightTotal += weight;
    validReviewCount++;
  }
  if (weightTotal > 0) {
    reviewScore = (weightedTotal / weightTotal / 5) * 40;
  }

  const completed = engagements.filter((engagement) =>
    ["completed", "completato", "closed", "chiuso"].includes(
      normalizedStatus(engagement.status)
    )
  ).length;
  const cancelled = engagements.filter((engagement) =>
    ["cancelled", "canceled", "annullato"].includes(
      normalizedStatus(engagement.status)
    )
  ).length;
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
  const userRef = db.doc(`users/${employerId}`);
  const [employerSnap, userSnap, reviewsSnap, engagementsSnap] =
    await Promise.all([
      employerRef.get(),
      userRef.get(),
      db.collection("reviews").where("employer_id", "==", employerId).get(),
      db.collection("engagements").where("employer_id", "==", employerId).get(),
    ]);
  if (!employerSnap.exists) return;

  const result = calculateTrustScore(
    employerSnap.data() || {},
    userSnap.data() || {},
    reviewsSnap.docs.map((doc) => doc.data()),
    engagementsSnap.docs.map((doc) => doc.data())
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
  recalculateTrustScore,
};
