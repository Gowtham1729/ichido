#!/bin/sh
# Use a booted simulator ID. This never records or opens the microphone.
set -eu
simulator="${1:?Usage: sh ios/Tests/run-audio-integration.sh <booted-simulator-id>}"
ios_dir="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
sdk="$(xcrun --sdk iphonesimulator --show-sdk-path)"

xcrun --sdk iphonesimulator swiftc \
  -swift-version 6 -default-isolation MainActor \
  -target "$(uname -m)-apple-ios17.0-simulator" -sdk "$sdk" \
  "$ios_dir/Ichido/PracticeAudio.swift" "$ios_dir/Ichido/PracticeStore.swift" \
  "$ios_dir/Tests/AudioIntegrationChecks.swift" -o "$scratch/IchidoAudioChecks"
xcrun simctl spawn "$simulator" "$scratch/IchidoAudioChecks"
