# Challenge Squares

## Make the IPA

1. On GitHub, create a new repository. Private is fine.
2. Unzip the download. On the repository page choose **uploading an existing file** (or **Add file > Upload files**), drag in everything from inside the unzipped folder, and choose **Commit changes**. That includes the `.github` folder.
3. Open the **Actions** tab. **Build IPA** starts by itself. When it has a green check, open it and download **ChallengeSquares-ipa** at the bottom.
4. Unzip that download. Inside is `ChallengeSquares.ipa`.

If the Actions tab shows no **Build IPA**, the `.github` folder didn't upload. Choose **Add file > Create new file**, name it `.github/workflows/build-ipa.yml`, paste in the text of that file from the unzipped folder, and commit.

## Put it on the iPhone from Windows

1. Install [Sideloadly](https://sideloadly.io) and connect the iPhone by cable.
2. Drag in `ChallengeSquares.ipa`, enter your Apple ID and choose **Start**.
3. On the iPhone, turn on **Settings > Privacy & Security > Developer Mode**, then trust your Apple ID under **Settings > General > VPN & Device Management**.

With a free Apple ID the app stops opening after 7 days. Install the same IPA again over it, and don't delete the app first, because that deletes your saved days.

Swiping down reads steps from Apple Health. If the installed copy has no Apple Health access, it counts this iPhone's own steps instead.

## What's inside

- `App/` holds the Swift code: storage, step reading and the share sheet.
- `App/Web/index.html` is the interface, with its fonts built in, so it works offline.
- `project.yml` describes the Xcode project.

Icons are Material Symbols (Apache License 2.0). Fonts are DM Sans, Lato, Anton, Space Grotesk and Playfair Display (SIL Open Font License).
