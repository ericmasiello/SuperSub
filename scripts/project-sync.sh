#!/usr/bin/env bash
#
# Sets each open issue's Status on the project board from its labels and
# linked pull requests. The board's built-in workflows only react to pull
# requests and closing; the factory signals everything else with labels
# (docs/agents/triage-labels.md), so without this an issue sits in Backlog
# until a PR shows up. .github/workflows/project-sync.yml runs it on every
# issue and PR change; it works the same locally.
#
# Usage, from the repo root:
#   scripts/project-sync.sh          # every open issue (backfill)
#   scripts/project-sync.sh 99 100   # just these issues
#
# The Status an open issue gets, first match wins:
#   In review    an open, non-draft PR closes it
#   In progress  an open draft PR closes it, it has `agent:implement`, or it
#                has `agent:in-progress` and `ready-for-agent` (explore also
#                uses `agent:in-progress`, but on tickets not yet ready)
#   Ready        `ready-for-agent` or `ready-for-human`
#   Backlog      anything else
# Closed issues are left alone: the board's "Item closed" workflow moves them
# to Done. An issue not on the board yet is added.
#
# Needs a token that can read the repo's issues and write the user-owned
# project: GH_TOKEN in CI (PROJECT_SYNC_PAT), or `gh auth refresh -s project`
# locally. PROJECT_OWNER, PROJECT_NUMBER and GH_REPO override the defaults.

# The GraphQL queries are single-quoted on purpose: `$name` is a GraphQL
# variable, passed with -f/-F, not a shell one. -f keeps IDs strings.
# shellcheck disable=SC2016

set -euo pipefail

owner="${PROJECT_OWNER:-ericmasiello}"
project_number="${PROJECT_NUMBER:-1}"
repo="${GH_REPO:-ericmasiello/SuperSub}"

project="$(gh api graphql -f owner="$owner" -F number="$project_number" -f query='
  query($owner: String!, $number: Int!) {
    user(login: $owner) {
      projectV2(number: $number) {
        id
        field(name: "Status") {
          ... on ProjectV2SingleSelectField { id options { id name } }
        }
      }
    }
  }' --jq '.data.user.projectV2')"
project_id="$(jq -r '.id' <<<"$project")"
field_id="$(jq -r '.field.id' <<<"$project")"

option_id() {
  jq -r --arg name "$1" '.field.options[] | select(.name == $name) | .id' <<<"$project"
}

sync_issue() {
  local number="$1" issue target current item_id option
  issue="$(gh api graphql -f owner="${repo%/*}" -f name="${repo#*/}" -F number="$number" -f query='
    query($owner: String!, $name: String!, $number: Int!) {
      repository(owner: $owner, name: $name) {
        issue(number: $number) {
          id
          state
          labels(first: 50) { nodes { name } }
          closedByPullRequestsReferences(first: 10, includeClosedPrs: false) {
            nodes { state isDraft }
          }
          projectItems(first: 20) {
            nodes {
              id
              project { id }
              fieldValueByName(name: "Status") {
                ... on ProjectV2ItemFieldSingleSelectValue { name }
              }
            }
          }
        }
      }
    }' --jq '.data.repository.issue')"

  if [ "$(jq -r '.state' <<<"$issue")" != "OPEN" ]; then
    echo "#${number}: closed, left to the board"
    return
  fi

  target="$(jq -r '
    [.labels.nodes[].name] as $labels
    | [.closedByPullRequestsReferences.nodes[] | select(.state == "OPEN")] as $prs
    | if any($prs[]; .isDraft | not) then "In review"
      elif ($prs | length) > 0
        or ($labels | index("agent:implement"))
        or (($labels | index("agent:in-progress")) and ($labels | index("ready-for-agent")))
        then "In progress"
      elif ($labels | index("ready-for-agent")) or ($labels | index("ready-for-human")) then "Ready"
      else "Backlog"
      end' <<<"$issue")"

  item_id="$(jq -r --arg p "$project_id" '.projectItems.nodes[] | select(.project.id == $p) | .id' <<<"$issue")"
  current="$(jq -r --arg p "$project_id" '.projectItems.nodes[] | select(.project.id == $p) | .fieldValueByName.name // ""' <<<"$issue")"

  if [ -z "$item_id" ]; then
    item_id="$(gh api graphql -f project="$project_id" -f content="$(jq -r '.id' <<<"$issue")" -f query='
      mutation($project: ID!, $content: ID!) {
        addProjectV2ItemById(input: { projectId: $project, contentId: $content }) { item { id } }
      }' --jq '.data.addProjectV2ItemById.item.id')"
  fi

  if [ "$current" = "$target" ]; then
    echo "#${number}: ${target}"
    return
  fi

  option="$(option_id "$target")"
  if [ -z "$option" ]; then
    echo "::error::The board has no \"${target}\" Status option" >&2
    exit 1
  fi
  gh api graphql -f project="$project_id" -f item="$item_id" -f field="$field_id" -f option="$option" -f query='
    mutation($project: ID!, $item: ID!, $field: ID!, $option: String!) {
      updateProjectV2ItemFieldValue(input: {
        projectId: $project, itemId: $item, fieldId: $field,
        value: { singleSelectOptionId: $option }
      }) { projectV2Item { id } }
    }' >/dev/null
  echo "#${number}: ${current:-not on the board} -> ${target}"
}

if [ "$#" -eq 0 ]; then
  open_issues=()
  while IFS= read -r n; do open_issues+=("$n"); done \
    < <(gh issue list --repo "$repo" --state open --limit 500 --json number --jq '.[].number')
  set -- "${open_issues[@]}"
fi
for number in "$@"; do
  sync_issue "$number"
done
