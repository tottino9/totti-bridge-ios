#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# Substitute only AVFoundation. Compile the production lifecycle, observer, queue and drain.
sed '/^import AVFoundation$/d' "${AUDIO_SOURCE:-RokidLyricsIOS/TottiDuplexAudio.swift}" > "$work/TottiDuplexAudio.swift"
swiftc -swift-version 5 -D TOTTI_EXPERIMENTAL_DUPLEX -parse-as-library \
    "$work/TottiDuplexAudio.swift" RokidLyricsIOS/TottiAudioCallbackQueue.swift \
    RokidLyricsIOS/TottiPlaybackDrain.swift preflight/configuration-test/*.swift -o "$work/checks"
"$work/checks" "$@"
