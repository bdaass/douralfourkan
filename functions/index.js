const { onValueWritten } = require("firebase-functions/v2/database");
const admin = require('firebase-admin');

// Initialize Firebase Admin SDK
admin.initializeApp();

// Specify the correct region (replace 'europe-west1' with your database's region)
exports.onStudentHomeworkUpdate = onValueWritten({
  region: 'europe-west1', // Replace with your actual database region
  ref: '/homeworks/branches/{userBranch}/sections/{sectionName}/students/{studentID}/{studentName}', // Dynamic ref with parameters
}, async (event) => {
  const before = event.data.before.val();
  const after = event.data.after.val();

  const params = event.params; // Retrieve dynamic parameters
  const userBranch = params.userBranch;
  const sectionName = params.sectionName;
  const studentName = params.studentName;
  const studentID = params.studentID;

  console.log(`Homework updated for ${studentName} in ${userBranch}/${sectionName}:`, after);

  if (after !== before) {
    await sendNotificationToStudent(studentName, studentID, after);
  }
});

async function sendNotificationToStudent(studentName, studentID, updatedHomework) {
  if (typeof updatedHomework === "object" && updatedHomework !== null) {
    // Extract the latest date key dynamically
    const latestDateKey = Object.keys(updatedHomework).sort().pop(); // Get the latest date
    
    if (latestDateKey && Array.isArray(updatedHomework[latestDateKey])) {
      homeworkText = updatedHomework[latestDateKey].slice(-1)[0]; // Get the first (latest) message
    }
  } else if (typeof updatedHomework === "string") {
    homeworkText = updatedHomework; // If it's already a string, use it directly
  }

  const message = {
    notification: {
      title: 'واجب جديد',
      body: homeworkText,
    },
    topic: `homework_${studentID}`, // Customize topic to target a specific student
  };

  try {
    const response = await admin.messaging().send(message);
    console.log(`Notification sent successfully to ${studentName}:`, response);
  } catch (error) {
    console.error(`Error sending notification to ${studentName}:`, error);
  }
}
