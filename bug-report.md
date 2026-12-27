# A tap in the bottom gesture strip can push a newly opened screen into the background

**Component:** Launcher3 Quickstep (`OtherActivityInputConsumer`) and WM Shell (`RecentsTransitionHandler`)

**Seen on:** Samsung Galaxy M52 5G (SM-M526BR), LineageOS 24.0-20261207-NIGHTLY-m52xq,
Android 17 (CP2A.260605.016), security patch 2026-11-01, gesture navigation.

**Not a stock setup:** Pixel Launcher is the home app, the phone is rooted with Magisk, and a module
hides the navigation bar (navigationBars inset = 0, mandatorySystemGestures = 84 px).
Not yet reproduced on a stock phone.

## Steps
1. Use gesture navigation with a navigation bar height of 0, so apps draw to the bottom edge.
2. In an app, tap (do not swipe) a button inside the bottom gesture strip that opens another task.
   Example: "Accept" in the Quick Share receive sheet, from a sender who is not a contact.

## Expected
The tap goes to the app and the new screen stays in front.

## Actual
The new screen opens and is covered at once by the previous app. With Quick Share, the transfer can
then no longer be accepted. It failed in 2 of 2 attempts at y = 2354 and y = 2363 (screen height 2400).
It depends on timing: one tap at y = 2320 also started the recents transition, but the new screen
stayed in front.

## Cause
1. On ACTION_DOWN, `OtherActivityInputConsumer` starts the recents transition before any movement.
2. The tap also reaches the app, which starts a new task.
3. On ACTION_UP without movement, the launcher finishes recents with toHome=false.
   `RecentsController.finishInner()` queues TRANSIT_END_RECENTS_TRANSITION, which reorders the
   previously paused tasks to the top.
4. The transition for the new task is already on its way. `merge()` logs "Awaiting
   TRANSIT_END_RECENTS_TRANSITION" and completes the finish, but the queued END transition still runs
   afterwards and puts the old tasks above the new one.

    05.363  OtherActivityInputConsumer: ACTION_DOWN: mIsDeferredDownTarget=false
    05.375  ShellRecents: startRecentsTransition
    05.447  finishTouchTracking: mPassedWindowMoveSlop=false
    05.459  START MainActivity (task 3451)
    05.487  finishInner: returning to app; reorder task#3433, task#3452 to top; Queuing TRANSIT_END_RECENTS_TRANSITION
    05.540  merge: Awaiting TRANSIT_END_RECENTS_TRANSITION
    05.627  END transition ready: focus moves from task 3451 to the old task 3433

## Fix that worked here
Forcing `isDeferredDownTarget = true` in the `OtherActivityInputConsumer` constructor, so the recents
transition starts only after the touch slop. A tap at y = 2359 then started no recents transition,
the new screen stayed in front, and swipes up still worked.

The same idea is already used for desktop mode ("Defer down event in desktop mode to prevent start
recents animation", b/432133436) and when the home app is not the recents provider.
Independently, `RecentsController` should not reorder old tasks above a task that was opened while
the finish was pending.
