const admin = require("firebase-admin");

const db = () => admin.firestore();
const serverTimestamp = () => admin.firestore.FieldValue.serverTimestamp();

function text(value) {
  return value == null ? "" : String(value).trim().toLowerCase();
}

function localParts(date) {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: "Europe/Rome",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(date);
  return Object.fromEntries(parts.map((part) => [part.type, part.value]));
}

function jobEndKey(job) {
  const rawDate = job.date;
  const date = rawDate && typeof rawDate.toDate === "function"
    ? rawDate.toDate()
    : rawDate instanceof Date ? rawDate : null;
  if (!date) return null;
  const parts = localParts(date);
  let year = Number(parts.year);
  let month = Number(parts.month);
  let day = Number(parts.day);
  const endMatch = /^(\d{1,2}):(\d{2})$/.exec(text(job.end));
  let hour = endMatch ? Number(endMatch[1]) : 23;
  let minute = endMatch ? Number(endMatch[2]) : 59;
  const startMatch = /^(\d{1,2}):(\d{2})$/.exec(text(job.start));
  if (startMatch && endMatch) {
    const startMinutes = Number(startMatch[1]) * 60 + Number(startMatch[2]);
    const endMinutes = hour * 60 + minute;
    if (endMinutes <= startMinutes) {
      const next = new Date(Date.UTC(year, month - 1, day + 1));
      year = next.getUTCFullYear();
      month = next.getUTCMonth() + 1;
      day = next.getUTCDate();
    }
  }
  return `${year.toString().padStart(4, "0")}${month.toString().padStart(2, "0")}` +
    `${day.toString().padStart(2, "0")}${hour.toString().padStart(2, "0")}` +
    `${minute.toString().padStart(2, "0")}`;
}

function jobContribution(job) {
  if (!job || typeof job.employer_id !== "string" || !job.employer_id) {
    return {};
  }
  const status = text(job.status);
  const cancelled = ["cancelled", "canceled", "annullato"].includes(status);
  const completed = ["completed", "completato", "closed", "chiuso"]
    .includes(status);
  const end = jobEndKey(job);
  const now = localParts(new Date());
  const nowKey = `${now.year}${now.month}${now.day}${now.hour}${now.minute}`;
  const expired = end != null && end <= nowKey;
  const requiredValue = job.required_workers ?? job.people_needed ??
    job.workers_needed ?? job.slots ?? 1;
  const required = Math.max(1, Number.parseInt(String(requiredValue), 10) || 1);
  const assigned = Array.isArray(job.assigned_worker_ids)
    ? [...new Set(job.assigned_worker_ids.map(String).filter(Boolean))]
    : job.assigned_worker_id ? [String(job.assigned_worker_id)] : [];
  const open = !cancelled && !completed && !expired &&
    assigned.length < required;
  const active = assigned.length > 0 && !cancelled && !completed;
  return {
    employer_id: job.employer_id,
    open_jobs: open ? 1 : 0,
    active_jobs: active ? 1 : 0,
    proposals: 0,
  };
}

function proposalContribution(proposal) {
  if (!proposal || typeof proposal.employer_id !== "string" ||
      !proposal.employer_id) return {};
  return {
    employer_id: proposal.employer_id,
    open_jobs: 0,
    active_jobs: 0,
    proposals: 1,
  };
}

function reviewContribution(review) {
  if (!review || review.moderation_status === "hidden") return {};
  const score = Number(review.score ?? review.rating);
  if (!Number.isFinite(score) || score < 1 || score > 5) return {};
  const targetType = review.employer_id ? "employer"
    : review.worker_id ? "worker"
      : review.employer_person_id ? "employer_person" : "";
  const targetId = review.employer_id || review.worker_id ||
    review.employer_person_id || "";
  if (!targetType || typeof targetId !== "string" || !targetId) return {};
  const weight = Math.max(
    0.1,
    Math.min(Number(review.calculated_weight) || 1, 3)
  );
  return {
    target_type: targetType,
    target_id: targetId,
    count: 1,
    score_sum: score,
    weighted_score_sum: score * weight,
    weight_sum: weight,
  };
}

function engagementContribution(engagement) {
  if (!engagement || typeof engagement.employer_id !== "string" ||
      !engagement.employer_id) return {};
  const status = text(engagement.status).replaceAll(" ", "_");
  const completed = ["completed", "completato", "closed", "chiuso"]
    .includes(status);
  const cancelled = ["cancelled", "canceled", "annullato"].includes(status);
  return {
    employer_id: engagement.employer_id,
    completed_engagements: completed ? 1 : 0,
    cancelled_engagements: cancelled ? 1 : 0,
  };
}

function notificationContribution(notification) {
  if (!notification || notification.read === true ||
      typeof notification.user_id !== "string" || !notification.user_id) {
    return {};
  }
  const type = text(notification.type);
  const category = ["match", "proposal_accepted"].includes(type) ? "match"
    : ["proposal_rejected", "checkin", "opportunity"].includes(type) ? "jobs"
      : type === "review" ? "reviews" : "system";
  return {
    user_id: notification.user_id,
    unread_total: 1,
    unread_match: category === "match" ? 1 : 0,
    unread_jobs: category === "jobs" ? 1 : 0,
    unread_reviews: category === "reviews" ? 1 : 0,
    unread_system: category === "system" ? 1 : 0,
  };
}

async function applyContribution({
  kind,
  sourceId,
  eventTime,
  nextContribution,
  statPathFor,
  mirrorPathFor,
  fields,
}) {
  const firestore = db();
  const sourceRef = firestore.doc(`summary_stat_sources/${kind}_${sourceId}`);
  const nextTime = eventTime || new Date().toISOString();

  await firestore.runTransaction(async (transaction) => {
    const sourceSnap = await transaction.get(sourceRef);
    const previous = sourceSnap.data() || {};
    if (previous.event_time && previous.event_time >= nextTime) return;

    const previousValue = previous.contribution || {};
    const nextValue = nextContribution || {};
    const oldStatPath = statPathFor(previousValue);
    const newStatPath = statPathFor(nextValue);
    const statPaths = [...new Set([oldStatPath, newStatPath].filter(Boolean))];
    const statRefs = statPaths.map((path) => firestore.doc(path));
    const mirrorPaths = new Map();
    if (mirrorPathFor) {
      const paths = (value) => {
        const result = mirrorPathFor(value);
        return Array.isArray(result) ? result : result ? [result] : [];
      };
      if (oldStatPath) mirrorPaths.set(oldStatPath, paths(previousValue));
      if (newStatPath) mirrorPaths.set(newStatPath, paths(nextValue));
    }
    const allMirrorPaths = [...new Set([...mirrorPaths.values()].flat())];
    const mirrorRefs = allMirrorPaths
      .map((path) => firestore.doc(path));
    const allRefs = [...statRefs, ...mirrorRefs];
    const allSnaps = await Promise.all(allRefs.map((ref) => transaction.get(ref)));
    const statSnaps = allSnaps.slice(0, statRefs.length);
    const mirrorSnapByPath = new Map(allMirrorPaths.map((path, index) => [
      path,
      allSnaps[statRefs.length + index],
    ]));
    const currentByPath = new Map(statPaths.map((path, i) => [
      path,
      statSnaps[i].data() || {},
    ]));
    const nextByPath = new Map();

    for (const path of statPaths) {
      const current = currentByPath.get(path);
      const nextStats = { ...current };
      for (const field of fields) {
        const oldDelta = oldStatPath === path ? Number(previousValue[field]) || 0 : 0;
        const newDelta = newStatPath === path ? Number(nextValue[field]) || 0 : 0;
        nextStats[field] = Math.max(0, (Number(current[field]) || 0) - oldDelta + newDelta);
      }
      if (path.startsWith("review_stats/")) {
        nextStats.rating_average = nextStats.count > 0
          ? nextStats.score_sum / nextStats.count
          : 0;
      }
      nextStats.updated_at = serverTimestamp();
      transaction.set(firestore.doc(path), nextStats, { merge: true });
      nextByPath.set(path, nextStats);
    }

    for (const [statPath, paths] of mirrorPaths) {
      const stats = nextByPath.get(statPath) || {};
      const count = Number(stats.count) || 0;
      for (const mirrorPath of paths) {
        const mirrorSnap = mirrorSnapByPath.get(mirrorPath);
        if (!mirrorSnap?.exists) continue;
        const personalReview = statPath.startsWith(
          "review_stats/employer_person_"
        );
        transaction.set(firestore.doc(mirrorPath), {
          [personalReview ? "employer_person_reviews_count" : "reviews_count"]:
            count,
          [personalReview ? "employer_person_rating_average" : "rating_average"]:
            count > 0
            ? (Number(stats.score_sum) || 0) / count
            : 0,
        }, { merge: true });
      }
    }

    transaction.set(sourceRef, {
      event_time: nextTime,
      contribution: nextValue,
      updated_at: serverTimestamp(),
    });
  });
}

exports.syncDashboardStats = async (event, kind) => {
  const after = event.data?.after?.data();
  const derive = kind === "job" ? jobContribution : proposalContribution;
  await applyContribution({
    kind,
    sourceId: event.params[kind === "job" ? "jobId" : "proposalId"],
    eventTime: event.time,
    nextContribution: derive(after),
    statPathFor: (value) => value.employer_id
      ? `dashboard_stats/${value.employer_id}` : null,
    fields: ["open_jobs", "active_jobs", "proposals"],
  });
};

exports.syncReviewStats = async (event) => {
  const after = event.data?.after?.data();
  const contribution = reviewContribution(after);
  await applyContribution({
    kind: "review",
    sourceId: event.params.reviewId,
    eventTime: event.time,
    nextContribution: contribution,
    statPathFor: (value) => value.target_id
      ? `review_stats/${value.target_type}_${value.target_id}` : null,
    mirrorPathFor: (value) => {
      if (!value.target_id) return null;
      if (value.target_type === "employer") {
        return [`employers/${value.target_id}`, `users/${value.target_id}`];
      }
      if (value.target_type === "worker") {
        return [`workers/${value.target_id}`, `users/${value.target_id}`];
      }
      if (value.target_type === "employer_person") {
        return [`employers/${value.target_id}`, `users/${value.target_id}`];
      }
      return null;
    },
    fields: ["count", "score_sum", "weighted_score_sum", "weight_sum"],
  });
};

exports.syncEngagementStats = async (event) => {
  const after = event.data?.after?.data();
  await applyContribution({
    kind: "engagement",
    sourceId: event.params.engagementId,
    eventTime: event.time,
    nextContribution: engagementContribution(after),
    statPathFor: (value) => value.employer_id
      ? `engagement_stats/${value.employer_id}` : null,
    fields: ["completed_engagements", "cancelled_engagements"],
  });
};

exports.syncNotificationStats = async (event) => {
  const after = event.data?.after?.data();
  await applyContribution({
    kind: "notification",
    sourceId: event.params.id,
    eventTime: event.time,
    nextContribution: notificationContribution(after),
    statPathFor: (value) => value.user_id
      ? `notification_stats/${value.user_id}` : null,
    fields: [
      "unread_total",
      "unread_match",
      "unread_jobs",
      "unread_reviews",
      "unread_system",
    ],
  });
};

exports.jobContribution = jobContribution;
exports.proposalContribution = proposalContribution;
exports.reviewContribution = reviewContribution;
exports.engagementContribution = engagementContribution;
exports.notificationContribution = notificationContribution;
