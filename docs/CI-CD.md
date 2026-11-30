# CI and Continuous Delivery

## Continuous integration

`.github/workflows/ci.yml` runs on pushes and pull requests targeting `main`. It uses a GitHub-hosted `macos-15` runner with Xcode 26.3 selected explicitly. It caches Swift Package Manager checkouts, resolves the project's package dependencies, builds the `Untitled17` scheme for an iOS 26 simulator, and runs its unit and UI test targets. It then boots an available iOS 26 iPhone simulator, installs and launches the app, and saves the launch log and screenshot as the `ios-launch-evidence` workflow artifact. The UI launch test also fails unless the app reaches the foreground.

The app currently has no Swift package or CocoaPods dependencies. The app target deploys to iOS 26.0 while the test targets declare iOS 18.5, so the CI and README `xcodebuild` commands explicitly set `IPHONEOS_DEPLOYMENT_TARGET=26.0` to align the test modules with the app. CI does not read or require signing secrets, so pull requests can run without access to secrets.

## Continuous delivery

`.github/workflows/testflight.yml` runs for tags matching `v*` and can also be started manually. A tag such as `v1.2.3` supplies the marketing version; manual runs require a marketing version such as `1.2.3`. The workflow uses the GitHub Actions run number as the build number, resolves packages, archives the `Untitled17` scheme for generic iOS, exports a signed IPA, and uploads it to App Store Connect for TestFlight processing.

Signing and upload use Apple's Xcode command-line tools: `xcodebuild` creates and exports the archive, and Xcode's `altool` uploads the IPA using App Store Connect API-key authentication. This avoids adding Fastlane or another signing/upload dependency. A final `always()` cleanup step deletes the temporary keychain, imported profile, certificate and API private-key files, including when an earlier step fails.

The workflow uses the bundle identifier configured by the app target (`com.organizationName.Untitled17` today). The App Store Connect app record and App Store distribution provisioning profile must match that identifier. If the bundle identifier is changed in the project, use a matching profile and verify the archive export still uses the app's configured identifier.

## Required repository secrets

Add these under the repository's **Settings → Secrets and variables → Actions → New repository secret**. Do not put credential values in the repository, workflow files, or issue/PR text.

| Secret | Expected value | How to create it |
| --- | --- | --- |
| `IOS_DISTRIBUTION_CERTIFICATE_P12_BASE64` | Base64-encoded Apple Distribution `.p12` file, on one line | Export the Apple Distribution identity and private key as a `.p12` from Keychain Access, then encode it with `base64 -i AppleDistribution.p12 \| tr -d '\n'`. |
| `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD` | Password used to export that `.p12` | Set when exporting the certificate from Keychain Access. |
| `IOS_PROVISIONING_PROFILE_BASE64` | Base64-encoded App Store distribution `.mobileprovision` file, on one line | Create/download an App Store distribution provisioning profile in the Apple Developer portal for the app identifier and distribution certificate; encode with `base64 -i Profile.mobileprovision \| tr -d '\n'`. |
| `IOS_APPLE_TEAM_ID` | The 10-character Apple Developer Team ID | Find it in Apple Developer account membership details. |
| `IOS_PROVISIONING_PROFILE_NAME` | Exact profile name embedded in the downloaded provisioning profile | Use the profile's displayed name from the Apple Developer portal. |
| `APP_STORE_CONNECT_API_KEY_ID` | App Store Connect API key ID | Create an API key in App Store Connect under **Users and Access → Integrations → App Store Connect API**. |
| `APP_STORE_CONNECT_API_ISSUER_ID` | App Store Connect issuer UUID | Copy the issuer ID shown on that API page. |
| `APP_STORE_CONNECT_API_PRIVATE_KEY_BASE64` | Base64-encoded downloaded `.p8` private key, on one line | Download the API key's `.p8` file once and encode it with `base64 -i AuthKey_XXXXXXXXXX.p8 \| tr -d '\n'`. The key must have a role that can upload builds, such as App Manager. |

The `.p12`, profile, and API private key are decoded only on the ephemeral GitHub runner. The API key is installed at Apple's standard private-key search path for `altool`; all temporary signing files and the keychain are removed at job end.

## Setup required before a TestFlight release

1. Ensure GitHub Actions is enabled and that the repository can use GitHub-hosted macOS runners. The workflows pin Xcode 26.3 and require an iOS 26 simulator runtime for CI.
2. In the Apple Developer account, create an Apple Distribution certificate and an App Store distribution profile for `com.organizationName.Untitled17` (or the bundle identifier configured in the project). Export the signing identity with its private key as a password-protected `.p12`.
3. Create the matching app record in App Store Connect.
4. Create an App Store Connect API key with upload permissions, then add the eight secrets listed above.
5. Push a semantic version tag such as `v1.2.3`, or manually run **TestFlight delivery** and enter the marketing version. The workflow assigns a unique build number from the Actions run number.

Uploading is not the same as Apple finishing processing or enabling external beta testing; those actions and any required TestFlight compliance information remain in App Store Connect.
