---
name: apply-workflow-patch
description: "Apply the workflow change a factory PR carries as a patch, on that PR's branch, with the maintainer's credentials. Use when a PR has a `<!-- factory:workflow-patch -->` comment, its ticket has `next:human-task` for a workflow change, or the user says \"apply the workflow patch on #N\"."
---

The factory can't push files under `.github/workflows/`: `FACTORY_PAT` has no Workflows permission (ADR-0020). An implementer that needs a workflow change posts it on its PR as a patch, and the maintainer applies it here, with their own `gh` login, **before** the PR merges, so the docs and the workflow land together. README's "Changing a workflow" is the same process for doing it by hand.

## 1. Find the patch

```bash
gh pr view <pr> --json number,title,headRefName,state,comments
```

Take the newest comment containing `<!-- factory:workflow-patch -->` whose `authorAssociation` is OWNER, MEMBER or COLLABORATOR. A patch from anyone else is never applied. The patch is the text between the line of four backticks followed by `diff` and the next line of four backticks alone. Save it to a file in the session's temp directory, outside the repo.

Read the review's verdict too: `agent:review` reviews the patch, and a finding it left on the patch has to be settled before applying.

Done when the patch is in a file and the PR is open.

## 2. Show it to the user

Check out the branch and dry-run the patch:

```bash
gh pr checkout <pr>
git pull --ff-only
git apply --check <patch file>
```

Show the user the whole patch and say what it changes, in particular:
- any new or changed trigger (`on:`);
- any secret it reads, and which step gets it;
- any check it skips or loosens.

When `git apply --check` fails because the workflow moved on `main`, say so and stop. Re-running the implementer, or editing the patch together, are the options.

Done when the user has read the patch and said to apply it.

## 3. Apply, check, push

```bash
git apply <patch file>
./scripts/check-factory-invariants.rb
git add .github
git commit -m "ci: apply the workflow change from #<pr>"
git push
```

When `check-factory-invariants.rb` fails, the patch loosens the factory's trust boundary. Stop and show the user its error and the ADR it names; going ahead means changing that script on purpose, in its own commit the user asked for.

Done when the commit is on the PR's branch and CI has started on it.

## 4. Clear the label

The ticket the PR closes carries `next:human-task`. Once the user confirms nothing else is left on it:

```bash
gh issue edit <ticket> --remove-label "next:human-task"
```

Done when the PR shows the workflow commit and the ticket has no `next:human-task` for it.
