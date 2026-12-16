# Node tooling for the agent factory, scoped to `.sandcastle/`

The software-factory workflows (`.github/workflows/agent-*.yml`, #115, #116) run Claude Code agents through [Sandcastle](https://www.npmjs.com/package/@ai-hero/sandcastle) scripts written in TypeScript under `.sandcastle/agent-workflows/`. They need a root `package.json`, `package-lock.json` and `tsconfig.json`, which makes this the repo's first Node tooling.

That tooling serves the factory and nothing else. The app, its tests and CI's `ci.yml` don't depend on it, and nobody needs to run `npm install` to work on the app. ADR-0007's reasoning still holds: the pre-commit hook stays a plain script, not a Node hook manager. The factory workflows point `core.hooksPath` at `scripts/git-hooks/` on their own runners instead of relying on an install step.

The workflows and prompts started as a copy of the AI Hero cohort project's factory (`ai-hero-dev/cohort-005-project@649da2e`) and were ported to this repo. When Sandcastle or the course's workflows change upstream, compare against that commit to see which differences are SubTimer's own.
