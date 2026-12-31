#!/usr/bin/env ruby
#
# Fails when a change loosens the software factory's trust boundary
# (ADR-0020, ADR-0021, ADR-0023). The factory is safe only while two things
# hold: only a collaborator's words reach an agent, and an agent can't reach
# the factory's tokens. Each rule below guards one piece of that, and its error
# names the ADR to read before changing it. Changing the trust model is
# allowed; it means changing this script on purpose.
#
# Run from the repo root; CI runs it in the SwiftLint job, on Ubuntu, and
# scripts/check.sh runs it locally. Uses only Ruby's standard library.

require "yaml"

WORKFLOWS = Dir.glob(".github/workflows/agent-*.yml").sort
SCRIPTS = Dir.glob(".sandcastle/agent-workflows/**/*.ts").sort

# The agents that build the app with Xcode and the simulator, which no
# sandbox Sandcastle offers can run yet (ADR-0021). Every other agent runs
# sandboxed.
UNSANDBOXED = %w[
  .sandcastle/agent-workflows/implement/implement.ts
  .sandcastle/agent-workflows/review/review.ts
  .sandcastle/agent-workflows/implement-spec/build.ts
].freeze

# Triggers that let someone without write access start an agent: a fork's
# PR with secrets, or anyone's comment.
FORBIDDEN_TRIGGERS = %w[
  pull_request_target issue_comment pull_request_review
  pull_request_review_comment discussion discussion_comment
].freeze

# The one secret an agent's step may hold: its own auth.
AGENT_SECRET = "secrets.CLAUDE_CODE_OAUTH_TOKEN"

# `gh` returns a comment's association as authorAssociation; the REST API
# returns an issue's as author_association.
COMMENT_FILTER = /authorAssociation \| IN\("OWNER", "MEMBER", "COLLABORATOR"\)/
ISSUE_FILTER = /author_association \| IN\("OWNER", "MEMBER", "COLLABORATOR"\)/

errors = []

if WORKFLOWS.empty? || SCRIPTS.empty?
  warn "error: found no factory workflows or Sandcastle scripts - has the factory moved?"
  exit 1
end

SCRIPTS.each do |path|
  next unless File.read(path).include?("noSandbox(")
  next if UNSANDBOXED.include?(path)

  errors << "#{path}: runs its agent with noSandbox(). Only an agent that needs " \
            "Xcode may (ADR-0021); use bwrap() and mount what it reads."
end

WORKFLOWS.each do |path|
  workflow = YAML.load_file(path)
  # YAML 1.1 reads a bare `on:` key as `true`.
  triggers = workflow["on"] || workflow[true]
  trigger_names = triggers.is_a?(Hash) ? triggers.keys.map(&:to_s) : Array(triggers).map(&:to_s)

  (trigger_names & FORBIDDEN_TRIGGERS).each do |trigger|
    errors << "#{path}: triggers on `#{trigger}`, which lets someone without write " \
              "access start an agent (ADR-0020)."
  end

  if trigger_names.include?("pull_request")
    types = Array(triggers.dig("pull_request", "types"))
    if types != ["labeled"]
      errors << "#{path}: an agent workflow on `pull_request` runs only on `labeled`, " \
                "the approval only a collaborator can give (ADR-0020)."
    end
  end

  (workflow["jobs"] || {}).each do |job_name, job|
    steps = job["steps"] || []
    agent_job = steps.any? { |step| step["run"].to_s.include?(".sandcastle/agent-workflows/") }

    if agent_job && job["env"].to_s.include?("secrets.")
      errors << "#{path}: job `#{job_name}` runs an agent and puts a secret in its " \
                "job-level env, which every step sees. Set it on the steps that need it (ADR-0020)."
    end

    steps.each do |step|
      name = step["name"] || step["uses"] || "(unnamed step)"
      run = step["run"].to_s

      if run.include?(".sandcastle/agent-workflows/")
        (step["env"] || {}).each do |key, value|
          next unless value.to_s.include?("secrets.") && value.to_s.strip != "${{ #{AGENT_SECRET} }}"

          errors << "#{path}: step \"#{name}\" runs an agent and gets #{key} from a secret. " \
                    "An agent step holds only #{AGENT_SECRET} (ADR-0020)."
        end
      end

      # Comments reach an agent only through a job that runs one; the other
      # jobs read them to count their own markers. One filter per read. A
      # GraphQL `reviewThreads(...)` query reads a PR's threads, so it counts too.
      comment_reads = run.scan(/--json[^\n]*\bcomments\b/).size + run.scan(/reviewThreads\s*\(/).size
      if agent_job && comment_reads > run.scan(COMMENT_FILTER).size
        errors << "#{path}: step \"#{name}\" reads comments without keeping only a " \
                  "collaborator's (authorAssociation OWNER, MEMBER or COLLABORATOR) (ADR-0020)."
      end

      # A literal `agent:implement` label starts a build with no human in
      # between. Only a collaborator's issue may get one (ADR-0023). The
      # no-runner retries re-add the label a person already gave, through
      # $TRIGGER, so they don't match.
      if run.match?(/--add-label\s+"?agent:implement\b/) && !run.match?(ISSUE_FILTER)
        errors << "#{path}: step \"#{name}\" hands an issue to the implementer without " \
                  "checking a collaborator wrote it (author_association OWNER, MEMBER or " \
                  "COLLABORATOR) (ADR-0023)."
      end

      if run.include?("labels=needs-triage") && !run.match?(ISSUE_FILTER)
        errors << "#{path}: step \"#{name}\" sweeps needs-triage issues without keeping " \
                  "only those a collaborator wrote (ADR-0018, ADR-0020)."
      end
    end
  end
end

if errors.any?
  warn errors.map { |error| "error: #{error}" }
  exit 1
end

puts "The factory's workflows and agent scripts keep its trust boundary " \
     "(#{WORKFLOWS.size} workflows, #{SCRIPTS.size} scripts)."
