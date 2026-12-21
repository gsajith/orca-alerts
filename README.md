# orca-alerts

A Mac app that shows a Bubble on screen for each Orca Agent that is Waiting for you. See `GLOSSARY.md` for the terms.

## Run from source

```sh
swift run OrcaAlerts
```

## Install

```sh
scripts/build-app.sh
open ~/Applications/OrcaAlerts.app
```

The script builds `OrcaAlerts.app` and copies it to `~/Applications`, replacing any earlier copy. The Bubbles' glass bends the screen behind them, so the app asks for Screen Recording permission the first time a Bubble shows; without it, the Bubbles use a plain blur. macOS ties that permission to the app's signature. The script signs with a code signing certificate named "OrcaAlerts Local" when your keychain has one, so the permission survives rebuilds, and signs ad hoc otherwise, which makes macOS ask again after each build. Pass another folder as the first argument to install there instead. On launch, the installed app registers itself to open at login. It appears under System Settings > General > Login Items, where you can turn it off. While it runs, a speech bubble icon sits in the menu bar. Its menu picks the screen corner and display the Overlay snaps to, and quits the app. Bubbles stack away from the chosen corner, even after you drag the Overlay elsewhere.
