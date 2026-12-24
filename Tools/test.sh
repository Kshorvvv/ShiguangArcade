#!/bin/bash
# No website, credentials or running game needed.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Build
for f in Home/*.js Sources/*.js Tools/report.js; do node --check "$f"; done
node Tools/channel-test.mjs
swiftc -swift-version 5 Sources/GameChannel.swift Sources/Journey.swift \
    Tools/PolicyTests.swift -o Build/PolicyTests
Build/PolicyTests
