#!/usr/bin/env bash
#
# The checks a change has to pass before it's pushed: the same SwiftLint and
# UI-shard checks as CI's lint job, then a build and the unit tests against
# the CI test plan (ADR-0006). The software-factory agents run this before
# they finish (see .sandcastle/agent-workflows/); it works the same locally.
#
# Usage, from the repo root:
#   scripts/check.sh                       # lint + unit tests
#   scripts/check.sh -only-testing:SubTimerUITests/TimerViewUITests
#                                          # ...plus a UI test class
#
# Extra arguments are passed to `xcodebuild test`. UI tests aren't run by
# default: the whole UI suite takes ~9 minutes serially (#72), so run the
# classes your change touches and leave the rest to CI's shards.
#
# SIMULATOR_DESTINATION overrides the simulator. The default matches CI's
# pinned one (ADR-0005).

set -euo pipefail

destination="${SIMULATOR_DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=26.5}"

echo "==> SwiftLint"
swiftlint lint --strict --quiet

echo "==> Every UI test class is in a CI shard"
./scripts/check-ui-test-shards.rb

echo "==> Build and test (${destination})"
# `UITestTimeout` reads CI from the test runner's environment to scale its
# waits up on slower hosted runners; xcodebuild forwards TEST_RUNNER_* vars.
if [ -n "${CI:-}" ]; then
  export TEST_RUNNER_CI=1
fi

xcodebuild test \
  -project SubTimer.xcodeproj \
  -scheme SubTimer \
  -testPlan SubTimerCI \
  -destination "$destination" \
  -only-testing:SubTimerTests \
  "$@" \
  -quiet
