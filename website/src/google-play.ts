// Google Play listing of the Android app (ADR-0067, #1141).
//
// The installation page shows the Google Play section only while the app is
// live in production on Google Play; otherwise it shows Obtainium alone. The
// app is in production since 2026-12-22 (0.31.0, #1951).
export const googlePlayListed = true;

// The application ID of the release build (app/android/app/build.gradle.kts).
export const googlePlayAppId = 'app.setding';

export const googlePlayUrl = `https://play.google.com/store/apps/details?id=${googlePlayAppId}`;
