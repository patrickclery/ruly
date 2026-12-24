---
phase: quick-261224-kqs
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - lib/ruly/cli.rb
  - lib/ruly/services/subagent_processor.rb
  - spec/spec_helper.rb
  - spec/ruly/cli_spec.rb
  - spec/ruly/cli_front_matter_spec.rb
  - spec/ruly/cli_requires_spec.rb
  - spec/ruly/cli_requires_dedup_spec.rb
  - spec/ruly/subagent_plugin_mode_spec.rb
  - README.md
  - CHANGELOG.md
autonomous: true
requirements: [QUICK-261224-kqs]
---

<objective>
Make the whole rspec suite pass, fixing the code where the spec is right and the spec where the
code changed on purpose.
</objective>

<tasks>

<task type="auto">
  <name>Task 1: Fix the code bugs</name>
  <action>
- Subagent `skills:` / `mcpServers:` were dumped as a quoted string (`"[a, b]"`) since 100a72a moved
  the frontmatter to YAML.dump. Pass Arrays so they are YAML lists (4 failures).
- `squash -a claude-plugin` without a recipe must ask for a recipe before loading sources (1 failure).
- Drop `add_agent_files_to_remove`, unused since b1f298f.
  </action>
  <verify>bundle exec rspec spec/ruly/cli_rule_mcp_spec.rb spec/ruly/cli_skills_frontmatter_spec.rb spec/ruly/cli_claude_plugin_spec.rb</verify>
</task>

<task type="auto">
  <name>Task 2: Isolate the specs</name>
  <action>
- spec_helper: temporary HOME and no RULY_HOME per example. Specs overwrote and restored the real
  ~/.config/ruly/mcp.json.
- cli_spec: `invoke` builds a new CLI, so stubs on `cli` never applied and the specs read ruly's own
  rules/. Point RULY_HOME at the test dir instead.
  </action>
  <verify>mtime of ~/.config/ruly/mcp.json does not change during a full run</verify>
</task>

<task type="auto">
  <name>Task 3: Update specs for deliberate behaviour changes</name>
  <action>
- name/description are kept without --front-matter (09af809).
- clean leaves `.cursor/` alone (b1f298f); ruly never writes there.
- commands need an explicit category (f826634); no "Combined Ruly Documentation" banner (4921dcc).
- get_source_key returns the realpath.
  </action>
  <verify>bundle exec rspec: 0 failures</verify>
</task>

</tasks>
