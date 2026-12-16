#!/usr/bin/env ruby
#
# Fails when an XCTestCase class under SubTimerUITests/ isn't listed in any
# `only_testing` entry of the `test` job's matrix in .github/workflows/ci.yml.
#
# Each UI shard runs only the classes it names, so a new class that nobody
# adds to a shard silently never runs on CI (see #113). Run from the repo
# root; CI runs it in the SwiftLint job, on Ubuntu. Uses only Ruby's
# standard library, which ships with macOS and GitHub's Ubuntu runners.

require "yaml"

WORKFLOW = ".github/workflows/ci.yml"
TARGET = "SubTimerUITests"

test_classes = Dir.glob("#{TARGET}/**/*.swift").sort.flat_map do |path|
  File.read(path).scan(/^\s*(?:(?:final|public|internal|open)\s+)*class\s+(\w+)\s*:[^{]*\bXCTestCase\b/)
      .map { |(name)| [name, path] }
end

if test_classes.empty?
  warn "error: found no XCTestCase classes under #{TARGET}/ - has the target moved?"
  exit 1
end

matrix = YAML.load_file(WORKFLOW).dig("jobs", "test", "strategy", "matrix", "include")
unless matrix.is_a?(Array)
  warn "error: #{WORKFLOW} has no jobs.test.strategy.matrix.include list"
  exit 1
end

# An entry is `Target`, `Target/Class` or `Target/Class/testMethod`. Only the
# first two run a whole class, so a method-level entry doesn't count.
listed = matrix.flat_map { |shard| shard["only_testing"].to_s.split }
whole_target = listed.include?(TARGET)
listed_classes = listed.map { |entry| entry.split("/") }
                       .select { |parts| parts.length == 2 && parts[0] == TARGET }
                       .map { |parts| parts[1] }

missing = whole_target ? [] : test_classes.reject { |name, _| listed_classes.include?(name) }

if missing.empty?
  puts "All #{test_classes.length} #{TARGET} classes are listed in a CI test shard."
  exit 0
end

missing.each do |name, path|
  puts "::error file=#{path}::#{name} isn't listed in any `only_testing` shard in #{WORKFLOW}, so CI never runs it."
end
exit 1
