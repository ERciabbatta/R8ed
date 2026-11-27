const admin = require("firebase-admin");
const {
  jobContribution,
  proposalContribution,
  reviewContribution,
  engagementContribution,
  notificationContribution,
} = require("./summary_stats");
const { recalculateTrustScore } = require("./trust_score");

admin.initializeApp();
const db = admin.firestore();
const apply = process.argv.includes("--apply");

async function main() {
  const [jobs, proposals, reviews, engagements, notifications, employers,
    oldDashboard, oldReviews, oldEngagements, oldNotifications, oldSources] =
    await Promise.all([
      db.collection("jobs").get(),
      db.collection("proposals").get(),
      db.collection("reviews").get(),
      db.collection("engagements").get(),
      db.collection("notifications").get(),
      db.collection("employers").get(),
      db.collection("dashboard_stats").get(),
      db.collection("review_stats").get(),
      db.collection("engagement_stats").get(),
      db.collection("notification_stats").get(),
      db.collection("summary_stat_sources").get(),
    ]);

  const dashboard = new Map();
  const reviewStats = new Map();
  const engagementStats = new Map();
  const notificationStats = new Map();
  const reviewMirrors = new Map();
  const sources = [];
  const increment = (map, key, values) => {
    const current = map.get(key) || {};
    for (const [field, value] of Object.entries(values)) {
      current[field] = (current[field] || 0) + value;
    }
    map.set(key, current);
  };

  for (const doc of jobs.docs) {
    const contribution = jobContribution(doc.data());
    if (!contribution.employer_id) continue;
    increment(dashboard, contribution.employer_id, {
      open_jobs: contribution.open_jobs,
      active_jobs: contribution.active_jobs,
    });
    sources.push({
      id: `job_${doc.id}`,
      contribution,
    });
  }
  for (const doc of proposals.docs) {
    const contribution = proposalContribution(doc.data());
    if (!contribution.employer_id) continue;
    increment(dashboard, contribution.employer_id, { proposals: 1 });
    sources.push({
      id: `proposal_${doc.id}`,
      contribution,
    });
  }
  for (const doc of reviews.docs) {
    const contribution = reviewContribution(doc.data());
    if (!contribution.target_id) continue;
    const statId = `${contribution.target_type}_${contribution.target_id}`;
    reviewMirrors.set(statId, contribution.target_type === "employer"
      ? [`employers/${contribution.target_id}`, `users/${contribution.target_id}`]
      : contribution.target_type === "worker"
        ? [`workers/${contribution.target_id}`, `users/${contribution.target_id}`]
        : [`employers/${contribution.target_id}`, `users/${contribution.target_id}`]);
    increment(reviewStats, statId, {
      count: contribution.count,
      score_sum: contribution.score_sum,
      weighted_score_sum: contribution.weighted_score_sum,
      weight_sum: contribution.weight_sum,
    });
    sources.push({
      id: `review_${doc.id}`,
      contribution,
    });
  }
  for (const doc of engagements.docs) {
    const contribution = engagementContribution(doc.data());
    if (!contribution.employer_id) continue;
    increment(engagementStats, contribution.employer_id, {
      completed_engagements: contribution.completed_engagements,
      cancelled_engagements: contribution.cancelled_engagements,
    });
    sources.push({
      id: `engagement_${doc.id}`,
      contribution,
    });
  }
  for (const doc of notifications.docs) {
    const contribution = notificationContribution(doc.data());
    if (!contribution.user_id) continue;
    increment(notificationStats, contribution.user_id, {
      unread_total: contribution.unread_total,
      unread_match: contribution.unread_match,
      unread_jobs: contribution.unread_jobs,
      unread_reviews: contribution.unread_reviews,
      unread_system: contribution.unread_system,
    });
    sources.push({
      id: `notification_${doc.id}`,
      contribution,
    });
  }

  const totals = {
    jobs: jobs.size,
    proposals: proposals.size,
    reviews: reviews.size,
    engagements: engagements.size,
    notifications: notifications.size,
    employers: employers.size,
    dashboardSummaries: dashboard.size,
    reviewSummaries: reviewStats.size,
    engagementSummaries: engagementStats.size,
    notificationSummaries: notificationStats.size,
    existingSummaries: oldDashboard.size + oldReviews.size +
      oldEngagements.size + oldNotifications.size,
    existingSourceRecords: oldSources.size,
  };
  console.log(JSON.stringify({ mode: apply ? "apply" : "dry-run", totals }, null, 2));
  if (!apply) return;

  const writer = db.bulkWriter();
  for (const doc of [
    ...oldDashboard.docs,
    ...oldReviews.docs,
    ...oldEngagements.docs,
    ...oldNotifications.docs,
    ...oldSources.docs,
  ]) {
    writer.delete(doc.ref);
  }
  await writer.close();

  const backfillTime = new Date().toISOString();
  const mirrorPaths = [...new Set([...reviewMirrors.values()].flat())];
  const mirrorSnapshots = await Promise.all(
    mirrorPaths.map((path) => db.doc(path).get())
  );
  const existingMirrors = new Set(
    mirrorSnapshots.filter((snapshot) => snapshot.exists).map((snapshot) => snapshot.ref.path)
  );
  const writeStats = db.bulkWriter();
  const updatedAt = admin.firestore.FieldValue.serverTimestamp();
  for (const [uid, values] of dashboard) {
    writeStats.set(db.doc(`dashboard_stats/${uid}`), {
      open_jobs: values.open_jobs || 0,
      active_jobs: values.active_jobs || 0,
      proposals: values.proposals || 0,
      updated_at: updatedAt,
    });
  }
  for (const [statId, values] of reviewStats) {
    writeStats.set(db.doc(`review_stats/${statId}`), {
      count: values.count || 0,
      score_sum: values.score_sum || 0,
      weighted_score_sum: values.weighted_score_sum || 0,
      weight_sum: values.weight_sum || 0,
      rating_average: values.count ? values.score_sum / values.count : 0,
      updated_at: updatedAt,
    });
    for (const mirrorPath of reviewMirrors.get(statId) || []) {
      if (!existingMirrors.has(mirrorPath)) continue;
      const personalReview = statId.startsWith("employer_person_");
      writeStats.set(db.doc(mirrorPath), {
        [personalReview ? "employer_person_reviews_count" : "reviews_count"]:
          values.count || 0,
        [personalReview ? "employer_person_rating_average" : "rating_average"]:
          values.count ? values.score_sum / values.count : 0,
      }, { merge: true });
    }
  }
  for (const [uid, values] of engagementStats) {
    writeStats.set(db.doc(`engagement_stats/${uid}`), {
      completed_engagements: values.completed_engagements || 0,
      cancelled_engagements: values.cancelled_engagements || 0,
      updated_at: updatedAt,
    });
  }
  for (const [uid, values] of notificationStats) {
    writeStats.set(db.doc(`notification_stats/${uid}`), {
      unread_total: values.unread_total || 0,
      unread_match: values.unread_match || 0,
      unread_jobs: values.unread_jobs || 0,
      unread_reviews: values.unread_reviews || 0,
      unread_system: values.unread_system || 0,
      updated_at: updatedAt,
    });
  }
  for (const source of sources) {
    writeStats.set(db.doc(`summary_stat_sources/${source.id}`), {
      event_time: backfillTime,
      contribution: source.contribution,
      updated_at: updatedAt,
    });
  }
  await writeStats.close();
  for (let start = 0; start < employers.docs.length; start += 25) {
    const batch = employers.docs.slice(start, start + 25);
    await Promise.all(batch.map((employer) =>
      recalculateTrustScore(employer.id)
    ));
  }
  console.log("Riepiloghi inizializzati.");
}

main().catch((error) => {
  console.error("Inizializzazione riepiloghi non riuscita:", error);
  process.exitCode = 1;
});
