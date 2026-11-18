# Sakhi — build to-do list (for the agent on Abhiram's local machine)

Abhiram develops the app on his local machine using the agent there. This
file is the instruction list for that agent. It tells you WHAT to build, not
HOW to build it.

## Rules for the agent reading this

- This list says WHAT to build. It never says HOW, and it never says what the
  architecture is. For each item, FIRST prepare a plan and an architecture and
  show it to Abhiram. Build only after he approves the plan.
- Work through the list in order. Finish one item before starting the next.
- If an item is blocked waiting on something from Abhiram, skip ahead to the next unblocked item and come back to the blocked one when the dependency arrives. Do not sit idle waiting.
- Do not add anything beyond this list. Do not invent features, screens,
  copy, or numbers. Use only what is stated here and in the referenced files.
- More features will be added later, one at a time, when Abhiram says so.

## 1. Apply the new screen redesigns

Abhiram will attach the screen redesigns. They are not in the repo yet.
When they arrive, apply them to the app: replace the current screens with
the new designs.

Done looks like: every screen in the app matches the attached redesigns, and
the app still builds and runs. The attached redesigns are the authority. The
old designs are superseded and must not be kept.

Dependency: the redesign files come from Abhiram. Do not start this item
until they are attached.

## 2. Add the motion video

Add the onboarding hero video: `assets/motion/best-pack/hero-rose-bloom.mp4`
(a real pink rose blooming timelapse). It plays once on onboarding, muted,
skippable, trimmed to about 6 to 8 seconds.

Done looks like: the video plays on the onboarding flow and never blocks the
user from continuing.

If the file is missing on this machine, ask Abhiram for it; he has the file.
The full asset map is in `assets/motion/best-pack/README.md`.

## 3. Add the sounds, exactly 3, no more

Only these three sounds go in the app. Adding more sounds will irritate the
user, so do not add any others.

- Save chime: `assets/motion/best-pack/sfx-save-chime.mp3`. Plays when a log
  is saved.
- Tap pop: `assets/motion/best-pack/sfx-tap-pop.mp3`. Plays on chip taps and
  small confirmations.
- Reminder ring: `assets/motion/best-pack/sfx-reminder-ring.mp3`. Plays for
  the daily log reminder.

Sounds are off by default, the user enables them, and they always respect the
phone's silent mode. The other sounds in `best-pack/` are alternates. Do not
use them.

Done looks like: exactly these three sounds play at the moments above, and no
other sound exists in the app.

## 4. Build the notification engine (Zomato-style)

Build a notification engine whose copy feels like a caring friend talking to
the user, playful and relatable like Zomato's notifications (for example,
Zomato's "are you feeling hungry baby"), not a cold system alert. The
notifications must make the user smile and want to open the app.

It must cover: daily log reminders, period coming soon, fertile window, PMS
support, and new insights. The user can control which notifications they get.

Done looks like: the engine sends the right notification at the right time
with copy in that voice, and the user can turn each kind on or off.

Prepare the plan and the architecture for this engine, and the approach for
the copy, and show them to Abhiram before building. Propose the exact trigger
and timing for each kind in the plan (for example, how many days before a
period counts as "coming soon"), and show that to Abhiram too.

## 5. Test the application in all aspects

Run a full test pass over the whole app: every screen, every flow
(onboarding, logging, calendar, insights, health, settings, app lock),
offline behaviour, and performance on a low-end phone.

Done looks like: a written report of what was tested, what passed, and what
failed, with the failures fixed.

Prepare the test plan first and show it to Abhiram before testing. The test
plan names the exact low-end test device.

## 6. Check the partner mode end to end

Check the full partner flow on two real phones: code generation, code entry,
pairing, the shared view, and revoking access. The shared view must show
only the 5 things the user chose to share (period dates, fertile window,
ovulation day, PMS window, next-period estimate) and nothing else.

Done looks like: pairing works on two real phones, and the shared view shows
exactly those 5 things.

## 7. Check the prediction model

Verify the predictions actually work and are accurate: next period, fertile
window, ovulation day, PMS window.

Done looks like: a check that compares the predictions against the user's
logged data and reports how accurate they are.

Define how accuracy is measured in the plan, and show it to Abhiram, before
checking. Propose what counts as accurate enough in the plan too.

## 8. Check logging and everything works

Verify every log type (period, mood, energy, sleep, symptoms, notes) saves
correctly, shows correctly on Today, Calendar and Insights, and is still
there after the app is closed and reopened.

Done looks like: every log type verified working end to end, with nothing
lost.

## 9. More features later

Do not add any new features beyond this list. New features will be added
later, one at a time, when Abhiram says so.
