# Local Notifications Implementation Guide

This project now includes `flutter_local_notifications` for displaying push notifications and local notifications on Android and iOS.

## Setup Complete ✓

### 1. Dependencies Added
- `flutter_local_notifications: ^17.1.1` added to pubspec.yaml

### 2. Configuration Done

#### Android (AndroidManifest.xml)
- Added `POST_NOTIFICATIONS` permission for Android 13+
- Notification channel configured in NotificationService

#### iOS (Info.plist)
- iOS handles notification permissions at runtime
- User will be prompted on first notification

#### Dart Code
- NotificationService initialized in main.dart
- Local notifications setup in NotificationService class

## How to Use

### 1. Basic Local Notification

```dart
import 'package:findamn/services/notification_service.dart';

// Show a simple notification
await NotificationService.showLocalNotification(
  id: 1,
  title: 'Welcome!',
  body: 'You have a new message',
  payload: 'message_123', // Optional: data passed when notification is tapped
);
```

### 2. Create Database Notification with Local Display

```dart
// This automatically shows both database notification and local notification
await NotificationService.createNotification(
  userId: 'user_id',
  title: 'New Claim',
  message: 'Someone claimed your item',
  type: 'claim_submitted',
  relatedItemId: 'item_123',
  showLocal: true, // Set to false if you only want database notification
);
```

### 3. Disable Local Display (Database Only)

```dart
await NotificationService.createNotification(
  userId: 'user_id',
  title: 'Background Sync',
  message: 'Data synchronized',
  type: 'sync_completed',
  showLocal: false, // Only saves to database, no device notification
);
```

### 4. Cancel Notifications

```dart
// Cancel specific notification
await NotificationService.cancelNotification(1);

// Cancel all notifications
await NotificationService.cancelAllNotifications();
```

## Notification Types Already Integrated

The system includes these pre-configured notifications:

### 1. New Claim Notification
```dart
await NotificationService.notifyItemOwnerOfClaim(
  itemId: 'item_123',
  claimantId: 'user_456'
);
// Shows: "Someone has claimed your item: [item title]"
```

### 2. Claim Status Update
```dart
await NotificationService.notifyClaimantOfStatusUpdate('claim_id');
// Shows: "Your claim for [item] has been [approved/rejected/disputed]"
```

### 3. Potential Item Match
```dart
await NotificationService.notifyPotentialMatches(
  itemId: 'item_123',
  potentialOwnerIds: ['user_1', 'user_2']
);
// Shows: "We found a [category] that might be yours: [item title]"
```

### 4. Reward Released
```dart
await NotificationService.notifyRewardReleased('reward_id');
// Shows: "Your reward of XAF [amount] for [item] has been released"
```

## Real-Time Notifications

Listen to real-time notifications from Supabase:

```dart
StreamBuilder<List<model.Notification>>(
  stream: NotificationService.listenToNotifications(),
  builder: (context, snapshot) {
    if (snapshot.hasData) {
      final notifications = snapshot.data ?? [];
      return ListView.builder(
        itemCount: notifications.length,
        itemBuilder: (context, index) {
          final notification = notifications[index];
          return ListTile(
            title: Text(notification.title),
            subtitle: Text(notification.message),
          );
        },
      );
    }
    return const SizedBox();
  },
)
```

## Database Notification Management

### Get User Notifications
```dart
// Get all notifications (50 per page by default)
final notifications = await NotificationService.getNotifications();

// Get only unread notifications
final unreadNotifications = await NotificationService.getNotifications(
  onlyUnread: true,
);

// Get with pagination
final page2 = await NotificationService.getNotifications(
  limit: 50,
  offset: 50,
);
```

### Mark as Read
```dart
// Mark single notification as read
await NotificationService.markAsRead('notification_id');

// Mark all as read
await NotificationService.markAllAsRead();
```

### Get Unread Count
```dart
final unreadCount = await NotificationService.getUnreadCount();
```

### Delete Notification
```dart
await NotificationService.deleteNotification('notification_id');
```

## Notification Callback Handling

When a user taps on a notification, the `onDidReceiveNotificationResponse` method is called with the payload. You can use this to navigate to relevant screens:

```dart
// The payload is passed when creating the notification
// Example payload: relatedItemId or any custom data

// In the onDidReceiveNotificationResponse method, you can:
// 1. Check the payload
// 2. Navigate to the relevant screen
// 3. Update UI state
```

## Android Notification Channel

The app uses a default notification channel:
- **ID**: `findamn_channel`
- **Name**: `Findamn Notifications`
- **Importance**: Maximum (High Priority)
- **Priority**: High

You can customize this in `NotificationService.showLocalNotification()` method.

## Permissions

### Android
- **Runtime Permission**: POST_NOTIFICATIONS (Android 13+)
- **Manifest Permission**: Added in AndroidManifest.xml

### iOS
- **Runtime Permission**: Requested on first notification
- **Alert, Badge, Sound**: All enabled

## Troubleshooting

### Notifications not showing on Android
1. Check if notification permissions are granted in device settings
2. Ensure `POST_NOTIFICATIONS` permission is in AndroidManifest.xml
3. Verify notification ID is unique (or use hashCode from DateTime)

### Notifications not showing on iOS
1. Check notification permissions in device settings
2. Ensure the app is not in foreground (use `onDidReceiveLocalNotification` for foreground)
3. Verify Info.plist has been updated

### Notification payload not working
1. Ensure payload is passed as String
2. Check `onDidReceiveNotificationResponse` for payload handling

## Example: Notification Badge Counter

```dart
// You can track unread notifications to show badge
final unreadCount = await NotificationService.getUnreadCount();

// Use this with flutter_app_badger or similar package
// to show badge on app icon
```

## Best Practices

1. **Use local notifications for immediate feedback** to the user while also saving to database
2. **Disable local notifications for background syncs** to avoid notification spam
3. **Always provide meaningful titles and messages**
4. **Use appropriate notification types** to categorize notifications
5. **Handle notification responses** to navigate to relevant content
6. **Clear notifications** when the related action is completed

## Integration Examples

### When a claim is submitted:
```dart
await NotificationService.notifyItemOwnerOfClaim(
  itemId: claimData['item_id'],
  claimantId: claimData['claimant_id'],
);
// Automatically shows both database and local notification
```

### When reward is approved:
```dart
await NotificationService.notifyRewardReleased(reward['id']);
// Item owner gets notified immediately with local notification
```

### Real-time updates:
```dart
StreamBuilder(
  stream: NotificationService.listenToNotifications(),
  builder: (context, snapshot) {
    // Rebuild UI with latest notifications
  },
)
```
