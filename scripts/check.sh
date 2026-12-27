#!/usr/bin/env bash
#
# The checks a change has to pass before it's pushed: the same SwiftLint,
# UI-shard and factory checks as CI's lint job, then a build and the unit
# tests against the CI test plan (ADR-0006). The software-factory agents run
# this before they finish (see .sandcastle/agent-workflows/); it works the
# same locally.
#
# Usage, from the repo root:
#   scripts/check.sh                       # lint + unit tests
#   scripts/check.sh -only-testing:SubTimerUITests/TimerViewUITests/testPause
#                                          # ...plus a UI test
#
# Extra arguments are passed to `xcodebuild test`. UI tests aren't run by
# default: the whole UI suite takes ~9 minutes serially (#72), so run the
# tests your change touches and leave the rest to CI's shards.
#
# A failing test is retried twice, as on CI, so a flake doesn't fail the run.
# When tests still fail, the last lines before the finish line name each one
# in the form -only-testing takes, with its failure message.
#
# SIMULATOR_DESTINATION overrides the simulator. The default matches CI's
# pinned one (ADR-0005). DERIVED_DATA_PATH puts the build where another
# xcodebuild (a screenshot build, say) can reuse it. CHECK_RESULT_BUNDLE is
# where the result bundle goes, /tmp/check.xcresult by default.

set -euo pipefail

# The last line, pass or fail, so an agent running this in the background can
# wait for it instead of sleeping a guessed number of seconds.
trap 'echo "==> check.sh finished: exit $?"' EXIT

destination="${SIMULATOR_DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=27.2}"
result_bundle="${CHECK_RESULT_BUNDLE:-/tmp/check.xcresult}"
derived_data_flags=()
if [ -n "${DERIVED_DATA_PATH:-}" ]; then
  derived_data_flags=(-derivedDataPath "$DERIVED_DATA_PATH")
fi

echo "==> SwiftLint"
swiftlint lint --strict --quiet

echo "==> Every UI test class is in a CI shard"
./scripts/check-ui-test-shards.rb

echo "==> The factory keeps its trust boundary"
./scripts/check-factory-invariants.rb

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

# xcodebuild refuses to overwrite a result bundle.
rm -rf "$result_bundle"
# The runner's /bin/bash is 3.2, where "${a[@]}" on an empty array trips
# `set -u`; ${a[@]+...} expands to nothing instead.
if ! xcodebuild test \
  -project SubTimer.xcodeproj \
  -scheme SubTimer \
  -testPlan SubTimerCI \
  -destination "$destination" \
  ${derived_data_flags[@]+"${derived_data_flags[@]}"} \
  -resultBundlePath "$result_bundle" \
  -retry-tests-on-failure \
  -test-iterations 3 \
  -only-testing:SubTimerTests \
  ${skip_testing_flags[@]+"${skip_testing_flags[@]}"} \
  "$@" \
  -quiet; then
  echo "==> Failing tests"
  xcrun xcresulttool get test-results summary --path "$result_bundle" 2>/dev/null \
    | jq -r '.testFailures[] | "\(.targetName)/\(.testIdentifierString | sub("\\(\\)$"; "")): \(.failureText)"' \
    || echo "(none recorded: the build failed, or see $result_bundle)"
  exit 1
fi
