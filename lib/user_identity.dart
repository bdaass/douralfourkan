/// Stable per-user key shared by messaging and notifications.
String appUserKey({
  required String role,
  required String name,
  required String branch,
}) =>
    '$role::$branch::$name';
