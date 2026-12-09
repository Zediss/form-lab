# Form Lab

A Flutter gym classroom project. Twelve illustrated movement lessons across Shoulders, Abs, Lower body and Upper body have play, pause, two-pose comparison, written coaching cues, bookmarks and a personal learning log.

## Run the app

Extract the project and open the folder containing pubspec.yaml in VS Code or Android Studio. With Flutter and Chrome installed, run these commands in that folder.

```sh
flutter pub get
flutter run -d chrome --web-port=8080
```

Choose **New here? Create an account**. Use a classroom username and a password of at least eight characters. Return using the same browser and port to keep your local account and progress. For an Android emulator, start the emulator, run `flutter devices`, then `flutter run -d DEVICE_ID` using its displayed ID. The supplied Android Gradle configuration works with JDK 17.

## Understand the code

| Lesson from class | Example to find in the project |
|---|---|
| Dart Language | In lib/lessons.dart each Lesson object holds strings and two lists of joint positions. A single constant list supplies every library entry. |
| MaterialApp | In lib/main.dart FormLab sets the theme and selects the account or library screen. Navigator.push opens a lesson. Navigator.pop returns the learner’s decision. |
| Text and icons | An exercise card shows the lesson name and muscle group. Its trailing IconButton changes the bookmark icon when tapped. |
| Layouts 1 and 2 | Column stacks the lesson instructions. Wrap arranges the muscle group cards in one or two columns. LayoutBuilder measures the available width and ConstrainedBox limits the width on large displays. |
| Lists | LibraryPage uses ListView and a Dart for loop to display the matching exercises. Tapping a muscle group opens a filtered library. |

**Trace a search.** Type “biceps”. The TextField calls onChanged, which uses setState to store the query. Flutter runs build again. The where expression checks each lesson’s name, body group and target muscles. Standing curl stays in the list because its target includes biceps.

**Trace a bookmark.** Tap the bookmark next to Standing curl. The toggle method reads the signed-in user’s saved titles, adds or removes that title and writes the list to shared preferences. The Saved tab uses the same list to filter the library.

**Explain the animation.** In lib/demo.dart the controller produces a number from 0 to 1. PosePainter uses that number to move each joint between its starting and finishing coordinates. Lines connect the joints and circles highlight the elbow, hip and knee. Switch pose jumps to an endpoint so you can explain the movement one position at a time.

**Explain accounts.** lib/account.dart generates a random salt when creating an account and uses PBKDF2 to derive a password verifier. Login repeats that calculation. Shared preferences stores the verifier, session and per-user lists locally. These are classroom accounts on one installation. Clearing browser or app data removes them.

## A two-minute class demonstration

1. Create an account, confirm your gender, height in cm and weight in kg, then search for “biceps”. Explain why a muscle name finds Standing curl.
2. Save the lesson, open it, confirm the practice purchase and play the movement. Pause and compare the two poses.
3. Mark it as learned and point out the updated count. Open Saved to find it again.
4. Sign out, then sign back in to show the bookmark persists.

**Practice changing the app.** Open lib/lessons.dart and rewrite the form cue for one lesson in your own words. Hot reload and open that exercise. Then add a search term to the target field and test whether the new term finds the exercise.

Run `flutter analyze` and `flutter test` to check the project.

## Images
The cover is an original AI-generated gym photograph. Exercise photos come from the [free-exercise-db collection](https://github.com/yuhonas/free-exercise-db). The wall push-up illustration and all twelve demonstrations are drawn in Flutter. Photos are bundled with the app.


The Inter typeface is bundled locally. Its license is in fonts/OFL.txt.

## Profile and practice wallet

After sign-up or login, confirm your profile. Returning members start with their saved measurements. Tap the profile card in the library to edit them.

Each local account starts with 100,000 IQD in classroom credit. Abs workouts cost 8,000 IQD, lower body 10,000 IQD, shoulders 12,000 IQD and upper body 15,000 IQD. The purchase dialog shows the remaining balance before you confirm. Purchased opens your collection. Recent lists the last six distinct workouts you opened, including previews.

In lib/member.dart, each purchase writes one receipt with the amount paid. The balance is the starting credit minus those receipts. Opening a purchased workout again costs nothing. Usernames scope the profile, receipts and viewing history to the current account.
