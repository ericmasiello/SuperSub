#!/usr/bin/env bash
#
# Re-runs the failed jobs of a finished CI run when the only thing wrong with
# it is that GitHub never assigned a hosted runner to one or more jobs (#119).
# Such a job is cancelled after ~15 minutes with no runner, no steps, and the
# annotation "The job was not acquired by Runner of type hosted even after
# multiple attempts". The `CI` gate then fails, and the PR stays blocked until
# someone re-runs it by hand.
#
# .github/workflows/rerun-unacquired-jobs.yml calls this when CI finishes.
# Run it locally to see what it decides for any run attempt:
#
#   scripts/rerun-unacquired-jobs.sh --dry-run RUN_ID ATTEMPT
#   scripts/rerun-unacquired-jobs.sh --replay  RUN_ID ATTEMPT
#
# --dry-run checks everything but doesn't re-run. --replay also skips the
# checks against the run's and PR's current state (newer attempt, newer
# push), so an old attempt is judged as it was when it finished.
#
# Writes its reasoning as Markdown to $GITHUB_STEP_SUMMARY, or to stdout.
# Needs `gh` (authenticated) and `jq`; GH_REPO picks the repository.

set -euo pipefail

usage() {
  echo "usage: $0 [--dry-run | --replay] RUN_ID ATTEMPT" >&2
  exit 2
}

dry_run=false
replay=false
case "${1:-}" in
  --dry-run) dry_run=true; shift ;;
  --replay) dry_run=true; replay=true; shift ;;
esac
[ $# -eq 2 ] || usage
run_id=$1
attempt=$2

repo=${GH_REPO:-$(gh repo view --json nameWithOwner --jq .nameWithOwner)}
summary=${GITHUB_STEP_SUMMARY:-/dev/stdout}

# Each automatic re-run is one more attempt started by GITHUB_TOKEN. The cap
# keeps a long GitHub capacity outage from re-running the same run forever.
max_auto_reruns=2
rerun_actor="github-actions[bot]"
# ci.yml's gate job fails whenever a job it needs didn't pass, so its failure
# says nothing on its own. It is re-run along with the jobs it needs.
gate_job="CI"
unacquired_annotation="The job was not acquired by Runner of type hosted"

run=$(gh api "repos/$repo/actions/runs/$run_id/attempts/$attempt")
jobs=$(gh api "repos/$repo/actions/runs/$run_id/attempts/$attempt/jobs?per_page=100" --jq '.jobs')

conclusion=$(jq -r '.conclusion' <<<"$run")
head_sha=$(jq -r '.head_sha' <<<"$run")
head_branch=$(jq -r '.head_branch' <<<"$run")
head_owner=$(jq -r '.head_repository.owner.login' <<<"$run")
run_url=$(jq -r '.html_url' <<<"$run")

# Sorts every job of this attempt into one of:
#   ok         - passed or was skipped
#   gate       - the gate, failing because something it needs didn't pass
#   unacquired - cancelled before any runner picked it up (annotation checked
#                below)
#   blocking   - anything else that didn't pass: a real failure, a timeout,
#                or a job cancelled after it started (e.g. by a newer push)
job_rows=$(jq -r --arg gate "$gate_job" '.[] |
  (if .conclusion == "success" or .conclusion == "skipped" or .conclusion == "neutral" then "ok"
   elif .name == $gate and .conclusion == "failure" then "gate"
   elif .conclusion == "cancelled" and ((.runner_id // 0) == 0) and ((.steps // []) | length) == 0 then "unacquired"
   else "blocking" end) as $class |
  [.id, $class, .conclusion, .name] | @tsv' <<<"$jobs")

unacquired=()
blocking=()
table=""
while IFS=$'\t' read -r job_id class job_conclusion name; do
  [ -n "$job_id" ] || continue
  verdict=""
  if [ "$class" = "unacquired" ]; then
    # Cancelled with no runner can also mean the run was cancelled while the
    # job was still queued. Only the annotation says GitHub gave up on it.
    if gh api "repos/$repo/check-runs/$job_id/annotations" --jq '.[].message' |
      grep -qF "$unacquired_annotation"; then
      unacquired+=("$name")
      verdict="no runner assigned"
    else
      class=blocking
      verdict="cancelled before it started, without the \"not acquired\" annotation"
    fi
  fi
  case "$class" in
    gate) verdict="gate; re-runs with the jobs it needs" ;;
    blocking)
      blocking+=("$name")
      verdict=${verdict:-not a runner shortage}
      ;;
  esac
  table+="| $name | $job_conclusion | $verdict |"$'\n'
done <<<"$job_rows"

# Counts the attempts up to this one that an earlier automatic re-run
# started. Attempts a person started don't count against the cap.
auto_reruns=0
for ((n = 2; n <= attempt; n++)); do
  actor=$(gh api "repos/$repo/actions/runs/$run_id/attempts/$n" --jq '.triggering_actor.login')
  [ "$actor" = "$rerun_actor" ] && auto_reruns=$((auto_reruns + 1))
done

join() { # join ITEMS... with ", "
  local out="" item
  for item in "$@"; do out+="${out:+, }$item"; done
  echo "$out"
}
unacquired_list=$(join ${unacquired[@]+"${unacquired[@]}"})
blocking_list=$(join ${blocking[@]+"${blocking[@]}"})

checks=""
rerun=true
check() { # check PASSED DESCRIPTION
  if [ "$1" = true ]; then
    checks+="- ✅ $2"$'\n'
  else
    checks+="- ❌ $2"$'\n'
    rerun=false
  fi
}

check "$([ "$conclusion" = failure ] && echo true || echo false)" \
  "Run concluded \`failure\` (it's \`$conclusion\`; a run a newer push cancelled concludes \`cancelled\`)"
check "$([ ${#unacquired[@]} -gt 0 ] && echo true || echo false)" \
  "At least one job got no runner (${unacquired_list:-none})"
check "$([ ${#blocking[@]} -eq 0 ] && echo true || echo false)" \
  "No other job failed or was cancelled (${blocking_list:-none})"
check "$([ "$auto_reruns" -lt "$max_auto_reruns" ] && echo true || echo false)" \
  "Fewer than $max_auto_reruns automatic re-runs so far ($auto_reruns)"

if [ "$replay" = true ]; then
  checks+="- ⏭️ Skipped checks against the run's and PR's current state (replay)"$'\n'
else
  latest_attempt=$(gh api "repos/$repo/actions/runs/$run_id" --jq '.run_attempt')
  check "$([ "$latest_attempt" = "$attempt" ] && echo true || echo false)" \
    "Attempt $attempt is still the run's latest (latest is $latest_attempt)"

  # Re-running a superseded commit's run would also put it back in ci.yml's
  # concurrency group, where it would cancel the newer commit's run.
  pr_head=$(gh api "repos/$repo/pulls?state=open&head=$head_owner:$head_branch" \
    --jq '.[0] | if . then "#\(.number) \(.head.sha)" else "" end')
  check "$([ "${pr_head#* }" = "$head_sha" ] && echo true || echo false)" \
    "Commit ${head_sha:0:7} is still the head of an open PR (${pr_head:-no open PR for $head_branch})"
fi

if [ "$rerun" = true ] && [ "$dry_run" = true ]; then
  decision="Would re-run the failed jobs (dry run, nothing re-run)."
elif [ "$rerun" = true ]; then
  gh api --method POST "repos/$repo/actions/runs/$run_id/rerun-failed-jobs" >/dev/null
  decision="Re-ran the failed jobs: $unacquired_list got no runner. This is automatic re-run $((auto_reruns + 1)) of $max_auto_reruns."
  echo "::notice::Re-ran $run_url: $unacquired_list got no hosted runner"
else
  decision="Not re-running."
fi

{
  echo "### Runner-shortage re-run: [CI run $run_id, attempt $attempt]($run_url)"
  echo
  echo "**$decision**"
  echo
  printf '%s' "$checks"
  echo
  echo "| Job | Result | Why it didn't pass |"
  echo "| --- | --- | --- |"
  printf '%s' "$table"
} >>"$summary"
