const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();
const PRIVATE_USER_FIELDS = [
  "email",
  "email_address",
  "phone",
  "phone_number",
  "personal_phone",
  "telefono",
  "birth_date",
  "birthDate",
  "date_of_birth",
  "fcm_tokens",
  "address",
];
const PRIVATE_ROLE_FIELDS = [
  "email",
  "email_address",
  "phone",
  "phone_number",
  "personal_phone",
  "telefono",
  "birth_date",
  "birthDate",
  "date_of_birth",
  "fcm_tokens",
  "address",
  "cv_url",
  "cv_updated_at",
];
const PUBLIC_PROFILE_FIELDS = [
  "first_name",
  "last_name",
  "owner_name",
  "full_name",
  "bio",
  "description",
  "roles",
  "city",
  "rating_average",
  "reviews_count",
  "reviews",
  "photo_url",
  "tags",
  "created_at",
];

function pick(data, fields) {
  return Object.fromEntries(
    fields.filter((field) => data[field] !== undefined)
      .map((field) => [field, data[field]])
  );
}

async function main() {
  const dryRun = process.argv.includes("--dry-run");
  let cursor = null;
  let migrated = 0;

  while (true) {
    let query = db.collection("users").orderBy(admin.firestore.FieldPath.documentId())
      .limit(100);
    if (cursor) query = query.startAfter(cursor);
    const snapshot = await query.get();
    if (snapshot.empty) break;

    for (const userDoc of snapshot.docs) {
      const uid = userDoc.id;
      const userData = userDoc.data();
      const role = userData.role;
      const roleCollection = role === "worker"
        ? "workers"
        : role === "employer" ? "employers" : null;
      const batch = db.batch();

      const privateUserData = pick(userData, PRIVATE_USER_FIELDS);
      let roleDoc = null;
      if (roleCollection) {
        roleDoc = await db.collection(roleCollection).doc(uid).get();
        const roleData = roleDoc.data() || {};
        for (const [source, destination] of [
          ["email", "email"],
          ["phone", "phone"],
          ["birth_date", "birth_date"],
          ["phone_number", "phone"],
          ["personal_phone", "phone"],
          ["telefono", "phone"],
          ["email_address", "email"],
          ["birthDate", "birth_date"],
          ["date_of_birth", "birth_date"],
        ]) {
          if (roleData[source] !== undefined && privateUserData[destination] === undefined) {
            privateUserData[destination] = roleData[source];
          }
        }
        for (const field of ["fcm_tokens"]) {
          const legacyTokens = roleData[field] || [];
          if (legacyTokens.length > 0) {
            privateUserData.fcm_tokens = [
              ...new Set([...(privateUserData.fcm_tokens || []), ...legacyTokens]),
            ];
          }
        }

        const publicProfile = { ...roleData };
        for (const field of PRIVATE_ROLE_FIELDS) delete publicProfile[field];
        for (const field of PUBLIC_PROFILE_FIELDS) {
          if (userData[field] !== undefined) publicProfile[field] = userData[field];
        }
        batch.set(db.collection(roleCollection).doc(uid), {
          ...publicProfile,
          ...Object.fromEntries(
            PRIVATE_ROLE_FIELDS.map((field) => [
              field,
              admin.firestore.FieldValue.delete(),
            ])
          ),
        }, { merge: true });

        if (role === "worker") {
          const privateWorkerData = pick(roleData, ["cv_url", "cv_updated_at"]);
          if (roleData.address !== undefined) privateUserData.address = roleData.address;
          if (Object.keys(privateWorkerData).length > 0) {
            batch.set(db.collection("private_workers").doc(uid), privateWorkerData, { merge: true });
          }
        } else {
          const privateEmployerData = pick(roleData, ["address"]);
          if (Object.keys(privateEmployerData).length > 0) {
            batch.set(db.collection("private_employers").doc(uid), privateEmployerData, { merge: true });
          }
        }
      }

      if (Object.keys(privateUserData).length > 0) {
        batch.set(db.collection("private_users").doc(uid), privateUserData, { merge: true });
      }
      batch.set(userDoc.ref, Object.fromEntries(
        PRIVATE_USER_FIELDS.map((field) => [
          field,
          admin.firestore.FieldValue.delete(),
        ])
      ), { merge: true });

      if (!dryRun) await batch.commit();
      migrated++;
    }

    cursor = snapshot.docs[snapshot.docs.length - 1];
    console.log(`${dryRun ? "Profili da migrare" : "Profili migrati"}: ${migrated}`);
  }

  console.log(
    `${dryRun ? "Simulazione completata" : "Migrazione completata"}. Profili: ${migrated}`
  );
}

main().catch((error) => {
  console.error("Migrazione profili non riuscita:", error.message);
  process.exitCode = 1;
});
