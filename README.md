# orca-alerts

A Mac app that shows a Bubble on screen for each Orca Agent that is Waiting for you. See `GLOSSARY.md` for the terms.

You need Orca in `/Applications` and Xcode 26 or later. On macOS 26 and later the Bubbles use Apple's Liquid Glass; earlier versions show a plain blur.

## Run from source

```sh
swift run OrcaAlerts
```

## Install

```sh
scripts/build-app.sh
open ~/Applications/OrcaAlerts.app
```

The script builds `OrcaAlerts.app` and copies it to `~/Applications`, replacing any earlier copy. Pass another folder as the first argument to install there instead.

On launch, the installed app registers itself to open at login. It appears under System Settings > General > Login Items, where you can turn it off. While it runs, a speech bubble icon sits in the menu bar. Its menu picks the screen corner and display the Overlay snaps to, and quits the app. Bubbles stack away from the chosen corner, even after you drag the Overlay elsewhere.
