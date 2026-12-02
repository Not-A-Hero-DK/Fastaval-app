# Fastaval store releases

1. Update `pubspec.yaml` on `main` with the next version and a build number
   higher than any previous store upload. Fastaval already uses build 34
   for Google Play production.
2. Open **Actions → Create mobile release → Run workflow**, select `main`,
   and choose **Release** or **Prerelease**. The choice must match
   `pubspec.yaml`.
3. Open the GitHub Release and store workflow from the run. The workflow
   tags the exact `main` commit selected when the run started and
   dispatches [Mobile store release](../.github/workflows/mobile-release.yml)
   on the new tag.

| GitHub Release | Example version in `pubspec.yaml` | Tag | Store destination |
| --- | --- | --- | --- |
| Prerelease | `1.2.13-beta.1+35` | `v1.2.13-beta.1` | Google Play Internal Testing and, when enabled, the configured internal TestFlight groups |
| Stable release | `1.2.13+36` | `v1.2.13` | Google Play production draft and, when enabled, the editable App Store version with the uploaded build selected |

The stores receive the numeric marketing version, such as `1.2.13`, and the
build number. Publishing a matching GitHub Release by hand from a commit on
`main` also starts the store workflow.
Check the selected build and release options before submitting stable versions
in the store consoles. Choose manual release in App Store Connect if you want to
control the publication date after review.

Use **Actions → Mobile store release → Run workflow → verify** to check both
native release builds without signing or uploading. The Fastaval App Checklist
builds both platforms on pull requests to `main`. Pull requests that change the
pipeline also validate the release tooling.

Flutter Actions installs the pinned SDK for both workflows. Android uses
Flutter and Gradle to build the bundle and the Upload Google Play action to
send it to Play. Apple Actions handles signing assets, Xcode builds,
TestFlight uploads, and App Store drafts.

## GitHub setup

Configure these [repository variables](https://github.com/Not-A-Hero-DK/Fastaval-app/settings/variables/actions).

| Variable | Value |
| --- | --- |
| `PLAY_PACKAGE_NAME` | `dk.alea.fastaval.fastaval_app` |
| `IOS_BUNDLE_ID` | `dk.fastaval.fastavappen` |
| `IOS_TEAM_ID` | `5RJW3B6HSY` from the Xcode project. Verify it against the Apple account before enabling iOS. |
| `IOS_STORE_RELEASES_ENABLED` | `false` until Apple signing and App Store Connect access are ready |
| `IOS_APP_STORE_PROFILE_NAME` | Exact profile name if it differs from `AppStore dk.fastaval.fastavappen` |
| `IOS_TESTFLIGHT_GROUPS` | Exact internal TestFlight group names, comma-separated. Use internal groups with automatic distribution disabled. |
| `IOS_USES_NON_EXEMPT_ENCRYPTION` | `true` or `false` according to the app's export compliance |

Add credentials to the matching [GitHub environments](https://github.com/Not-A-Hero-DK/Fastaval-app/settings/environments).
Each environment accepts release tags matching `v*`.

| Environment | Secret | Value |
| --- | --- | --- |
| `android-signing` | `ANDROID_UPLOAD_KEYSTORE_B64` | Base64 of Fastaval's registered upload keystore |
| `android-signing` | `ANDROID_UPLOAD_STORE_PASSWORD` | Keystore password |
| `android-signing` | `ANDROID_UPLOAD_KEY_ALIAS` | Upload key alias |
| `android-signing` | `ANDROID_UPLOAD_KEY_PASSWORD` | Upload key password |
| `google-play` | `PLAY_SERVICE_ACCOUNT_JSON` | Google Play service-account key JSON |
| `ios-signing` | `IOS_DISTRIBUTION_P12_B64` | Base64 of the Apple Distribution certificate and private key export |
| `ios-signing` | `IOS_DISTRIBUTION_P12_PASSWORD` | Certificate export password |
| `ios-signing` and `app-store` | `ASC_KEY_ID` | App Store Connect team API key ID |
| `ios-signing` and `app-store` | `ASC_ISSUER_ID` | App Store Connect team API issuer ID |
| `ios-signing` and `app-store` | `ASC_KEY_P8` | Contents of the App Store Connect `.p8` private key |

In Play Console, grant the service account Fastaval-specific access to view
app information and release to testing tracks. Staging a stable release
also requires production release access. Resume Fastaval's internal testing
track and confirm the intended tester list before distributing the first beta.
[Google Play API access](https://developers.google.com/android-publisher/getting_started).

Once Apple account access is available, check the existing Fastaval listing and
bundle ID. Create or confirm an active App Store distribution profile with
production push notifications and the matching distribution certificate.
The profile download action uses the team API key to fetch it at build time.
Complete TestFlight Test Information, including the beta app description, feedback
email and primary locale. Configure the internal groups and export compliance,
then switch `IOS_STORE_RELEASES_ENABLED` to `true` for the next release.
[Apple distribution and build uploads](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds).

If a store upload fails, check whether the store already received the bundle
or IPA before rerunning the failed job. Both artifacts are retained for 14 days.
Use a new build number when changing the binary. If a GitHub Release was
published and the store workflow did not start, dispatch it on the existing tag.

```sh
gh workflow run mobile-release.yml --repo Not-A-Hero-DK/Fastaval-app --ref v1.2.13-beta.1 -f mode=publish
```
