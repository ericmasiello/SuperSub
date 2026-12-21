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

# The last line, pass or fail, so an agent running this in the background can
# wait for it instead of sleeping a guessed number of seconds.
trap 'echo "==> check.sh finished: exit $?"' EXIT

destination="${SIMULATOR_DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=27.2}"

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

# The XCTest `measure{}` tests are skipped here as in ci.yml: they're slow and
# signal "did it get slower", not "did it break". perf.yml runs them.
skip_testing_flags=()
while IFS= read -r target; do
  [ -n "$target" ] && skip_testing_flags+=("-skip-testing:$target")
done < scripts/ui-performance-tests.txt

xcodebuild test \
  -project SubTimer.xcodeproj \
  -scheme SubTimer \
  -testPlan SubTimerCI \
  -destination "$destination" \
  -only-testing:SubTimerTests \
  "${skip_testing_flags[@]}" \
  "$@" \
  -quiet
