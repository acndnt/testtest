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

75Tracker has no Apple Health access and never asks for it. Any certificate that can install apps will do.

## Move your days to a different bundle ID

Signing 75Tracker with another bundle ID installs it as a separate, empty app. To bring your days along:

1. Install this version over the one you have, with the same bundle ID as before.
2. In pencil mode open the edit button, then **Setup**, choose **Save backup**, and save the file to **Files**.
3. Install the copy with the new bundle ID, open **Setup** there, choose **Restore backup**, pick the file, and tap the button again to confirm.
4. Check your days, then delete the old copy.

## Sync steps and macros with a shortcut

Swiping down in pencil mode runs a shortcut named **75Tracker**. It reads today's numbers from Apple Health and opens 75Tracker again with them. Build it once in Apple's Shortcuts app:

1. Tap **+** and name the shortcut `75Tracker`, exactly like that.
2. Add **Find Health Samples**. Set **Type** to **Steps** and **Start Date** to **is today**. Add a filter: **Source**, **contains**, `Google`.
3. Add four more **Find Health Samples** the same way, with these types in this order: **Dietary Energy**, **Protein**, **Carbohydrates**, **Total Fat**. If you log food in another app, put that app's name in **Source** for these four.
4. Add a **Text** action with these ten lines. On each empty line, insert the matching **Health Samples** variable, then tap it and choose **Value**.

   ```
   steps:

   calories:

   protein:

   carbs:

   fat:

   ```

5. Add **Stop and Output** and give it the **Text**.
6. Run it once in Shortcuts and allow it to read each type.

It fills in today only. Calories have to be in kcal or kJ. Numbers you typed stay, except steps.

## What's inside

- `App/` holds the Swift code: storage, running the shortcut and the share sheet.
- `App/Web/index.html` is the interface, with its fonts built in, so it works offline.
- `project.yml` describes the Xcode project. Inside it the project is still called ChallengeSquares, and the bundle ID is unchanged, so installing over the older app keeps your saved days.

Icons are Material Symbols (Apache License 2.0). Fonts are DM Sans, Lato, Anton, Space Grotesk and Playfair Display (SIL Open Font License).
