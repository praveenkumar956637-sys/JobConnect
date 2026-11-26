# JobConnect

**Find Opportunities. Build Your Future.**

JobConnect is a job recruitment app built with Flutter and Firebase. People browse and search jobs, save them, apply, and track each application. Admins publish companies and jobs, review applicants and moderate reports. Skill matching, career roadmaps and interview practice run on the device with no paid services.

It is designed to cost nothing to develop and run on the Firebase **Spark (free) plan**.

## Features

### For users
- Sign up, sign in, password reset email, session kept between visits
- Home dashboard: application summary, latest jobs, companies, shortcuts
- Explore jobs: search, filters (location, type, experience, company), sorting, "load more"
- Job details with company information and a **Verified company** badge
- Save and unsave jobs
- Apply once per job, with an optional note; track status: Applied, Under review, Shortlisted, Interview, Offered, Rejected, with history
- Report a suspicious job
- **Skill match and skill gap**: your skills are compared with each job's required skills, with a transparent score
- **Career roadmaps**: Flutter, Web, Python and Java Developer, UI/UX Designer, Data Analyst, with progress you can tick off
- **Interview practice**: offline multiple-choice quiz with explanations, score history and a "practise wrong answers" round

### For admins
- Dashboard with live statistics
- Create, edit, publish and remove companies and jobs
- Review applications and change their status (with history)
- Verify companies
- Moderate job reports (resolve, reject, reopen, close the job)
- Add or remove demo data (70 sample companies and 70 sample jobs, clearly marked)

### Two roles only
`Admin` and `User`. The admin role is a Firebase Auth **custom claim** (`admin: true`) set by a trusted script. The app never grants it, so it cannot be gained by editing app data.

## Tech stack
- Flutter (Material 3) and Dart
- `flutter_riverpod` for state, `go_router` for the start-up route
- Firebase Authentication and Cloud Firestore
- `shared_preferences` for data kept only on the device (skills, roadmap progress, interview scores)
- Local JSON files for roadmaps and interview questions (`assets/data/`)

## Project structure

~~~
lib/
  app/            theme, router, app widget
  core/           constants, validators, shared widgets
  models/         Company, Job, JobApplication, JobReport, Roadmap, ...
  repositories/   Firestore and local-storage access
  services/       Riverpod providers, auth and role services, demo data
  features/
    auth/         splash, login, auth gate
    user/         home, explore, job details, applications, career, saved
    admin/        dashboard, applications, companies, jobs, moderation, demo data
    career/       skill-match logic
assets/data/      demo companies and jobs, roadmaps, interview questions
firestore.rules   security rules (tested)
firestore.indexes.json
firebase_tests/   security-rule tests for the Firebase emulator
tools/            admin-claim script
test/             Flutter unit tests
~~~

## Data model (Firestore)

| Collection | Purpose |
| --- | --- |
| `companies/{id}` | Company details, `published`, `verificationStatus` |
| `jobs/{id}` | Job details, `status` (draft, published, closed) |
| `applications/{uid}_{jobId}` | One application per user per job, with status history |
| `saved_jobs/{uid}/items/{jobId}` | A user's saved jobs |
| `job_reports/{uid}_{jobId}` | One report per user per job, readable by admins only |

There is no `users` collection. Skills, roadmap progress and interview scores stay on the device.

## Setup

### 1. Requirements
Flutter (stable), Node.js, the Firebase CLI (`npm install -g firebase-tools`) and the FlutterFire CLI (`dart pub global activate flutterfire_cli`).

### 2. Firebase project (Spark plan)
1. Create a Firebase project in the console.
2. Authentication: enable **Email/Password**.
3. Firestore Database: create a database (production mode).
4. Do **not** enable Storage. Company logos use an image link instead of an upload.

### 3. Connect the app

~~~
flutter pub get
flutterfire configure --project=<your-firebase-project-id>
~~~

This writes `lib/firebase_options.dart` for your project.

### 4. Deploy rules and indexes

~~~
firebase deploy --only firestore:rules,firestore:indexes --project <your-firebase-project-id>
~~~

The jobs list needs a composite index; Firestore builds it in a few minutes.

### 5. Create the first admin
1. Register the account in the app (or add it in Firebase Console > Authentication).
2. In Firebase Console > Project settings > Service accounts, generate a private key. **Keep this file outside the project folder and never commit it.**
3. Run:

~~~
cd tools
npm install
node set_admin.mjs <path-to-key.json> <admin-email> grant
~~~

4. Sign out and sign in again. Use `revoke` instead of `grant` to remove admin rights.

### 6. Demo data (optional)
Sign in as admin, open **Demo data**, and add the sample companies and jobs. They are flagged `isDemo` and can be removed from the same screen.

## Run

~~~
flutter run -d chrome
flutter run            # a connected Android phone
~~~

## Tests

~~~
flutter analyze
flutter test
~~~

Security rules (needs Java 21 or newer for the emulator):

~~~
cd firebase_tests
npm install --save-dev @firebase/rules-unit-testing firebase
cd ..
firebase emulators:exec --only firestore,storage --project demo-jobconnect "node --test firebase_tests/*.test.mjs"
~~~

## Build an Android APK

~~~
flutter build apk --release
~~~

The file is `build/app/outputs/flutter-apk/app-release.apk`. It is signed with the debug key, which is fine for installing on your own devices. Publishing to the Play Store needs your own release keystore.

## Security notes
- No credentials, API keys or service-account files belong in the app or the repository.
- All access control lives in `firestore.rules`: users read only published companies and jobs, apply once per job, cannot choose their status and cannot read reports; only admins manage data. Everything else is denied.
- Application and report IDs are `{uid}_{jobId}`, which prevents duplicates at the database level.

## Known limitations
- Skills, roadmap progress and interview scores are stored per device, not in the cloud.
- Admins see applicants and reporters as short IDs, because no user profile data is stored.
- Job filters apply to the jobs already loaded (30 at a time).
- Admin lists show the newest 200 applications and reports.
- The skill match compares exact skills (plus a short alias list). It does not understand similar wording.
- The interview bank has 6 questions per topic; add more in `assets/data/interview_questions.json`.
- Demo data is sample content, not real vacancies.

## Profile, feedback and notifications

- **Profiles** live in the `users/{uid}` collection. Each person can read and change only their own record, and the rules never let them change `role`, `active`, `email` or `createdAt`. The `role` field is informational: admin rights come only from the `admin` custom claim.
- **Registration** asks for a full name and a confirmed password and creates the profile. Accounts that existed before profiles get a minimal profile the first time they open the app, and Home offers "Complete your profile".
- **Photo and resume** are links the person pastes, not uploads, because Firebase Storage needs the paid Blaze plan. Nothing pretends a file was uploaded.
- **Feedback** is written to the `feedback` collection. Users can create entries; only admins can read them or mark them reviewed.
- **Notifications** are built in the app from each application's status history. There are no push notifications.
- **Skills** are stored on the profile and copied to the device, so Career features still work offline.
- **Tests:** 139 Flutter tests and 51 Firestore/Storage rules tests (run the rules tests with the emulator command above).