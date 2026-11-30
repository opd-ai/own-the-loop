# Own the Loop

Own the Loop is a calm, local-first iOS app for managing household routines from the first thing you notice through the final reset and restock. It keeps routines and household records on the device; it has no account or backend.

## Features

- Run built-in or personal routines through the Notice, Plan, Do, Reset, and Restock phases.
- Create, edit, duplicate, archive, search, pin, share, and paste routines.
- Set private local reminders and resume an unfinished loop where it was left.
- Review routine history, weekly recaps, and individual routine records.
- Keep a restock list and supplies shelf, with local shopping reminders and plain-text sharing.
- Store routine, completion, reminder, and household data locally on the device.

## Requirements

- Xcode 26.4 or later, for the project's iOS 26.0 deployment target.
- iOS 26.0 or later to run the app.
- Swift 5 language mode.
- No Swift Package Manager or CocoaPods dependencies are currently configured.

## Setup

1. Clone this repository and open `Untitled17.xcodeproj` in Xcode.
2. Resolve dependencies (there are currently none) with the command below.
3. Select the `Untitled17` scheme and an installed iOS Simulator in Xcode. To see simulator names available on your Mac, run `xcrun simctl list devices available`.

```sh
git clone https://github.com/opd-ai/own-the-loop.git
cd own-the-loop
open Untitled17.xcodeproj
xcodebuild -resolvePackageDependencies -project Untitled17.xcodeproj -scheme Untitled17
```

## Build, run, and test

Replace `YOUR_SIMULATOR_NAME` with a simulator installed with your Xcode version. Simulator builds do not need distribution signing.

```sh
SIMULATOR_NAME="YOUR_SIMULATOR_NAME"
xcodebuild build \
  -project Untitled17.xcodeproj \
  -scheme Untitled17 \
  -destination "platform=iOS Simulator,name=$SIMULATOR_NAME" \
  CODE_SIGNING_ALLOWED=NO \
  IPHONEOS_DEPLOYMENT_TARGET=26.0

xcodebuild test \
  -project Untitled17.xcodeproj \
  -scheme Untitled17 \
  -destination "platform=iOS Simulator,name=$SIMULATOR_NAME" \
  CODE_SIGNING_ALLOWED=NO \
  IPHONEOS_DEPLOYMENT_TARGET=26.0
```

To run it from Xcode, choose the `Untitled17` scheme and a simulator, then use Product > Run. The CI workflow also boots a simulator, installs and launches the app, and saves launch evidence.

## CI and CD

GitHub Actions runs simulator builds, unit/UI tests, and a foreground launch check on pushes and pull requests to `main`. A separate release workflow archives and signs version-tagged or manually triggered builds and uploads the IPA to TestFlight. Signing credentials are required only for the release workflow. See [docs/CI-CD.md](docs/CI-CD.md) for workflow details and setup instructions.

## Project structure

- `Untitled17.xcodeproj/` — Xcode project and the `Untitled17` scheme.
- `Untitled17/` — SwiftUI app, routine models and persistence, app views, assets, and `Info.plist`.
- `Untitled17Tests/` — unit-test target.
- `Untitled17UITests/` — UI tests and launch screenshot test.
- `.github/workflows/` — CI and TestFlight delivery workflows.
- `docs/CI-CD.md` — workflow behavior and required GitHub Actions secrets.

## License and contributions

No license has been selected yet; licensing terms remain to be decided. Contributions should be proposed through pull requests.
