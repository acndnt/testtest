# LOCK.IN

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

Syncing with Apple Health needs a certificate whose profile includes **HealthKit**. Without it the app still installs and works, but a swipe ends with **Error**, and you type your numbers in.

## Home

The app opens on the home page, and goes back to it when you've been away for two minutes or more. A short paragraph says what today holds and what your steps and kcal have to reach now that the week has been counted in. Tap any bright word to open what it's about. The countdown rests on the sheet under it: pull the sheet up for the navigation and the time goes up with it, to its place under the date. The left button at the bottom chooses what the paragraph mentions and which numbers stand under it. The right one chooses the navigation and their order. The ones marked **Soon** hold a place for later. Everything from before is under **Challenge tracker**, together with Settings, Notifications and the calendar. The house in the top bar brings you home.

## Hive

**Hive** holds your dreams in a honeycomb. A hexagon fills from below as its goals get closer, and a ring marks the ones in focus. Tap one and it grows into its page: the vision, the system check, the tangible goals, the strategies and the daily actions, all on one line. A goal has a dial, milestones and check-ins. The plus adds an action, a stat task, a dream or a goal. Each thing it needs is one line, and a tap on a line opens its choices. A tap on the hexagon changes its icon and color. The buttons at the bottom turn into Hive, Actions, the plus, Statistics and Profile while it is open, and tapping Hive again brings the grid back to the middle. **Actions** shows one day with its actions and stat tasks together, and offers the free time between them. The timer beside an open one starts with the length you gave it, or 25 minutes. Tap the time to type your own, start and pause it with the middle button, add five more, cancel it, or mark the action done. It goes on when you leave the app and tells you when the time is up. The house takes you home. Its reminders are under Notifications, and **Reset** in its settings only clears the hive.

## Your name and picture

Tap the person at the top right of the home page. The name and the picture you set there are used by the whole app, the Hive included, and come along with a backup. The cogwheel at the very end of the home page opens **App settings**, for everything the whole app shares: your name and picture, whether the summary greets you with them, the theme, the widgets, the countdown, notifications, Apple Health, the app icon and backups.

## Weight and photos

Open **Weight & photos** from the home page for a dated grid of everything you added. The plus always starts a new entry for the day in the top bar, even when that day has one: your weight, your waist and a progress photo. The trend uses the average of a day's entries. The plus also shows your expenditure and the charts. Tap an entry in the grid to read it, and the pencil to change its numbers or its photo, delete it, or replace or remove the photo. Photos stay on the phone, apart from everything else, and are part of a backup. After four weigh-ins over ten days, with your kcal logged on most of them, it shows what you burn a day: what you ate, less what your weight change was worth at 7,700 kcal a kilogram. Weight, waist and burned energy also come in from Apple Health.

## Where steps come from

Steps come from Google Health's tracker, not from the iPhone. In the Google Health app, turn on sharing with Apple Health, and under **Health > Sharing > Apps > Google Health** allow **Steps**. **Settings > Setup > Steps come from** lists every app and device that counted steps today, so you can pick another one.

## Picture options

**Settings > Layout > On the PNG** leaves tiles and the wake up time out of the picture. A tile's own settings can also give it another name there.

## Notifications

Open **App settings**, with the cogwheel at the end of the home page, and choose **Change** next to **Notifications**. An alert comes an hour before midnight when something is still open. You can change its time, choose the day and time for weighing in and for a progress photo, turn on an alert for the last day of the week, and set each task's own.

The logo on a notification shows how far the day has come. iOS only allows that with a certificate whose profile includes **Communication Notifications**, and then draws it round, with the app's icon small in its corner. Without it the logo is the app's own icon. iOS keeps an old app icon on notifications until the iPhone is restarted.

## App icon

**Settings > Profile > App icon** has fifteen to choose from.

## Timeline

The buttons at the bottom change with the page you are on, and never repeat the page itself.

The last button at the bottom of the dashboard opens the day as a timeline: the tiles with a time in order, then **Any time today**, then midnight and today's square. Every page rises over the one before it. Pull its tab down, tap the tab, or press Backspace on a keyboard to go back, or tap the house for the dashboard. The tracker and the Hive's grid have no tab: the house takes you back from there.

The countdown to midnight stands under the date on every page. Tap it for the time now, or tap it twice quickly to hide it. **Daily countdown** in **App settings** brings it back.

- Tap a circle to log it, and tap it again to take it back. Type numbers in place. Tap a tile's name to change its time, goal or look in Settings.
- **When** in a tile's settings is either a time or any time that day.
- Hold a tile and drag it to another time, or below the divider for any time. That changes the one day, and **Every day** keeps it.
- The iPhone alerts you when a tile with a time is due, unless it's done. **Done** on the alert ticks it, and **In 30 minutes** asks again. Turn alerts off in **App settings > Notifications**, or for one tile in its settings.

### Rolling split

Set the pattern, such as upper, lower, upper, rest, and say which one today is. It repeats whatever the weekday. Today's session is selected for you, on the timeline and in pencil mode. Tap it again to skip it, and it moves to the next day. A day you never opened counts as missed and waits too, except a rest day, which moves on by itself. Logging a different session than the plan stops the split and clears it, until you set it again. Change it from the workout on the timeline, or in the workout tile's settings.

## Widgets

Hold an empty spot on the Home Screen, tap **Edit**, then **Add Widget**, and search for LOCK.IN. There are ten medium widgets, and each one mirrors today from the app. **Summary** says what the home page says, with the same numbers under it.

- Change what a widget shows, its icons and its colors in the app: pencil mode, the cogwheel, then **Widgets**. This changes every copy of that widget.
- The widgets from 5.49 and earlier don't carry over. Remove them from the Home Screen and add them again. There's no **Edit Widget** any more, because editable widgets stayed empty in a copy signed with Feather.
- The widgets refresh at midnight, after every tap and about once an hour.
- On **Tasks** and **Tasks with the week**, tap a task to tick it off or undo it. The widget does that itself, without opening LOCK.IN, and the app takes the tick in the next time you open it. If ticks don't stay, open the cogwheel, then **Widgets**, and turn off **Tick without opening the app**. A tap then opens LOCK.IN, which does the ticking.
- A new day starts by itself at midnight. Numbers and settings follow whenever you change them in the app.

The widgets don't need **App Groups** on your certificate. If it has a group, LOCK.IN finds it and uses it. If it doesn't, the app and its widgets share through the iPhone's keychain instead. The app and its widgets have to be signed together with the same certificate, which is what Feather does. If your signing app offers to remove app extensions or plug-ins, leave them in, because the widgets are one. In keychain mode, iPhone may keep that shared copy of this run after you delete the app.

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

A missed day that isn't frozen ends the run, and the day after it becomes day 1. The next time you open LOCK.IN it asks once a day whether to use a freeze, fill in the missing numbers, start over or choose another day to restart. **Restore** brings the old run back.

## Calories by the week

A day only needs its calories and macros logged. The dashed line on the curve is the average so far, Monday to Sunday, counting every logged day, also days before a restart. The week itself is still judged only on the days in the current run. The calorie goal, its limits and the macro goals never move by themselves. To change one, tap the goal next to the number, or open the cogwheel and pick the tile under **Tiles**. The limits sit 10% below and above the calorie goal.

When the week is running light or heavy, a small note under the macros says what today would need to even it out. It's only a note and changes nothing. Tap its X to hide it for the day. If ending today on what you've eaten so far would put the week past saving, a second line says so. The week's average is written out under the calories.

Typing a macro changes the day's calories with it: 4 a gram for protein and carbs, 9 for fat. Calories you type yourself, or that come from Apple Health, stay exactly as they are when you change a macro. Clear them to have them follow the macros again. When a sync brings protein, carbs and fat but no calories, and the day has none, they're added up from the three. The most a day can hold is 10,000 kcal, or twice your goal if that's more. Anything above that isn't saved, and the note says why. Once Sunday is over the week is judged: an average outside the limits on the curve fails the challenge, and the app asks before it starts over.

## Move your days to a different bundle ID

Signing LOCK.IN with another bundle ID installs it as a separate, empty app. To bring your days along:

1. Install this version over the one you have, with the same bundle ID as before.
2. Open **App settings**, choose **Save backup**, and save the file to **Files**.
3. Install the copy with the new bundle ID, open **App settings** there, choose **Restore backup**, pick the file, and tap the button again to confirm.
4. Check your days, then delete the old copy.

## Steps by the week

Steps work like calories. A day only needs its steps logged, so a low day keeps its square and your streak. By the end of Sunday the week has to reach its total: 7 days at 20,000 is 140,000 steps. Only logged days in this run count, so a run that starts on Friday needs 60,000 that week.

The goal itself never moves. The week's average is written out under the ring and also counts days before a restart, and the note under the macros says how many steps each remaining day needs to reach the total. Do more one day and that number drops, do less and it rises. Reaching the exceeded number on a day still counts as exceeded.

Once Sunday is over, a week short of its total fails the challenge, and the app asks before it starts over. Weeks from before this update are still judged day by day.

## Sync steps and macros with Apple Health

Swiping down in pencil mode reads the open day's steps, calories, protein, carbs, fat and sleep from Apple Health. LOCK.IN only reads. It never writes to Health.

1. In Google Health, open **Connections > Apps and services > Apple Health** and turn on sharing for steps, nutrition and sleep.
2. In LOCK.IN, swipe down, choose **Turn On All**, then **Allow**.

- Steps come only from Google Health. Calories and macros come from Fitia, and anything Fitia doesn't have that day comes from Google Health. Another app counts only when neither has any food. Each number comes from one app, so nothing counts twice, and the line under **Apple Health** in **App settings** names the app after a swipe.
- **Wake up** is the end of your longest sleep that ended that day. **Wind down** is when you fell asleep that night, so it comes in the next morning. Google Health comes first, and another app or watch counts when it has no sleep. Naps under three hours don't count. A time you set or clear yourself stays until you swipe.
- To see what Fitia shares, open the Health app and look at **Browse > Nutrition > Dietary Energy > Show All Data**. If Fitia isn't listed there, turn on its Apple Health sync in Fitia's profile and allow every nutrition switch.
- A swipe replaces the numbers in the app with the ones from Health. Anything Health doesn't have is left as it was.
- After a swipe has worked, LOCK.IN also reads today by itself each time it opens, and any night of the last week that's still missing. That never replaces a number you typed.
- The Health question comes up on the first swipe and not again. To bring it back, open **App settings** and choose **Ask again**.
- A swipe ends with **Synchronised** or **Error**. The reason for an error is under **Apple Health** in **App settings**.
- If nothing comes in, open the Health app, tap your picture, then **Apps**, and turn everything on. LOCK.IN can be listed under another name if its certificate also signed another app.

### Workouts from Boostcamp

An upper or lower day keeps its pale colors until its strength session is in Apple Health. Then the full color comes in and it counts. Rest days need nothing.

1. In Boostcamp, open **Settings > Apple Health** and turn on **Enable syncing** and **Sync workouts**. Boostcamp saves a session when you finish the workout.
2. Open LOCK.IN and allow **Workouts** when Health asks. It asks once after this update.

- LOCK.IN looks for the session each time it opens and on every swipe. Until it's there, the widgets stay pale too.
- If nothing came in, tap **Mark as done** under the workout on the timeline.
- A strength session from another app counts as well. Boostcamp's comes first.
- To count a workout with just a tap, open the cogwheel, then **Setup**, and set **Confirm workouts with Boostcamp** to **Off**.

## What's inside

- `App/` holds the Swift code: storage, Apple Health and the share sheet.
- `App/Web/index.html` is the interface, with its fonts built in, so it works offline.
- `project.yml` describes the Xcode project. Inside it the project is still called ChallengeSquares, and the bundle ID is unchanged, so installing over the older app keeps your saved days.

Icons are Material Symbols (Apache License 2.0). Fonts are DM Sans, Lato, Anton, Space Grotesk and Playfair Display (SIL Open Font License).

## Timestamp

A saved picture shows the time it was exported, such as 19:30:07, under the squares, lined up with their right edge. Turn **Timestamp** off above **Save or share** to leave it out. The app remembers the choice.
