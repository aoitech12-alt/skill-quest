import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ─────────────────────────────────────────────────────────────────────────────
// NotificationService
// ─────────────────────────────────────────────────────────────────────────────
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _supabase = Supabase.instance.client;
  final _localNotifications = FlutterLocalNotificationsPlugin();

  static const _channelId = 'quizmaster_high';
  static const _channelName = 'QuizMaster Alerts';
  static const _channelDesc = 'Prize and game notifications';

  // ── Init ──────────────────────────────────────────────────────────────────
  Future<void> init() async {
    // 1. Android init settings
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // 2. iOS init settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // 3. Initialise plugin (positional argument — v18 API)
    await _localNotifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    // 4. Create Android notification channel
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.high,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // 5. Init OneSignal
    OneSignal.initialize('YOUR_ONESIGNAL_APP_ID'); // ← replace with your ID
    await OneSignal.Notifications.requestPermission(true);

    // 6. Save player ID to Supabase
    OneSignal.User.pushSubscription.addObserver((state) {
      final playerId = state.current.id;
      if (playerId != null) _savePlayerId(playerId);
    });
    final existingId = OneSignal.User.pushSubscription.id;
    if (existingId != null) _savePlayerId(existingId);

    // 7. Show in-app banner when notification arrives in foreground
    OneSignal.Notifications.addForegroundWillDisplayListener((event) {
      final notif = event.notification;
      showInAppBanner(
        title: notif.title ?? 'QuizMaster',
        body: notif.body ?? '',
      );
      event.preventDefault();
    });

    // 8. Handle notification tap
    OneSignal.Notifications.addClickListener((event) {
      _handleTap(event.notification.additionalData);
    });

    debugPrint('✅ NotificationService ready');
  }

  // ── Save OneSignal player ID ──────────────────────────────────────────────
  Future<void> _savePlayerId(String playerId) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;
    await _supabase.from('users').update({
      'onesignal_player_id': playerId,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', userId);
  }

  // ── Handle tap ────────────────────────────────────────────────────────────
  void _handleTap(Map<String, dynamic>? data) {
    if (data == null) return;
    debugPrint('🔔 Notification tapped: $data');
    // Add your navigation logic here based on data['type']
  }

  // ── Show local in-app banner ──────────────────────────────────────────────
  Future<void> showInAppBanner({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    // Positional arguments — v18 API
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  // ── Send push to a specific user (via Supabase queue) ────────────────────
  Future<void> sendPushToUser({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic> data = const {},
  }) async {
    final now = DateTime.now().toIso8601String();

    await _supabase.from('notification_queue').insert({
      'user_id': userId,
      'title': title,
      'body': body,
      'data': data,
      'sent': false,
      'created_at': now,
    });

    await _supabase.from('notification_history').insert({
      'user_id': userId,
      'title': title,
      'body': body,
      'data': data,
      'read': false,
      'created_at': now,
    });
  }

  // ── Broadcast to ALL users (admin) ────────────────────────────────────────
  Future<void> broadcastToAll({
    required String title,
    required String body,
  }) async {
    await _supabase.from('broadcasts').insert({
      'title': title,
      'body': body,
      'sent_by': _supabase.auth.currentUser?.id,
      'created_at': DateTime.now().toIso8601String(),
    });

    await _supabase.functions.invoke('send-broadcast', body: {
      'title': title,
      'body': body,
    });
  }

  // ── Get notifications stream for current user ─────────────────────────────
  Stream<List<Map<String, dynamic>>> getNotificationsStream() {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return const Stream.empty();

    return _supabase
        .from('notification_history')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(50)
        .map((rows) => rows.cast<Map<String, dynamic>>());
  }

  // ── Mark notification as read ─────────────────────────────────────────────
  Future<void> markAsRead(String notificationId) async {
    await _supabase
        .from('notification_history')
        .update({'read': true})
        .eq('id', notificationId);
  }

  // ── Unread count ──────────────────────────────────────────────────────────
  Future<int> getUnreadCount() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return 0;
    final res = await _supabase
        .from('notification_history')
        .select('id')
        .eq('user_id', userId)
        .eq('read', false);
    return (res as List).length;
  }
}