---
phase: quick-261224-kqs
plan: 01
status: complete
subsystem: spec
tags: [rspec, subagents, claude-plugin]
---

# Quick 261224-kqs: fix all 27 rspec failures

Result: 913 examples, 0 failures, 1 pending (`spec/cli_bin_files_spec.rb:165`, pending before this
task). Also green with random seeds 1, 2 and 3.

## Code fixes

- Subagent `skills:` / `mcpServers:` are YAML lists again; since 100a72a they were one quoted string.
- `squash -a claude-plugin` without a recipe asks for a recipe before loading sources.
- Removed `add_agent_files_to_remove`, unused since b1f298f.
- Regenerated `site/lib/squash-data.json`, which had the quoted strings.

## Spec fixes

- Each example gets a temporary HOME and no RULY_HOME. MCP specs used to overwrite and restore the
  real `~/.config/ruly/mcp.json`.
- `cli_spec` sets RULY_HOME, since `invoke` builds a new CLI that stubs on `cli` never reach.
- Expectations updated for deliberate changes: kept `description:` (09af809), `.cursor/` left alone by
  clean (b1f298f), explicit command category (f826634), no banner (4921dcc), realpath source keys.

## Deviations

Planned and executed inline, without planner and executor agents.
