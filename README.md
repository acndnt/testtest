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

## Widgets

Hold an empty spot on the Home Screen, tap **Edit**, then **Add Widget**, and search for 75Tracker. There are nine medium widgets, and each one mirrors today from the app.

- Change what a widget shows, its icons and its colors in the app: pencil mode, the cogwheel, then **Widgets**. This changes every copy of that widget.
- To change one copy only, hold it and tap **Edit Widget**. Anything left on **Set in the app** keeps following the app. A color from the wheel shows up in the **Theme** list once you save it as a theme in the app.
- If a widget from an older version has no **Edit Widget**, remove it and add it again.
- On **Tasks** and **Tasks with the week**, tap a task to tick it off or undo it. The app takes the tick in the next time it opens. iPhone doesn't allow this while it's locked.
- A new day starts by itself at midnight. Numbers and settings follow whenever you change them in the app.

The widgets don't need **App Groups** on your certificate. If it has a group, 75Tracker finds it and uses it. If it doesn't, the app and its widgets share through the iPhone's keychain instead. The app and its widgets have to be signed together with the same certificate, which is what Feather does. If your signing app offers to remove app extensions or plug-ins, leave them in, because the widgets are one. In keychain mode, iPhone may keep that shared copy of this run after you delete the app.

## Moving around

The page moves a little less than your finger, and glides on after a flick. Pull past the top or bottom and it springs back.

- **Sync:** pull down at the top until the ring is full, then let go.
- **Other days:** swipe sideways.
- **Close a sheet:** pull it down from its top.

## Buttons and picture shape

Portrait and Square pictures show the bodies close up, fading out where they are cropped, with whole arms and hands. A leg day shows the top of the abs to the bottom of the quads in front, and the glutes to the calves behind. Story shows the whole bodies.

The buttons float over the page as glass in your theme's colors. The page behind them blurs softly toward the bottom of the screen. The strip around them ignores touches, so nothing behind it moves or opens by accident, and the very bottom of the screen stays free for the swipe that leaves the app.

A picture can be **Story** (9:16), **Portrait** (4:5) or **Square** (1:1). Pick one in the share window, or next to the share button while you look at the finished picture. The app remembers the last one.

## Start over

In pencil mode scroll to the bottom and tap **Start over**, pick your new day 1 (today, tomorrow or any date), then **Start over** again. Every day until then is day 0: it never fills a square or adds to a streak, and the picture says when you restart. The same button brings the old run back or changes the restart day.

## Endless days

Open the cogwheel, then **Setup**, and turn on **Endless days**. The day count reads "Day 41 of ∞" and a new square arrives every day. The page and the picture show one month of squares at a time, and every other month is under **Archive**. To set a last day again, turn it off or tap ∞ and type a number.

## Title and text boxes

Every day starts with the title "Today’s Stats". Tap it to type another one for that day only. To start every day with something else, open the cogwheel, then **Setup**.

Tapping a box that still holds a preset, or a number the app filled in, empties it so you can type. If you type nothing, it comes back. Anything you typed yourself stays when you tap it.

## Analytics

Tap the bar chart at the top right, next to the book. It opens as its own page. The arrow at the top left, or a swipe in from the left edge, goes back. Each tab shows something different:

- **Overview** is this run: the share of days achieved, this week day by day, and your longest streaks with their dates.
- **Tasks** compares every task on one web, then lists how often each was met with its last 14 days. Tap a task to see its trend.
- **Trends** is one curve over time, for all tasks or the one you pick, with your weekdays below it. Slide along the curve to read it.
- **History** covers every run: months side by side, your squares by month and your records. Tap a square to open that day.

- Today counts once it's achieved, so an unfinished day never lowers a percentage. Frozen days are left out.
- **Trends** and **History** also cover the runs you ended with **Start over**.
- Past days are judged with the tiles and goals you have now, the same way as the squares.

## Streak freezes

Open a missed day, or today, and tap the flame. After you confirm, the streak's flame turns to ice, that day's square turns ice blue and the streak carries on past it. Each challenge gets 3 freezes.

- The next freeze is ready once 14 full days have passed since the last one was used, and frozen days stay at least 14 days apart.
- Tapping the frozen flame takes the freeze back for 24 hours after it was used. After that it's locked in.
- Finishing the frozen day within those 24 hours also gives it back.

## Missed days

A missed day that isn't frozen ends the run, and the day after it becomes day 1. The next time you open 75Tracker it asks once a day whether to use a freeze, fill in the missing numbers, start over or choose another day to restart. **Restore** brings the old run back.

## Calories by the week

A day only needs its calories and macros logged. The dashed line on the curve is the average so far, Monday to Sunday, counting only logged days in this run. The calorie goal, its limits and the macro goals never move by themselves. To change one, tap the goal next to the number, or open the cogwheel and pick the tile under **Tiles**. The limits sit 10% below and above the calorie goal.

When the week is running light or heavy, a small note under the macros says what today would need to even it out. It's only a note and changes nothing. Tap its X to hide it for the day. If ending today on what you've eaten so far would put the week past saving, a second line says so. The week's average is written out under the calories.

Typing a macro changes the day's calories with it: 4 a gram for protein and carbs, 9 for fat. Calories you type yourself, or that come from the shortcut, stay exactly as they are when you change a macro. Clear them to have them follow the macros again. When a sync brings protein, carbs and fat but no calories, and the day has none, they're added up from the three. The most a day can hold is 10,000 kcal, or twice your goal if that's more. Anything above that isn't saved, and the note says why. Once Sunday is over the week is judged: an average outside the limits on the curve fails the challenge, and the app asks before it starts over.

## Move your days to a different bundle ID

Signing 75Tracker with another bundle ID installs it as a separate, empty app. To bring your days along:

1. Install this version over the one you have, with the same bundle ID as before.
2. In pencil mode open the cogwheel, then **Setup**, choose **Save backup**, and save the file to **Files**.
3. Install the copy with the new bundle ID, open **Setup** there, choose **Restore backup**, pick the file, and tap the button again to confirm.
4. Check your days, then delete the old copy.

## Steps by the week

Steps work like calories. A day only needs its steps logged, so a low day keeps its square and your streak. By the end of Sunday the week has to reach its total: 7 days at 20,000 is 140,000 steps. Only logged days in this run count, so a run that starts on Friday needs 60,000 that week.

The goal itself never moves. The week's average is written out under the ring, and the note under the macros says how many steps each remaining day needs to reach the total. Do more one day and that number drops, do less and it rises. Reaching the exceeded number on a day still counts as exceeded.

Once Sunday is over, a week short of its total fails the challenge, and the app asks before it starts over. Weeks from before this update are still judged day by day.

## Sync steps and macros with a shortcut

Swiping down in pencil mode runs a shortcut named **75Tracker**. It reads the open day's numbers from Apple Health and opens 75Tracker again with them. Build it once in Apple's Shortcuts app:

1. Tap **+** and name the shortcut `75Tracker`, exactly like that.
2. Add **Get Dates from Input** and give it **Shortcut Input**. This is the day that's open in 75Tracker.
3. Add **Find Health Samples**. Set **Type** to **Steps** and **Start Date** to **is on**, then tap the date and pick the **Dates** variable. Add a filter: **Source**, **contains**, `Google`.
4. Add four more **Find Health Samples** the same way, with these types in this order: **Dietary Energy**, **Protein**, **Carbohydrates**, **Total Fat**. If you log food in another app, put that app's name in **Source** for these four.
5. Add a **Text** action with these twelve lines. Under `day:` insert **Shortcut Input**. On each other empty line, insert the matching **Health Samples** variable, then tap it and choose **Value**.

   ```
   day:

   steps:

   calories:

   protein:

   carbs:

   fat:

   ```

6. Add **Stop and Output** and give it the **Text**.
7. Open 75Tracker, swipe down, and allow it to read each type.

**Already have the shortcut?** Three changes let it read any day:

1. At the very top, add **Get Dates from Input** with **Shortcut Input**.
2. In all five **Find Health Samples**, change **Start Date** from **is today** to **is on**, tap the date and pick **Dates**.
3. At the top of the **Text**, add a line that says `day:` and a line under it with **Shortcut Input**.

It fills in the day that's open. A shortcut without the `day:` line still works for today, and 75Tracker never puts its numbers on another day. Calories have to be in kcal or kJ. Every number that comes back replaces the one in the app exactly. Anything that comes back empty is left as it was, and synced calories are never worked out from macros.

## What's inside

- `App/` holds the Swift code: storage, running the shortcut and the share sheet.
- `App/Web/index.html` is the interface, with its fonts built in, so it works offline.
- `project.yml` describes the Xcode project. Inside it the project is still called ChallengeSquares, and the bundle ID is unchanged, so installing over the older app keeps your saved days.

Icons are Material Symbols (Apache License 2.0). Fonts are DM Sans, Lato, Anton, Space Grotesk and Playfair Display (SIL Open Font License).
