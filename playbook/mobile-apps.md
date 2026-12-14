<!-- Topic file of the Engineering Playbook. DO NOT EDIT THIS COPY INSIDE A PROJECT: the master is _playbook/playbook/mobile-apps.md. -->

# Playbook topic: Phone and tablet apps

Read this file before starting, building, testing or releasing an app for iPhone, iPad or Android, before adding notifications, sign-in, payments or permissions to one, and before an app store submission. It is one part of the Engineering Playbook: the core, `ENGINEERING_PLAYBOOK.md`, is loaded in every session and its index lists every topic file. Section numbers are the same in every file, so a rule that cites “4.18” is found through that index.

This file is **reference**: rules taken from Apple’s and Google’s own documents, named under “Sources”. Store rules change every year: before a submission, the agent reads the current Apple App Review Guidelines and Google Play policy pages instead of trusting a number from memory or from here.

Last checked: 2026-12-02.

---

### 4.50 Phone and tablet apps

**First question: does it need to be an app?** A website that works well on a phone (and can be added to the home screen as an installable web app) reaches everyone, needs no store review and updates at once. An app is worth it for: the device’s own features (camera in depth, background location, Bluetooth, health data, widgets), notifications that matter, working offline for long, or a store listing customers expect. The answer and its reason go in `docs/DECISIONS.md`.

**Choosing how to build it**
1. **Default: React Native with Expo**, in TypeScript. It shares the language and many habits with the websites, builds for iPhone and Android from one codebase, and Expo’s build service (EAS) can build an iPhone app without the owner owning a Mac for every step. Expo’s own documents are read for the version in use, as with Next.js (section 0).
2. **Native (Swift and SwiftUI for Apple, Kotlin and Jetpack Compose for Android)** when the app lives on one platform’s features, or needs the best possible feel and speed on one platform.
3. **Flutter** is sound too, but means a second language (Dart) for the owner; only with a reason.
4. Building an iPhone app at all needs a Mac with Xcode for some steps, or a cloud build service.

**Accounts (directive 19)**
- Publishing needs an Apple Developer Program membership (paid yearly) and a Google Play developer account (paid once). These are new accounts: the agent says so, with the cost, and waits for the owner’s yes. A business account under the company’s name, not a person’s, if customers should see the business as the publisher (Apple then needs a D-U-N-S number; Google verifies the organisation).
- Google Play asks new personal accounts to run a closed test with real testers for a set period before the first public release; check the current numbers in the Play Console.

**Built for real phones**
1. Test on a cheap Android phone and an older iPhone, not only on the newest simulator, and on slow mobile data (4.16 holds for apps too: start fast, stay smooth).
2. **Works offline or says so.** Every screen has a loading, empty, error and offline state (4.47); a change made offline is saved and sent later, or the app says clearly that it was not saved.
3. Respect the system: dark mode, large text (Dynamic Type, Android font scale), screen readers (VoiceOver, TalkBack) with a label on every control, touch targets at least 44 by 44 points on iPhone and 48 by 48 dp on Android, safe areas around notches, the Android back gesture.
4. The app survives being closed by the system at any moment: what the person typed is kept.

**Permissions and privacy**
1. Ask for a permission (camera, location, contacts, notifications) only at the moment it is needed, after a line in the app that says why; never all at the start. The app still works, with less, when the answer is no.
2. Collect only the data the app needs (4.29). Both stores ask what the app collects and why (Apple’s privacy “nutrition label” and privacy manifest, Google Play’s Data safety form); the answers must match what the code and every library in it really do.
3. An app where people create an account must let them delete the account from inside the app (both stores require it).
4. If the app offers sign-in with Google or another outside account, Apple’s rules may require offering Sign in with Apple too; check the current guideline.

**Keys and the server**
1. Everything inside the app can be read by anyone who downloads it (4.48): no secret keys, no admin keys. The app talks to our own server, which holds the secrets and checks every request (4.49).
2. Store a person’s tokens in the Keychain (iPhone) or Keystore-backed storage (Android), for example through `expo-secure-store`, never in plain storage.
3. **The signing keys are irreplaceable.** The Android upload key and Apple certificates are kept in the owner’s keys store (4.44), never in Git; use Play App Signing, so a lost upload key can be reset.

**Money inside an app**
- Digital goods and subscriptions used inside the app (extra features, content, coins) must, in general, be sold through Apple’s and Google’s own in-app purchase, and the stores take a share. Physical goods and services used outside the app (a product shipped, a booking) may use our own payments (4.6). The rules differ by country and change often: read the current guideline before building any payment into an app.

**Updates**
1. Apps stay installed for years at old versions. The server keeps serving old versions (4.49), and the app can be told, by the server, that an update is needed, showing a clear screen with a link to the store.
2. Over-the-air updates (Expo Updates) may change JavaScript and pictures, not native code, and must not change what the app is for, under both stores’ rules.
3. Release in stages: TestFlight and a Play internal or closed test first, then a staged rollout to a share of users, watching crash reports before going to everyone.
4. Each store requires apps to be built with a recent SDK or target a recent Android API level, and the required level rises every year; a project checks this before every release.

**Notifications**
- Only for things the person wants to know now, each kind can be turned off in the app, and never for advertising unless they opted in. The server holds the push credentials (Firebase Cloud Messaging for Android, APNs for Apple, or Expo’s push service).

**Before every store submission**
1. The app works with a test account the reviewer can use, given in the review notes.
2. Store listing: real screenshots of the current app, an honest description, a privacy policy link that works, a support contact.
3. The privacy answers, permission reasons and age rating are true for this version.
4. Crash-free on the test devices, with the checks in 4.45 that apply.

**Sources:** Apple App Review Guidelines and Human Interface Guidelines (developer.apple.com); Apple App Store privacy details and privacy manifest documents; Google Play Developer Policy Center and Data safety help (play.google.com/console, support.google.com/googleplay/android-developer); Android target API level requirements (developer.android.com/google/play/requirements/target-sdk); Expo documents (docs.expo.dev), including EAS Build and EAS Update; WCAG 2.2 and its mobile guidance (w3.org/WAI).
