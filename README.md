# MIAApp
An iOS app for the Modernism in Architecture project.

## Platform support

The Discovery update requires iOS 27.0 or later on iPhone. iPhones running an
earlier version of iOS cannot install the update.

## iOS tests

Install Xcode 27.1, an iPhone simulator runtime running iOS 27.0 or later, and
`jq` to test the Discovery update. Select the full Xcode installation with
`xcode-select` or set `DEVELOPER_DIR` to its `Contents/Developer` directory.

```sh
scripts/test-ios.sh unit
scripts/test-ios.sh ui
scripts/test-ios.sh all
```

The runner selects the newest installed compatible iOS runtime, boots a
dedicated simulator, and runs each selected test once with parallel testing
disabled. To test specifically on iOS 27.0, set `MIA_SIMULATOR_RUNTIME=27.0`.
To use an existing iPhone simulator, pass its ID from
`xcrun simctl list devices available` as `MIA_SIMULATOR_ID`.

For direct Xcode invocation, specify the destination and select the unit bundle:

```sh
xcodebuild test -project MIAapp.xcodeproj -scheme MIAapp \
  -destination "platform=iOS Simulator,id=<simulator-id>" \
  -only-testing:MIAappTests -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO API_TOKEN=
```

Each runner invocation writes `xcodebuild.log` and its `.xcresult` under a
unique directory in `build/mia-tests`. Override that root with
`MIA_TEST_OUTPUT_DIR` and the shared build cache with `MIA_TEST_DERIVED_DATA`.
The runner passes through test failures and retains logs, plus any result
bundle Xcode generated. The PR and manual GitHub Actions workflow runs the
same command on the arm64 `xcode-27` image with Xcode 27.1 and iOS 27.1.
It uploads the logs and bundles even when tests fail.

The test runner uses simulator signing settings and an empty API token. An
existing local `Config.xcconfig` is still picked up for regular builds through
`Base.xcconfig`. Test and CI builds also work without that file.

### Test app startup

The hosted unit suite skips the real app UI. UI tests launch the Debug app
with `--mia-ui-testing` to use a fresh in-memory network session, local API and
image fixtures, in-memory bookmarks, and a fixed location. The launch arguments
set an English locale for stable UI assertions. Each test launches a fresh
app process, clearing these fixtures' runtime state. Adding
`--mia-fail-first-buildings` returns a server error for the first buildings
request and allows the next request to succeed. The UI suite checks that
pulling down on the building list error screen reloads the list and clears the
error. A unit test also verifies recovery through the view model's refresh
operation. The fixture startup and transport are compiled only in Debug builds.

## Fastlane 

Put Appstore Connect credetials into the  `.env.default` file.

## Deploy to TestFlight

`bundle exec fastlane beta`

### Links

[Fastlane](https://docs.fastlane.tools)
[iOS: using App Store Connect API with fastlane](https://pgu.dev/2021/06/26/app-store-connect-access-key.html)
