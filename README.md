# SafeShake

Shake your phone three times. Your location goes to the people you trust.

SafeShake is a personal safety app for Bangladesh, in Bangla and English. It needs no account, no server and no API key. Contacts, location and medical details stay on the phone.

## What it does

| Feature | How it works |
| --- | --- |
| Triple-shake SOS | Three separate shakes within 2 seconds. A single jolt, such as a drop, does nothing. Sensitivity has three levels. |
| Countdown | 3, 5 or 10 seconds to cancel before anything is sent. |
| Automatic SMS | On Android, texts every contact with a Google Maps link and shows who was reached. Without the permission, and on iOS, it opens the SMS app with the message filled in. |
| Always-on guard (Android) | A foreground service detects shakes with the app closed or the screen locked. If the app cannot open, the service sends the SMS itself. |
| Journey timer | "If I do not arrive in 20 minutes, send an SOS." |
| Fake call, siren, strobe | Ways out of an uncomfortable moment, or to attract attention. |
| Risk zones | Hold the map to mark a risky place. The app warns you when you enter it. |
| Help nearby | Police, hospitals and fire stations within 6 km, from OpenStreetMap. |
| Medical card | Blood group, allergies and medicines, shown to helpers while an SOS is active. |

## Run it

Needs Flutter 3.50 or newer.

```bash
flutter pub get
flutter test
flutter run
```

## Structure

```
lib/core/   state, shake detector, SOS flow, nearby places, native bridge
lib/ui/     theme and screens
android/.../GuardService.kt   background shake detection
android/.../Sms.kt            SMS with a delivery result per number
```

## Limits

- iOS does not allow background shake detection or silent SMS.
- Google Play restricts the `SEND_SMS` permission. A Play Store release needs a declared exemption, or a build without it.
- Some phones (Xiaomi, Oppo, Vivo) stop background services. Allow auto-start for SafeShake in the phone's settings.
- SafeShake does not replace 999.

Fonts: Anek Bangla (SIL Open Font License).
