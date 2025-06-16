const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

exports.cloneFlatData = functions.https.onRequest(async (req, res) => {
  const project = req.query.project;
  const fromFlat = req.query.from;
  const toFlat = req.query.to;

  if (!project || !fromFlat || !toFlat) {
    return res.status(400).json({
      error: "Missing required query parameters: project, from, or to"
    });
  }

  try {
    const fromRef = db
      .collection("projects")
      .doc(project)
      .collection("flats")
      .doc(fromFlat);

    const toRef = db
      .collection("projects")
      .doc(project)
      .collection("flats")
      .doc(toFlat);

    const snapshot = await fromRef.get();

    if (!snapshot.exists) {
      return res.status(404).json({
        error: `Flat '${fromFlat}' does not exist in project '${project}'`
      });
    }

    const data = snapshot.data();

    // تقدر تعدل القيم قبل النسخ لو حبيت
    // delete data.tenantName;
    // data.contractUrl = "";

    await toRef.set(data);

    return res.status(200).json({
      message: `Flat data copied from ${fromFlat} to ${toFlat} in project ${project}`
    });
  } catch (error) {
    console.error("Error cloning flat data:", error);
    return res.status(500).json({ error: error.message });
  }
});
