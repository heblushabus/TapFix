# TapFix

A tiny Xposed module for Pixel Launcher on Android 17. It lets plain taps at the very bottom of the
screen through when gesture navigation is on.

## The problem

Pixel Launcher starts its "recent apps" animation as soon as a finger touches the bottom gesture
strip, even if the finger never moves. If your tap opens a new screen at that moment, Android can put
the old app back on top of it.

This mostly shows when the navigation bar is hidden completely, because apps then put their buttons
right at the bottom edge. Example: **Accept** in Quick Share. The sheet disappears, and the transfer
can no longer be accepted.

## What it does

It switches on a mode the launcher already has: wait until the finger moves, then start the gesture.
Swipes work as before.

It is one hook. It sets `isDeferredDownTarget` to `true` in the constructor of
`com.android.quickstep.inputconsumers.OtherActivityInputConsumer`. No permissions, no internet access.

## Install

1. Install `TapFix.apk` from the releases page.
2. Turn on TapFix in your Xposed manager, with **Pixel Launcher** ticked.
3. Force stop Pixel Launcher, or restart the phone.

The Xposed log then shows `TapFix: active`. In logcat, a touch in the strip shows
`ACTION_DOWN: mIsDeferredDownTarget=true`.

To remove it, turn it off or uninstall it, then restart Pixel Launcher.

## Tested with

One phone only: Galaxy M52 5G, LineageOS 24.0 (Android 17), Pixel Launcher 17, Vector (an Xposed
framework), and the Hide-Navbar module.

If a launcher update changes this code, TapFix does nothing and writes that to the Xposed log.

## Build

`./build.sh` needs a JDK (17 or newer), `zip` and the Android SDK.

## More

[bug-report.md](bug-report.md) explains the cause in Android's code.

## License

[MIT](LICENSE)
