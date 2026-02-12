const functions = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

// 🔔 Send notification to topic
function sendLiveNotification(matchType) {
  const payload = {
    notification: {
      title: "🏀 Match Went Live!",
      body: `A ${matchType} is now live. Tap to watch now!`,
      sound: "default",
    },
    topic: "live_matches",
  };

  return admin.messaging().sendToTopic("live_matches", payload);
}

// ✅ Listen to /live_score/{matchId}/live
exports.notifyLiveScore = functions.database
  .ref("/live_score/{matchId}/live")
  .onUpdate((change, context) => {
    const before = change.before.val();
    const after = change.after.val();

    if (before !== true && after === true) {
      return sendLiveNotification("College Tournament Match");
    }
    return null;
  });

// ✅ Listen to /custom_live_score/{matchId}/live
exports.notifyCustomLiveScore = functions.database
  .ref("/custom_live_score/{matchId}/live")
  .onUpdate((change, context) => {
    const before = change.before.val();
    const after = change.after.val();

    if (before !== true && after === true) {
      return sendLiveNotification("Friendly or Custom Match");
    }
    return null;
  });
