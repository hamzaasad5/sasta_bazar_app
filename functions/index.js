const { createHash } = require('node:crypto');
const { getAuth } = require('firebase-admin/auth');
const { initializeApp } = require('firebase-admin/app');
const { getFirestore, FieldValue } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { setGlobalOptions } = require('firebase-functions/v2');
const { onDocumentCreated, onDocumentUpdated } = require('firebase-functions/v2/firestore');
const { HttpsError, onCall } = require('firebase-functions/v2/https');

initializeApp();
setGlobalOptions({ region: 'asia-south1', maxInstances: 10 });

const db = getFirestore();
const messaging = getMessaging();
const tokenCollection = (uid) => db.collection('users').doc(uid).collection('pushTokens');

function requireAuth(request) {
  if (!request.auth) {
    throw new HttpsError('unauthenticated', 'Sign in to manage push notifications.');
  }
  return request.auth.uid;
}

async function requireAdmin(uid) {
  const user = await db.collection('users').doc(uid).get();
  if (!user.exists || user.get('role') !== 'admin') {
    throw new HttpsError('permission-denied', 'Only admins can send announcements.');
  }
}

exports.registerPushToken = onCall(async (request) => {
  const uid = requireAuth(request);
  const { token, enabled, platform, preferences } = request.data || {};
  if (typeof token !== 'string' || token.length < 20 || token.length > 4096) {
    throw new HttpsError('invalid-argument', 'A valid FCM device token is required.');
  }

  const tokenId = createHash('sha256').update(token).digest('hex');
  const safePreferences = {
    orderUpdates: preferences?.orderUpdates !== false,
    deliveryNotifications: preferences?.deliveryNotifications !== false,
    marketing: preferences?.marketing !== false,
  };
  await tokenCollection(uid).doc(tokenId).set({
    token,
    enabled: enabled !== false,
    platform: typeof platform === 'string' ? platform.slice(0, 20) : 'unknown',
    preferences: safePreferences,
    updatedAt: FieldValue.serverTimestamp(),
  }, { merge: true });
  return { registered: enabled !== false };
});

exports.unregisterPushToken = onCall(async (request) => {
  const uid = requireAuth(request);
  const token = request.data?.token;
  if (typeof token !== 'string' || token.length < 20 || token.length > 4096) {
    throw new HttpsError('invalid-argument', 'A valid FCM device token is required.');
  }
  const tokenId = createHash('sha256').update(token).digest('hex');
  await tokenCollection(uid).doc(tokenId).delete();
  return { unregistered: true };
});

async function deleteMatchingDocuments(query) {
  let deleted = 0;
  while (true) {
    const snapshot = await query.limit(400).get();
    if (snapshot.empty) break;
    const batch = db.batch();
    snapshot.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
    deleted += snapshot.size;
  }
  return deleted;
}

exports.deleteMyAccount = onCall(async (request) => {
  const uid = requireAuth(request);
  const userRef = db.collection('users').doc(uid);

  // Remove directly identifying or account-linked user records first. Repeated
  // calls remain safe if the request is retried after a partial failure.
  await Promise.all([
    deleteMatchingDocuments(db.collection('addresses').where('userId', '==', uid)),
    deleteMatchingDocuments(db.collection('reviews').where('userId', '==', uid)),
    deleteMatchingDocuments(userRef.collection('paymentMethods')),
    deleteMatchingDocuments(tokenCollection(uid)),
  ]);

  const orders = await db.collection('orders').where('userId', '==', uid).get();
  for (let offset = 0; offset < orders.docs.length; offset += 400) {
    const batch = db.batch();
    orders.docs.slice(offset, offset + 400).forEach((order) => {
      batch.update(order.ref, {
        userId: FieldValue.delete(),
        userName: 'Deleted customer',
        email: FieldValue.delete(),
        customerEmail: FieldValue.delete(),
        recipientName: FieldValue.delete(),
        phoneNumber: FieldValue.delete(),
        recipientPhone: FieldValue.delete(),
        shippingAddress: FieldValue.delete(),
        address: FieldValue.delete(),
        customerDataDeletedAt: FieldValue.serverTimestamp(),
      });
    });
    await batch.commit();
  }

  await userRef.delete();
  await getAuth().deleteUser(uid);
  return { deleted: true, deidentifiedOrders: orders.size };
});

async function sendToUids(uids, notification, data, preference) {
  const uniqueUids = [...new Set(uids.filter((uid) => typeof uid === 'string' && uid))];
  const tokenDocs = [];
  for (const uid of uniqueUids) {
    const snapshot = await tokenCollection(uid).where('enabled', '==', true).get();
    for (const doc of snapshot.docs) {
      const preferences = Array.isArray(preference) ? preference : [preference];
      if (preferences.every((key) => doc.get(`preferences.${key}`) === false)) continue;
      const token = doc.get('token');
      if (typeof token === 'string' && token.length > 0) {
        tokenDocs.push({ token, ref: doc.ref });
      }
    }
  }

  let deliveredDevices = 0;
  const staleRefs = [];
  for (let offset = 0; offset < tokenDocs.length; offset += 500) {
    const chunk = tokenDocs.slice(offset, offset + 500);
    const result = await messaging.sendEachForMulticast({
      tokens: chunk.map((entry) => entry.token),
      notification,
      data: Object.fromEntries(Object.entries(data).map(([key, value]) => [key, String(value)])),
      android: {
        priority: 'high',
        notification: { channelId: 'order_updates', sound: 'default' },
      },
      apns: { payload: { aps: { sound: 'default' } } },
    });
    deliveredDevices += result.successCount;
    result.responses.forEach((response, index) => {
      const code = response.error?.code;
      if (code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token') {
        staleRefs.push(chunk[index].ref);
      }
    });
  }
  await Promise.all(staleRefs.map((ref) => ref.delete()));
  return deliveredDevices;
}

async function sendToAdmins(notification, data) {
  const admins = await db.collection('users').where('role', '==', 'admin').get();
  return sendToUids(admins.docs.map((doc) => doc.id), notification, data, 'orderUpdates');
}

exports.notifyOnOrderPlaced = onDocumentCreated('orders/{orderId}', async (event) => {
  const order = event.data?.data();
  if (!order) return;
  const orderId = event.params.orderId;
  const shortId = orderId.slice(-6).toUpperCase();
  const amount = Number(order.totalAmount || 0).toLocaleString('en-PK');

  const tasks = [sendToAdmins(
    { title: 'New order received', body: `${order.userName || 'A customer'} placed order #${shortId} (PKR ${amount}).` },
    { kind: 'order', orderId, status: 'pending', audience: 'admin' },
  )];
  if (order.userId) {
    tasks.push(sendToUids(
      [order.userId],
      { title: 'Order received', body: `We received order #${shortId}. We’ll keep you updated.` },
      { kind: 'order', orderId, status: 'pending', audience: 'customer' },
      'orderUpdates',
    ));
  }
  await Promise.all(tasks);
});

const statusMessages = {
  pending: ['Order received', 'We received your order and will confirm it shortly.'],
  processing: ['Order processed', 'Your order is being prepared.'],
  processed: ['Order processed', 'Your order is being prepared.'],
  shipped: ['Order shipped', 'Your order is on its way.'],
  delivered: ['Order delivered', 'Your order has been delivered.'],
  completed: ['Order delivered', 'Your order has been delivered.'],
  cancelled: ['Order cancelled', 'Your order has been cancelled.'],
  canceled: ['Order cancelled', 'Your order has been cancelled.'],
};

exports.notifyOnOrderStatusChanged = onDocumentUpdated('orders/{orderId}', async (event) => {
  const before = event.data?.before.data();
  const after = event.data?.after.data();
  if (!before || !after) return;
  const previousStatus = String(before.status || '').trim().toLowerCase();
  const status = String(after.status || '').trim().toLowerCase();
  if (!status || previousStatus === status) return;

  const [title, message] = statusMessages[status] || [
    'Order update', `Your order status is now ${status.replaceAll('_', ' ')}.`,
  ];
  const orderId = event.params.orderId;
  const shortId = orderId.slice(-6).toUpperCase();
  const body = `${message} (Order #${shortId})`;

  const tasks = [];
  if (after.userId) {
    tasks.push(sendToUids(
      [after.userId],
      { title, body },
      { kind: 'order', orderId, status, audience: 'customer' },
      // Every lifecycle transition follows the same user-controlled order
      // updates preference, including shipped, delivered, and cancelled.
      status === 'delivered' || status === 'completed'
          ? ['orderUpdates', 'deliveryNotifications']
          : 'orderUpdates',
    ));
  }
  if (status === 'cancelled') {
    tasks.push(sendToAdmins(
      { title: 'Order cancelled', body: `Order #${shortId} was cancelled.` },
      { kind: 'order', orderId, status, audience: 'admin' },
    ));
  }
  const results = await Promise.allSettled(tasks);
  const failures = results.filter((result) => result.status === 'rejected');
  if (failures.length > 0) {
    console.error(`Failed to send order #${shortId} status notification (${status})`,
      failures.map((failure) => failure.reason));
    throw failures[0].reason;
  }
});

exports.sendAdminAnnouncement = onCall(async (request) => {
  const uid = requireAuth(request);
  await requireAdmin(uid);
  const title = typeof request.data?.title === 'string' ? request.data.title.trim() : '';
  const body = typeof request.data?.body === 'string' ? request.data.body.trim() : '';
  if (!title || title.length > 100 || !body || body.length > 500) {
    throw new HttpsError('invalid-argument', 'Enter a title (up to 100 characters) and message (up to 500 characters).');
  }

  const users = await db.collection('users').get();
  const deliveredDevices = await sendToUids(
    users.docs.map((doc) => doc.id),
    { title, body },
    { kind: 'announcement', audience: 'all' },
    'marketing',
  );
  await db.collection('notifications').add({
    title,
    message: body,
    type: 'announcement',
    audience: 'all',
    sentAt: FieldValue.serverTimestamp(),
    createdBy: uid,
    deliveredDevices,
  });
  return { deliveredDevices };
});
