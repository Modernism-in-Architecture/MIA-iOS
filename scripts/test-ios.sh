#!/usr/bin/env bash

set -euo pipefail

usage() {
    printf 'Usage: %s {unit|ui|all}\n' "${0##*/}"
    printf 'Optional: MIA_SIMULATOR_ID, MIA_SIMULATOR_RUNTIME, MIA_TEST_OUTPUT_DIR, MIA_TEST_DERIVED_DATA, DEVELOPER_DIR\n'
}

fail() {
    printf 'MIA iOS tests: %s\n' "$*" >&2
    exit 1
}

if [[ $# -ne 1 ]]; then
    usage >&2
    exit 2
fi

mode=$1
case "$mode" in
    unit) selection=(-only-testing:MIAappTests) ;;
    ui) selection=(-only-testing:MIAappUITests) ;;
    all) selection=(-only-testing:MIAappTests -only-testing:MIAappUITests) ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

output_root="${MIA_TEST_OUTPUT_DIR:-$repo_root/build/mia-tests}"
mkdir -p "$output_root"
output_root="$(cd "$output_root" && pwd)"
run_dir="$(mktemp -d "$output_root/$mode.XXXXXXXX")"
printf 'Test artifacts: %s\n' "$run_dir"

run_tests() {
    command -v jq >/dev/null || fail "jq is required to select an iOS Simulator."
    xcodebuild -version || fail "Select a full Xcode installation with DEVELOPER_DIR or xcode-select."
    xcrun --find simctl >/dev/null || fail "The selected Xcode does not provide simctl."

    local inventory sdk_version runtimes runtime runtime_id device_type simulator
    inventory="$(xcrun simctl list --json)" || fail "CoreSimulator is unavailable."
    sdk_version="$(xcrun --sdk iphonesimulator --show-sdk-version)" ||
        fail "The selected Xcode has no iOS Simulator SDK."
    runtimes="$(jq -c --arg sdk "$sdk_version" '
        def version_parts: split(".") | map(tonumber) | (. + [0, 0, 0])[:3];
        ($sdk | version_parts) as $sdkVersion
        | [.runtimes[]
           | select(.isAvailable and (.identifier | startswith("com.apple.CoreSimulator.SimRuntime.iOS-")))
           | . + {versionParts: (.version | version_parts)}
           | select(.versionParts >= [17, 6, 0] and .versionParts <= $sdkVersion)]
        | sort_by(.versionParts)
    ' <<< "$inventory")"
    local simulator_name='MIA Automated Tests'

    if [[ -n "${MIA_SIMULATOR_ID:-}" ]]; then
        simulator="$(jq -r --arg id "$MIA_SIMULATOR_ID" --argjson runtimes "$runtimes" '
            .devices as $devices
            | $runtimes[] as $runtime
            | $devices[$runtime.identifier][]?
            | select(.isAvailable and (.udid | ascii_upcase) == ($id | ascii_upcase))
            | select(.deviceTypeIdentifier as $type
                     | any($runtime.supportedDeviceTypes[]?; .identifier == $type and .productFamily == "iPhone"))
            | .udid
        ' <<< "$inventory")"
        [[ -n "$simulator" ]] || fail "Simulator $MIA_SIMULATOR_ID is not an available iPhone compatible with the selected Xcode and app deployment target."
    else
        runtime="$(jq -c --arg version "${MIA_SIMULATOR_RUNTIME:-}" '
            map(select(($version == "" or .version == $version)
                       and any(.supportedDeviceTypes[]?; .productFamily == "iPhone")))
            | last // empty
        ' <<< "$runtimes")"
        if [[ -z "$runtime" ]]; then
            fail "Install a compatible iOS Simulator runtime (${MIA_SIMULATOR_RUNTIME:-17.6 through $sdk_version}) with an iPhone device type in Xcode Settings."
        fi

        runtime_id="$(jq -r '.identifier' <<< "$runtime")"
        simulator="$(jq -r --argjson runtime "$runtime" --arg name "$simulator_name" '
            [.devices[$runtime.identifier][]?
             | select(.isAvailable and .name == $name)
             | select(.deviceTypeIdentifier as $type
                      | any($runtime.supportedDeviceTypes[]?; .identifier == $type and .productFamily == "iPhone"))]
            | sort_by(.state != "Booted") | first | .udid // empty
        ' <<< "$inventory")"
        if [[ -z "$simulator" ]]; then
            device_type="$(jq -r '
                [.supportedDeviceTypes[]? | select(.productFamily == "iPhone")]
                | (map(select(.name == "iPhone 17 Pro")) | first) // first
                | .identifier // empty
            ' <<< "$runtime")"
            [[ -n "$device_type" ]] || fail "No compatible iPhone device type is available for $runtime_id."
            simulator="$(xcrun simctl create "$simulator_name" "$device_type" "$runtime_id")" ||
                fail "Could not create an iPhone Simulator for $runtime_id."
        fi
    fi

    printf 'Simulator: %s\n' "$simulator"
    xcrun simctl bootstatus "$simulator" -b || fail "Could not boot iOS Simulator $simulator."

    xcodebuild test \
        -project MIAapp.xcodeproj \
        -scheme MIAapp \
        -configuration Debug \
        -destination "platform=iOS Simulator,id=$simulator" \
        -derivedDataPath "${MIA_TEST_DERIVED_DATA:-$output_root/DerivedData}" \
        -resultBundlePath "$run_dir/MIAapp.xcresult" \
        -parallel-testing-enabled NO \
        "${selection[@]}" \
        CODE_SIGNING_ALLOWED=NO API_TOKEN=
}

run_tests 2>&1 | tee "$run_dir/xcodebuild.log"
