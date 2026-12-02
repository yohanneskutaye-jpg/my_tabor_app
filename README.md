# Tabor app: self-registration (Flutter side + database)

Your backend = plain PHP files in /john/tabor_api with JWT. The Laravel code I sent earlier does NOT apply; ignore it.

REPLACE (same name/place): lib/main.dart, lib/screens/login_screen.dart,
  admin_dashboard.dart, elder_dashboard.dart, pubspec.yaml (adds url_launcher -> flutter pub get)
ADD: lib/services/registration_service.dart, lib/screens/register_screen.dart,
  lib/screens/pending_screen.dart, lib/screens/approvals_tab.dart
  (dashboards import ../approvals_tab.dart -> they must be in lib/screens/<folder>/)
Android manifest, inside <manifest>:
  <queries><intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent></queries>

DATABASE: server/registration.sql (run on a copy first)

SERVER (folder server/, upload to /john/tabor_api/ on cPanel)
  1. Run server/registration.sql in phpMyAdmin (on a COPY first).
  2. NEW files: register.php, register_status.php, ministries.php, approvals.php,
     reg_helpers.php, telegram_webhook.php
  3. REPLACE: login.php (blocks pending/rejected), members.php (only status='approved'),
     assign_role.php (now allows the 'elder' role; before, the server rejected it)
  4. Assign at least one member the 'elder' role (Admin > Members). With none, approvals cannot complete.
  5. Optional Telegram: add TELEGRAM_BOT_TOKEN / TELEGRAM_BOT_USERNAME / TELEGRAM_WEBHOOK_SECRET
     to config.php, then open the setWebhook URL written at the top of telegram_webhook.php.
     Without these, the app still works: it signs members in automatically after approval.
  6. Approval rule is at the top of approvals.php (NEED_ADMIN / NEED_ELDER).

Test on a staging copy: register -> waiting screen -> approve as admin -> approve as elder -> member is let in.

SECURITY STEPS (done)
  - registration.sql: also creates login_attempts. login.php locks a phone for 10 min after 5 failed logins.
  - server/hash_passwords_once.php: run once (dry run first), then DELETE it.
  - server/roles.php: no longer returns raw database errors.
  - login_screen.dart: "Remember me" now saves only the phone number; an old saved password is wiped on next launch.
SECURITY: token check (done)
  - server/auth.php: your verifyToken() kept, plus: secret guard, 24h expiry, Authorization header fallbacks.
    YOU MUST put a NEW random secret in it (the old one was shared in a chat).
  - members.php, approvals.php, assign_role.php, roles.php now take the caller's identity from the verified token.
  - If every call returns 401 after uploading, the host may strip the Authorization header. Add to public_html/john/tabor_api/.htaccess:
        RewriteEngine On
        RewriteRule .* - [E=HTTP_AUTHORIZATION:%{HTTP:Authorization}]
  - Test order: upload auth.php + the 4 files -> log in -> open Members tab -> assign a test role -> Approvals tab.
