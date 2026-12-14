# mental_zen

Mental Zen is an app designed to help a user journal their day to day mental health. The user is able to log their daily moods as well as journal. All journal entries and moods are saved in Firebase.

Team: Dominic Le and Niki Durzynski.

## Getting Started

Apk File: [Mental_Zen.apk](https://github.com/ndurzynski/mobile-project2/releases/download/v1.0.0/Mental_Zen.apk)

Presentation: [Mental.Zen.-.MAD.Project.2.pptx](https://github.com/ndurzynski/mobile-project2/releases/download/v1.0.0/Mental.Zen.-.MAD.Project.2.pptx)

Both files are on the [v1.0.0 release](https://github.com/ndurzynski/mobile-project2/releases/tag/v1.0.0).

This project uses Flutter in order to compile and run the project. After installing Flutter, navigate to the mental_zen folder.
```
cd mental_zen
flutter pub get
flutter run
```

Alternatively, you can get an apk file.
```
flutter build apk --release
```
The apk file will be found in build/app/outputs/flutter-apk

## Installing the APK

1. On an Android phone, download `Mental_Zen.apk` from the link above.
2. Open the downloaded file. If Android asks, allow your browser or file app to install unknown apps.
3. Tap Install, then open Mental Zen.

## Usage
The app has a login/register screen where a user can log in using their credentials. Once the user has logged in, there are tabs for logging today's mood, viewing journal entries, viewing trends, and settings. The user can add new journal entries as well.

## Firebase

The app uses Firebase Authentication for email/password login and Cloud Firestore for moods, journals, and bookmarks. Firestore rules restrict access to each user's own data.

## Checks

Analysis and release build passed. Development checks used an Android emulator.
