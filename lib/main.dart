// ============================================================
// main.dart — FIXED: Notifications work in ALL app states
// Foreground  → heads-up popup (Android) + banner (iOS)
// Background  → system tray notification, tap opens app
// Terminated  → system tray notification, tap opens app
//
// Also: _AuthGate forces navigation to LoginScreen the instant
// AuthProvider.isLoggedIn becomes false (e.g. inactivity timeout),
// and a global Listener resets the inactivity timer on any tap
// anywhere in the app.
// ============================================================
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'theme/app_theme.dart';
import 'services/auth_provider.dart';
import 'services/api_service.dart';
import 'screens/login_screen.dart';
import 'screens/pending_screen.dart';
import 'services/registration_service.dart';
import 'screens/main_nav.dart';
import 'screens/notifications_screen.dart';
import 'screens/events_screen.dart';

// ── Global navigator key ──────────────────────────────────────────────────────
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ── Notification channel constants ────────────────────────────────────────────
const String _kChannelId   = 'tabor_high_channel';
const String _kChannelName = 'Tabor Notifications';
const String _kChannelDesc = 'Church announcements, events and messages';

// ── Local notifications plugin (global) ──────────────────────────────────────
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// ── Android notification channel (must be created before any notification) ───
const AndroidNotificationChannel _androidChannel = AndroidNotificationChannel(
  _kChannelId,
  _kChannelName,
  description: _kChannelDesc,
  importance: Importance.max,       // heads-up on Android
  playSound: true,
  enableVibration: true,
  showBadge: true,
);

// ─────────────────────────────────────────────────────────────────────────────
// BACKGROUND handler — MUST be top-level (not a closure / class method)
// Called when app is in background or terminated by OS
// ─────────────────────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Re-init Firebase in the background isolate
  await Firebase.initializeApp();

  // Show local notification so it appears in the system tray
  // (FCM data-only messages won't auto-show — this makes them visible)
  final notification = message.notification;
  if (notification != null) {
    flutterLocalNotificationsPlugin.show(
      message.hashCode,
      notification.title ?? 'Tabor',
      notification.body ?? '',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _kChannelId,
          _kChannelName,
          channelDescription: _kChannelDesc,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
          channelShowBadge: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Local notifications setup
// ─────────────────────────────────────────────────────────────────────────────
Future<void> _initLocalNotifications() async {
  // 1. Create the Android high-importance channel FIRST
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_androidChannel);

  // 2. Initialize plugin with tap callback
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const ios = DarwinInitializationSettings(
    requestAlertPermission: false, // we ask later via FCM
    requestBadgePermission: false,
    requestSoundPermission: false,
  );

  await flutterLocalNotificationsPlugin.initialize(
    const InitializationSettings(android: android, iOS: ios),
    // Handle notification tap while app is open (foreground local notif)
    onDidReceiveNotificationResponse: (NotificationResponse response) {
      _routeFromPayload(response.payload);
    },
    onDidReceiveBackgroundNotificationResponse: _backgroundLocalNotifHandler,
  );
}

// Must be top-level for background local notification taps
@pragma('vm:entry-point')
void _backgroundLocalNotifHandler(NotificationResponse response) {
  _routeFromPayload(response.payload);
}

void _routeFromPayload(String? payload) {
  final ctx = navigatorKey.currentContext;
  if (ctx == null) return;
  if (payload == 'event') {
    Navigator.push(ctx,
        MaterialPageRoute(builder: (_) => const EventsScreen()));
  } else {
    Navigator.push(ctx,
        MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FCM setup — call after user is logged in
// (called from both the splash auto-resume path AND from a fresh
// manual login in login_screen.dart — must run on EVERY successful
// login, not just session-restore)
// ─────────────────────────────────────────────────────────────────────────────
Future<void> setupFCM(String? mobile) async {
  final messaging = FirebaseMessaging.instance;

  // ── 1. Request permission (iOS + Android 13+) ────────────────────────────
  final settings = await messaging.requestPermission(
    alert: true,
    announcement: false,
    badge: true,
    carPlay: false,
    criticalAlert: false,
    provisional: false,
    sound: true,
  );

  if (settings.authorizationStatus == AuthorizationStatus.denied) return;

  // ── 2. iOS: show notifications while app is in foreground ────────────────
  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: true,   // show banner
    badge: true,
    sound: true,
  );

  // ── 3. Save FCM token to your server ─────────────────────────────────────
  final token = await messaging.getToken();
  if (token != null && mobile != null) {
    await ApiService.saveFcmToken(mobile: mobile, token: token);
  }

  // Refresh token and re-save
  messaging.onTokenRefresh.listen((newToken) async {
    if (mobile != null) {
      await ApiService.saveFcmToken(mobile: mobile, token: newToken);
    }
  });

  // ── 4. FOREGROUND messages ────────────────────────────────────────────────
  // FCM does NOT auto-show a heads-up when app is open.
  // We show it manually via flutter_local_notifications.
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    flutterLocalNotificationsPlugin.show(
      message.hashCode,
      notification.title ?? 'Tabor',
      notification.body ?? '',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _kChannelId,          // must match channel created above
          _kChannelName,
          channelDescription: _kChannelDesc,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
          channelShowBadge: true,
          // Show ticker text in status bar
          ticker: notification.title,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      // Pass type as payload so tap routes correctly
      payload: message.data['type'] ?? 'general',
    );
  });

  // ── 5. BACKGROUND tap (app was in background, user tapped notification) ───
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    _handleNotificationTap(message.data);
  });

  // ── 6. TERMINATED tap (app was closed, user tapped notification) ──────────
  final initial = await FirebaseMessaging.instance.getInitialMessage();
  if (initial != null) {
    // Small delay to ensure navigatorKey is mounted
    await Future.delayed(const Duration(milliseconds: 500));
    _handleNotificationTap(initial.data);
  }
}

void _handleNotificationTap(Map<String, dynamic> data) {
  final type = data['type'] ?? '';
  final ctx = navigatorKey.currentContext;
  if (ctx == null) return;

  if (type == 'event') {
    Navigator.push(ctx,
        MaterialPageRoute(builder: (_) => const EventsScreen()));
  } else {
    Navigator.push(ctx,
        MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// main()
// ─────────────────────────────────────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase must init before anything else
  await Firebase.initializeApp();

  // Register background handler BEFORE runApp
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Create Android channel + init local notifications
  await _initLocalNotifications();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(const TaborApp());
}

// ─────────────────────────────────────────────────────────────────────────────
// Auth gate — forces navigation back to LoginScreen the instant
// AuthProvider.isLoggedIn becomes false, from ANYWHERE in the app
// (e.g. the 30-minute inactivity timeout firing while the user is
// sitting on the Profile screen or any other page).
// ─────────────────────────────────────────────────────────────────────────────
class _AuthGate extends StatefulWidget {
  final Widget child;
  const _AuthGate({required this.child});
  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  AuthProvider? _auth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    if (_auth != auth) {
      _auth?.removeListener(_onAuthChange);
      _auth = auth;
      _wasLoggedIn = auth.isLoggedIn;
      _auth!.addListener(_onAuthChange);
    }
  }

  bool _wasLoggedIn = false;

  // Only react to a real logout (logged in -> logged out). Previously it also fired on
  // 'login started' / 'checking session' (isLoggedIn still false) and pushed a fresh LoginScreen.
  void _onAuthChange() {
    final now = _auth!.isLoggedIn;
    final loggedOut = _wasLoggedIn && !now;
    _wasLoggedIn = now;
    if (loggedOut) {
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false, // clears the whole screen stack
      );
    }
  }

  @override
  void dispose() {
    _auth?.removeListener(_onAuthChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// ─────────────────────────────────────────────────────────────────────────────
// App root
// ─────────────────────────────────────────────────────────────────────────────
class TaborApp extends StatelessWidget {
  const TaborApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: _AuthGate(
        child: ScreenUtilInit(
          designSize: const Size(392, 850),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) => Listener(
            // Resets the 30-min inactivity timer on ANY tap, anywhere
            // in the app — without this, the timer never resets during
            // real use and fires even while the user is actively here.
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) {
              final auth = context.read<AuthProvider>();
              if (auth.isLoggedIn) auth.resetInactivityTimer();
            },
            child: MaterialApp(
              title: 'Tabor',
              debugShowCheckedModeBanner: false,
              theme: TaborTheme.theme,
              navigatorKey: navigatorKey,
              home: child,
            ),
          ),
          child: const _Splash(),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Splash screen
// ─────────────────────────────────────────────────────────────────────────────
class _Splash extends StatefulWidget {
  const _Splash();
  @override
  State<_Splash> createState() => _SplashState();
}

class _SplashState extends State<_Splash> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));
    _scaleAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fadeAnim =
        CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 2400));
    if (!mounted) return;

    final auth = context.read<AuthProvider>();
    await auth.checkAuth();
    if (!mounted) return;

    // Setup FCM now that we know the user's mobile
    // (handles the auto-resumed-session path; the fresh-manual-login
    // path is handled separately in login_screen.dart)
    if (auth.isLoggedIn) {
      await setupFCM(auth.currentMember?.mobile);
    }

    // A registration still waiting for approval? Show the waiting screen on every start.
    Widget next;
    if (auth.isLoggedIn) {
      next = const MainNav();
    } else {
      final pending = await PendingStore.mobile();
      next = pending != null
          ? PendingScreen(mobile: pending)
          : const LoginScreen();
    }
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => next),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [TaborTheme.primary, Color(0xFF0D1240)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: ScaleTransition(
              scale: _scaleAnim,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 0.35.sw,
                    height: 0.35.sw,
                    constraints: const BoxConstraints(
                        maxWidth: 180, maxHeight: 180),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(36.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.35),
                          blurRadius: 50,
                          offset: const Offset(0, 20),
                        ),
                      ],
                    ),
                    padding: EdgeInsets.all(14.r),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24.r),
                      child: Image.asset(
                          'assets/images/tabor_logo.png',
                          fit: BoxFit.contain),
                    ),
                  ),
                  SizedBox(height: 32.h),
                  Text('TABOR',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 38.sp,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 10)),
                  SizedBox(height: 6.h),
                  Text('EECMY Mekaneyesus Congregation',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13.sp,
                          letterSpacing: 1.5)),
                  SizedBox(height: 4.h),
                  Text('Hawassa, Ethiopia',
                      style: TextStyle(
                          color: Colors.white38,
                          fontSize: 12.sp,
                          letterSpacing: 1)),
                  SizedBox(height: 48.h),
                  SizedBox(
                    width: 26.w,
                    height: 26.h,
                    child: const CircularProgressIndicator(
                        color: Colors.white38, strokeWidth: 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}