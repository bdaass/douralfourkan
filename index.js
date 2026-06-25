/*
const admin = require('firebase-admin');

const serviceAccount = require('./serviceAccountKey.json'); // Path to your downloaded key
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: "https://flutterdour-default-rtdb.europe-west1.firebasedatabase.app",
});



// Reference the 'homeworks' field in the Realtime Database
const homeworkRef = admin.database().ref('/homeworks');

// Listen for changes in the 'homeworks' field
homeworkRef.on('value', (snapshot) => {
  const updatedHomework = snapshot.val();
  console.log('Homework field updated:', updatedHomework);

  // Send a notification to the topic 'homework_updates'
  sendNotificationToTopic('homework_updates', updatedHomework);
});

function sendNotificationToTopic(topic, updatedHomework) {
  const message = {
    notification: {
      title: 'Homework Updated',
      body: `The homework field has been updated to: ${updatedHomework}`,
    },
    topic: topic, // Specify the topic
  };

  admin.messaging().send(message)
    .then((response) => {
      console.log('Notification sent successfully to topic:', response);
    })
    .catch((error) => {
      console.error('Error sending notification to topic:', error);
    });
}
*/

const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json'); // Path to your downloaded service account key

// Initialize Firebase Admin SDK with service account credentials
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: "https://flutterdour-default-rtdb.europe-west1.firebasedatabase.app", // Replace with your actual database URL
});

// Reference the 'homeworks' node in Firebase Realtime Database
const homeworkRef = admin.database().ref('/homeworks');

// Listen for changes in the 'homeworks' node
homeworkRef.on('value', (snapshot) => {
  const updatedHomework = snapshot.val(); // Get the updated value from the database
  console.log('Homework field updated:', updatedHomework);

  // Call the function to send a notification to the topic
  sendNotificationToTopic('homework_updates', updatedHomework);
});

// Function to send a notification to a topic
function sendNotificationToTopic(topic, updatedHomework) {
  // Prepare the notification message
  const message = {
    notification: {
      title: 'Homework Updated', // The title of the notification
      body: `The homework field has been updated to: ${updatedHomework}`, // The body message with updated homework details
    },
    topic: topic, // The topic to which the message will be sent
  };

  // Send the notification to the topic using Firebase Messaging
  admin.messaging().send(message)
    .then((response) => {
      console.log('Notification sent successfully to topic:', response);
    })
    .catch((error) => {
      console.error('Error sending notification to topic:', error);
    });
}

