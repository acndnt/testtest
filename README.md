# 75Tracker

## Make the IPA

1. On GitHub, create a new repository. Private is fine.
2. Unzip the download. On the repository page choose **uploading an existing file** (or **Add file > Upload files**), drag in everything from inside the unzipped folder, and choose **Commit changes**. That includes the `.github` folder.
3. Open the **Actions** tab. **Build IPA** starts by itself. When it has a green check, open it and download **75Tracker-ipa** at the bottom.
4. Unzip that download. Inside is `75Tracker.ipa`.

If the Actions tab shows no **Build IPA**, the `.github` folder didn't upload. Choose **Add file > Create new file**, name it `.github/workflows/build-ipa.yml`, paste in the text of that file from the unzipped folder, and commit.

## Put it on the iPhone from Windows

1. Install [Sideloadly](https://sideloadly.io) and connect the iPhone by cable.
2. Drag in `75Tracker.ipa`, enter your Apple ID and choose **Start**.
3. On the iPhone, turn on **Settings > Privacy & Security > Developer Mode**, then trust your Apple ID under **Settings > General > VPN & Device Management**.

With a free Apple ID the app stops opening after 7 days. Install the same IPA again over it, and don't delete the app first, because that deletes your saved days.

**Syncing needs Apple Health access in the signature.** The profile that signs the app has to include HealthKit for the app's own bundle ID, which is `com.challengesquares.daily`. In Feather, use a certificate whose profile includes HealthKit, and keep the bundle ID and the app's entitlements unchanged. Other developers report that Sideloadly drops the permission with a free Apple ID. If it's missing, 75Tracker never asks for Health access, isn't listed in the Health app, and says it has no access when you swipe down. Typing your numbers in still works.

75Tracker is only listed in the Health app after it has asked for access, so swipe down in pencil mode once after installing. It asks on that first swipe and never when it syncs by itself.

Health can list the app under another app's name. That happens when the signing profile was made for a different app's ID, and every app signed with that profile then shares one entry.

## Fill in your day from Google Health and Boostcamp

1. In the Google Health app, open **Connections > Apps and services > Apple Health**, choose **Get started**, and allow steps and nutrition. If you set this up before, check that nutrition is on too.
2. In Boostcamp's settings, connect **Apple Health** and turn on **Enable syncing** and **Sync workouts**.
3. In 75Tracker, swipe down in pencil mode and allow everything it asks to read.

If macros are missing, open Apple's Health app, tap your picture, then **Apps**, and turn on nutrition for both Google Health and 75Tracker. iPhone doesn't tell an app when reading is turned off, so it only looks like there's no food.

Steps come only from Google Health. Calories and macros come from Google Health too, unless another food app logged that day more fully. Only one app is used per day, so nothing counts twice. Boostcamp shares that a workout happened, not which muscles it trained, so you still tap Upper or Lower.

## What's inside

- `App/` holds the Swift code: storage, health reading and the share sheet.
- `App/Web/index.html` is the interface, with its fonts built in, so it works offline.
- `project.yml` describes the Xcode project. Inside it the project is still called ChallengeSquares, and the bundle ID is unchanged, so installing over the older app keeps your saved days.

Icons are Material Symbols (Apache License 2.0). Fonts are DM Sans, Lato, Anton, Space Grotesk and Playfair Display (SIL Open Font License).
