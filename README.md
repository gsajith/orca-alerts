# orca-alerts

A Mac app that shows a Bubble on screen for each Orca Agent that is Waiting for you. See `GLOSSARY.md` for the terms.

## Setup

You need Orca in `/Applications` and the full Xcode app. Xcode doesn't include the Metal Toolchain that compiles the glass shader, so download it once (about 840 MB):

```sh
xcodebuild -downloadComponent MetalToolchain
```

Without it, the build fails at `CompileMetalFile`.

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

### Screen Recording permission

The Bubbles' glass bends the screen behind them, which needs Screen Recording permission. Without it, the Bubbles use a plain blur. The app asks the first time a Bubble shows, not at launch. If you miss the prompt, turn OrcaAlerts on under System Settings > Privacy & Security > Screen Recording, then quit and reopen the app.

### Keep the permission across rebuilds

macOS ties the permission to the app's signature. By default the script signs ad hoc, which changes the signature on every build, so you have to grant the permission again.

To grant it only once, create a certificate before you build:

1. In Keychain Access, choose Keychain Access > Certificate Assistant > Create a Certificate.
2. Name it `OrcaAlerts Local`, with identity type Self-Signed Root and certificate type Code Signing.
3. Run `scripts/build-app.sh` again. It uses the certificate when your keychain has one with that name.

If the app asks for permission on every launch even though it is on in the list, macOS is still holding the signature of an earlier build. Turning the switch off and on doesn't replace it. Clear the entry, reopen the app and grant the permission again:

```sh
tccutil reset ScreenCapture com.gsajith.OrcaAlerts
```
