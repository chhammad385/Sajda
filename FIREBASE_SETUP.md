# Firebase Authentication setup

Sajda uses Firebase project `sajda-275a6` with Email/Password and Google sign-in.

1. Open Firebase Console → Project settings → General → Your apps.
2. Register an Android app using package name **com.sajda.sajda** (or select that existing app).
3. Add the SHA-1 and SHA-256 fingerprints for the signing certificate used to build the app. Run `./gradlew.bat signingReport` from `android` to find the development fingerprints. The current release build also uses the debug signing key; add your production key fingerprints when configuring production signing.
4. Download **google-services.json** after enabling Google sign-in and adding the fingerprints. Save it to **android/app/google-services.json**. The file must include a Web OAuth client (client_type 3) for Google sign-in.
5. Confirm Email/Password and Google are enabled in Authentication → Sign-in method.
6. Run `flutter pub get`, then `flutter run` on Android.

The Google Services Gradle plugin reads the JSON file; no invented API keys or placeholder Firebase options are included. Android builds require the actual file.

Test registration, email sign-in, invalid credentials, password reset, Google sign-in and cancellation, app restart (session persistence), and sign-out on a device.

Authentication does not synchronize prayer data. Existing SQLite records remain device-local and are shared across accounts using that device. This integration does not provide account-specific data isolation or cloud backup.

Official guidance: https://firebase.google.com/docs/flutter/setup and https://firebase.google.com/docs/auth/flutter/federated-auth
