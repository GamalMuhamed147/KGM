importScripts('https://www.gstatic.com/firebasejs/9.6.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/9.6.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: "AIzaSyDEdaxCtQl3dcc7PF4R-4hktWOXrsLZscK",
  authDomain: "kgmrealestate.firebaseapp.com",
  projectId: "kgmrealestate",
  storageBucket: "kgmrealestate.appspot.com",
  messagingSenderId: "887306184337",
  appId: "1:887306184337:web:60d7716320b6c7820b4130"
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage(function(payload) {
  console.log('[firebase-messaging-sw.js] Received background message ', payload);

  const notificationTitle = payload.notification.title;
  const notificationOptions = {
    body: payload.notification.body,
    icon: '/icons/logo.png'
  };

  self.registration.showNotification(notificationTitle, notificationOptions);
});
