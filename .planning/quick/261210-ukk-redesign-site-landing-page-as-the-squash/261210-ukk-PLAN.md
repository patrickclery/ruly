---
phase: quick-261210-ukk
plan: 01
type: execute
wave: 1
depends_on: []
files_modified:
  - site/scripts/generate-squash-data.rb
  - site/lib/squash-data.json
  - site/lib/squash-data.ts
  - site/package.json
  - site/package-lock.json
  - site/README.md
  - site/app/layout.tsx
  - site/app/globals.css
  - site/app/page.tsx
  - site/components/Tabs.tsx
  - site/components/SquashView.tsx
  - site/components/CopyLine.tsx
  - site/components/ThemeToggle.tsx
  - site/components/SubagentFiles.tsx
  - site/components/FeatureSections.tsx
  - site/components/Benchmark.tsx
  - site/components/DemoSection.tsx
  - site/components/InteractiveTerminal.tsx
  - site/components/Explorer.tsx
  - site/components/FileTree.tsx
  - site/components/FilePreview.tsx
  - site/lib/generate-demo-data.ts
  - site/lib/demo-types.ts
  - site/public/file.svg
  - site/public/globe.svg
  - site/public/next.svg
  - site/public/vercel.svg
  - site/public/window.svg
autonomous: true
requirements: [QUICK-261210-ukk]

estimate:
  tokens: 170000
  raw_tokens: 170000
  tasks: 3
  confidence: low

must_haves:
  truths:
    - "Picking any of the five fixture recipes (bug, frontend, pr-review, ruby-feature, testing) by mouse or by arrow keys updates the tree markers, the `ruly squash <recipe>` command line, the token line and the output pane, all read from site/lib/squash-data.json, which a real `bin/ruly squash` of bench/fixtures/corpus produced"
    - "Every corpus file in the selected recipe (listed in recipes.yml or pulled in through requires:) carries the amber marker plus a check glyph and heavier weight; the other files stay readable and are labeled not included for screen readers; comms/issue-tracker.md, comms/status-updates.md and database/queries.md are unmarked for every recipe"
    - "Activating an included file in the tree scrolls the output pane to the CLAUDE.local.md section (or selects the skill or command tab) that came from it and marks it; every output section shows its source path"
    - "The theme follows prefers-color-scheme by default, the toggle choice persists in localStorage, an inline head script applies it before paint, and all text meets 4.5:1 (3:1 large) in both themes"
    - "The subagents, output targets, sync and overrides, checks, benchmark and draft-a-recipe sections each show only real captured output, real numbers from bench/results/tokens.json, config copied from README.md, or prose, and no two use the same layout"
    - "The copy buttons for the squash command and the install command report success and failure as text in an aria-live region"
    - "The forbidden client name from CONTEXT.md, U+2014 and emoji appear nowhere under site/ (outside node_modules, .next, out), and squash-data.json holds no temp path, home path or git identity"
    - "`npm --prefix site run lint` and `npm --prefix site run build` pass; Gemfile.lock stays an unstaged modification; nothing is pushed"
  artifacts:
    - path: "site/scripts/generate-squash-data.rb"
      provides: "Runs the real bin/ruly squash on temp copies of bench/fixtures/corpus and writes site/lib/squash-data.json; fails on forbidden strings"
      contains: "squash"
    - path: "site/lib/squash-data.json"
      provides: "Committed corpus tree, recipe membership, real squash outputs, section provenance, README excerpts, token numbers"
      contains: "CLAUDE.local.md"
    - path: "site/lib/squash-data.ts"
      provides: "Types for the JSON and the typed data export"
      contains: "squash-data.json"
    - path: "site/components/SquashView.tsx"
      provides: "Recipe picker, tree pane, output pane, provenance, command line, token line"
      contains: "tabpanel"
    - path: "site/components/ThemeToggle.tsx"
      provides: "Light/dark toggle persisted in localStorage"
      contains: "localStorage"
    - path: "site/components/CopyLine.tsx"
      provides: "Command line with copy button and aria-live status"
      contains: "aria-live"
    - path: "site/components/Benchmark.tsx"
      provides: "Per-recipe bars and medians from tokens.json data"
      contains: "toFixed(1)"
    - path: "site/app/layout.tsx"
      provides: "IBM Plex fonts, metadata, no-flash theme script"
      contains: "IBM_Plex_Mono"
  key_links:
    - from: "site/scripts/generate-squash-data.rb"
      to: "site/lib/squash-data.json"
      via: "bin/ruly squash in a temp workspace with temp HOME, RULY_HOME and XDG_CONFIG_HOME"
      pattern: "RULY_HOME"
    - from: "bench/results/tokens.json"
      to: "site/lib/squash-data.json"
      via: "generator copies ruly_total, load_all and the medians; nothing is recomputed or typed"
      pattern: "tokens.json"
    - from: "README.md"
      to: "site/lib/squash-data.json"
      via: "generator extracts the install command and the remotes:/overrides: YAML blocks"
      pattern: "README.md"
    - from: "site/package.json"
      to: "site/scripts/generate-squash-data.rb"
      via: "npm run data"
      pattern: "generate-squash-data.rb"
    - from: "site/lib/squash-data.ts"
      to: "site/components/SquashView.tsx"
      via: "page.tsx (server) imports data and passes recipe and corpus slices as props"
      pattern: "squash-data"
    - from: "site/app/layout.tsx"
      to: "site/app/globals.css"
      via: "data-theme attribute on html selects the light or dark token set"
      pattern: "data-theme"
---

<objective>
Replace the landing page in `site/` with "The squash": a page that shows ruly compiling many real rule files into one instruction file. The focal point is a split view (fixture tree on the left, real squash output on the right) driven by a recipe picker, followed by one real before/after per feature, an install section and a one-row footer, in light and dark themes.

Purpose: the current page was rejected as generic AI output. Every input and output shown must be real: files from bench/fixtures/corpus, output captured from a real `bin/ruly squash`, numbers from bench/results/tokens.json, config from README.md. All locked decisions in 261210-ukk-CONTEXT.md apply (design read, visual direction, page structure, data, removals, copy rules, accessibility, verification).

Output: a Ruby data generator plus committed JSON, the rebuilt page and components, removal of the old demo, a rewritten site/README.md, local commits only (no push), and a SUMMARY.md carrying the R-31 decision reasons and the R-35 interactive element list.
</objective>

<execution_context>
@~/.claude/gsd-core/workflows/execute-plan.md
@~/.claude/gsd-core/templates/summary.md
</execution_context>

<context>
@.planning/quick/261210-ukk-redesign-site-landing-page-as-the-squash/261210-ukk-CONTEXT.md
@CLAUDE.md
@bench/lib/ruly_bench/squash_runner.rb
@bench/fixtures/corpus/recipes.yml
@bench/results/tokens.json
@site/app/page.tsx
@site/app/layout.tsx
@site/package.json
@.github/workflows/deploy-site.yml

## Planning-time observations (measured on 2026-12-10, use as ground truth)

- `bin/ruly squash <recipe>` on a temp copy of the corpus (temp HOME and RULY_HOME, recipes.yml copied to .recipes.yml, as bench/lib/ruly_bench/squash_runner.rb does) writes:
  - bug: CLAUDE.local.md, .mcp.json, .claude/skills/bug-report/SKILL.md, .claude/commands/triage.md
  - frontend: CLAUDE.local.md, .mcp.json, .claude/skills/deploy/SKILL.md
  - pr-review: CLAUDE.local.md, .mcp.json, .claude/skills/release-notes/SKILL.md, .claude/commands/open-pr.md
  - ruby-feature: CLAUDE.local.md, .mcp.json, .claude/skills/write-adr/SKILL.md
  - testing: CLAUDE.local.md, .mcp.json, and no .claude/ directory (the empty state)
- Section provenance is exact: for every recipe, each included rule file's body (frontmatter block removed, then stripped) appears verbatim in CLAUDE.local.md, and the text between those matches is whitespace only. Order in CLAUDE.local.md:
  - bug: core/communication.md, core/principles.md, bugs/investigation.md, bugs/logs.md, ruby/logging.md, ruby/style.md (ruby/style.md is not listed by the recipe; ruby/logging.md pulls it in through requires:)
  - frontend: core/principles.md, frontend/accessibility.md, frontend/components.md, frontend/styling.md
  - pr-review: core/principles.md, review/code-review.md, review/pull-requests.md, git/commits.md, git/branches.md, security/secrets.md
  - ruby-feature: core/principles.md, ruby/errors.md, ruby/logging.md, ruby/style.md, ruby/performance.md, database/migrations.md, security/input-validation.md
  - testing: core/principles.md, testing/factories.md, testing/flaky-tests.md, testing/rspec.md, ruby/style.md
- comms/issue-tracker.md, comms/status-updates.md and database/queries.md are in no recipe (bench/results/tokens.json `excluding_unreferenced.files` lists the same three).
- Privacy leak found: the developer's shell sets XDG_CONFIG_HOME, so with only HOME overridden, `-a claude-plugin` writes `"author": {"name": <developer's git user.name>}` into plugin.json. With XDG_CONFIG_HOME pointed inside the temp HOME plus GIT_CONFIG_NOSYSTEM=1 and GIT_CONFIG_GLOBAL=/dev/null, the author key is absent.
- The squash stdout prints absolute temp paths (for example the settings.local.json path when a recipe sets `model:`). Never store raw stdout.
- `-a agents` on bug writes only AGENTS.md and prints the line `AGENTS.md target skips Claude-only parts: commands (1)` after a leading emoji. AGENTS.md's first line contains U+2014, so AGENTS.md content must not be stored; store its file list and the notice line only.
- `-a claude-plugin` on bug writes ruly-plugin-bug/.claude-plugin/plugin.json, ruly-plugin-bug/commands/triage.md, ruly-plugin-bug/skills/bug-report/SKILL.md, ruly-plugin-bug/skills/bug-rules/SKILL.md, and prints (after a leading emoji) `Claude Code plugins cannot carry always-on instructions, so the rules were written as skill /bug:bug-rules. For always-on rules run ` followed by the backticked default command and `(CLAUDE.local.md).`
- A recipe `lead` (description, `model: sonnet`, files core/principles.md, subagents bug_investigator with recipe bug and `model: haiku`, and reviewer with recipe pr-review and no model) squashes to .claude/agents/bug_investigator.md with `model: haiku` and .claude/agents/reviewer.md with `model: sonnet`, plus CLAUDE.local.md, .mcp.json, .claude/settings.local.json and the two subagents' skills. No check warnings are printed by any of these squashes.
- The fixture corpus holds no U+2014, no emoji, and no /tmp, /home/ or /Users/ strings.
- README.md sources: install command is the `curl -fsSL ...setup.rb` line under `### One-Line Installation`; the remotes block is the yaml fence after the line starting `**2. Declare it as a remote**`; the overrides block is the yaml fence after the line starting ``**Per-machine tweaks with `overrides:`**``; requirements are "Ruby 3.3+ (with Bundler), and the `gh` CLI for GitHub sources"; the draft section anchor is `#drafting-a-recipe-from-a-project`. README prose contains U+2014 in places, so rewrite prose, copy only the config blocks and the command.
- React server rendering inserts an HTML comment between adjacent text expressions, so any string the verify gates search for (command, source path, numbers, notice lines) must render as one text node. React also escapes apostrophes, so gates avoid them.
- site/node_modules is not installed. Git hooks are not active (core.hooksPath points to a missing directory), so committed files are not reformatted.
- Baselines at HEAD: U+2014 count in site/app site/components site/lib = 7; the font-family name the page uses today appears 3 times in site/app/layout.tsx; decorative-effect class names (the alternation in Task 2's gate) appear 15 times in site/app; site/out does not exist.
</context>

<tasks>

<task type="tracer">
  <name>Task 1: Real squash data end to end: generator, committed JSON, recipe picker and output on the page, old demo removed</name>
  <files>site/scripts/generate-squash-data.rb, site/lib/squash-data.json, site/lib/squash-data.ts, site/package.json, site/package-lock.json, site/components/Tabs.tsx, site/components/SquashView.tsx, site/app/page.tsx, site/components/DemoSection.tsx, site/components/InteractiveTerminal.tsx, site/components/Explorer.tsx, site/components/FileTree.tsx, site/components/FilePreview.tsx, site/lib/generate-demo-data.ts, site/lib/demo-types.ts, site/public/file.svg, site/public/globe.svg, site/public/next.svg, site/public/vercel.svg, site/public/window.svg</files>
  <precondition>`BUNDLE_GEMFILE=Gemfile ruby -rbundler/setup bin/ruly version` succeeds at the repo root (the generator runs bin/ruly the same way).</precondition>
  <read_first>.planning/quick/261210-ukk-redesign-site-landing-page-as-the-squash/261210-ukk-CONTEXT.md, bench/lib/ruly_bench/squash_runner.rb, bench/fixtures/corpus/recipes.yml, bench/results/tokens.json, site/app/page.tsx, site/package.json</read_first>
  <action>
Step 0, skills and setup. Before writing any TSX or CSS, load these skills with the Skill tool and follow them for all three tasks: antislop:antislop, antislop:antislop-ui, antislop:antislop-copywriting, antislop:antislop-human, antislop:antislop-layoutmobile. The antislop mode is already resolved as DURING (session override); do not ask the mode question. If you also load the dataviz skill for the benchmark bars in Task 3, the color rules in CONTEXT.md win over its palette. Run `npm --prefix site ci` once because site/node_modules is missing. The user's general commit-and-push preference is suspended for this task by the locked CONTEXT.md decision: commit locally, never push (a push to main touching site/ deploys the live site before the orchestrator's browser check). Never stage, commit or revert Gemfile.lock; stage by explicit path only, never with -A or -u.

Step 1, the generator. Create site/scripts/generate-squash-data.rb (frozen_string_literal, project Ruby conventions from CLAUDE.md, rubocop clean against the root .rubocop.yml). Follow the pattern of bench/lib/ruly_bench/squash_runner.rb but do not require bench/lib/ruly_bench (it loads tiktoken and its workspace copy cannot add an extra recipe). Behavior:
- Paths derive from the script location: repo root two levels up, corpus bench/fixtures/corpus, tokens bench/results/tokens.json, README.md, output site/lib/squash-data.json.
- A squash helper takes the argv after `squash` (for example `bug`, or `bug -a agents`) and an optional hash of extra recipes. It creates a Dir.mktmpdir with a fixed prefix (for example `ruly-site-data`), makes home/ and work/, copies every corpus entry except dot entries and CLAUDE.local.md into work/, writes work/.recipes.yml from the parsed corpus recipes.yml merged with the extra recipes (a verbatim copy when there are none), records the file list, then runs `RbConfig.ruby -rbundler/setup <repo>/bin/ruly squash ...` as an argv array (no shell) through Open3.capture2e with chdir work and env BUNDLE_GEMFILE=<repo>/Gemfile, HOME=<tmp>/home, RULY_HOME=<tmp>/work, XDG_CONFIG_HOME=<tmp>/home/.config, GIT_CONFIG_NOSYSTEM=1, GIT_CONFIG_GLOBAL=File::NULL. On a non-zero exit it aborts with the last 20 output lines. It yields the work dir, the sorted list of files the squash created (relative to work, excluding .recipes.yml) and the log (the log is used only for the targeted lines described in Task 3, never stored whole). Recipe names come from the corpus recipes.yml and must match the same name pattern squash_runner.rb uses. Keep every temp dir path in a list for the scan below.
- Corpus files: every .md under the corpus, sorted, each with path (corpus-relative), dir, kind (`skill` under skills/, `command` under commands/, otherwise `rule`) and requires (the frontmatter `requires:` entries resolved against the file's own directory to corpus-relative paths). Fail unless the count equals `corpus_stats.files` in tokens.json.
- For each recipe in recipes.yml order: name, description, command (the single string `ruly squash <name>`), listed (the files:, skills: and commands: entries with directory entries expanded to their sorted .md files, corpus-relative). Run the default squash. Map provenance: for each rule file, take its body with the leading frontmatter block removed and stripped, find it in CLAUDE.local.md; fail if a body occurs more than once. Sort matches by offset, fail on overlap, fail if any non-whitespace text lies outside the matches, then convert to sections of { source, startLine, endLine } (1-based, inclusive, contiguous from line 1 to the last line; blank separator lines belong to the preceding section; line count is the content with one trailing newline removed, split on newlines). Fail if a listed rule file has no section. required: every section source that is not listed, with by set to the first section source whose requires contains it; fail if none does. outputs: CLAUDE.local.md first (content plus sections), then each .claude/skills/NAME/SKILL.md mapped to source skills/NAME.md and each .claude/commands/REL mapped to commands/REL, each with content and source; fail if a source is not in listed or a listed skill or command has no output. tokens: rulyTotal, loadAll, nativeFloor and reductionVsLoadAllPct copied from the matching tokens.json recipe entry; fail if it is missing.
- corpus.unreferenced: tokens.json `excluding_unreferenced.files`; fail if any of them is included by any recipe.
- benchmark: encoding, label, load_all and native_floor baselines, the summary medians for reduction vs load-all and vs native floor, and the same two medians from excluding_unreferenced, all copied from tokens.json.
- readme: installCommand, remotesYaml and overridesYaml extracted from README.md at the locations listed in the context observations; fail if any is not found.
- Before writing, serialize with JSON.pretty_generate plus a trailing newline and scan that string. Abort without writing, naming the failed check, if it contains: the forbidden client name from CONTEXT.md (case-insensitive, with an optional space, underscore, dot or hyphen between its two halves; assemble the pattern at runtime from a reversed string or character codes so this source file never contains the name and passes the same site-wide grep), the character U+2014 (write it as a \u escape), any emoji (code points U+1F000 to U+1FAFF, or U+FE0F), the real home directory (Dir.home), any temp dir path the run created or the Dir.tmpdir-plus-prefix path, or the developer's git user.name or user.email read once with the normal environment (skip a check whose value is empty). Output must be deterministic: no timestamps, sorted listings, stable key order.
- Add the npm script `"data": "ruby scripts/generate-squash-data.rb"` to site/package.json.

Step 2, types. Create site/lib/squash-data.ts: exported types for the JSON (corpus files, recipes, outputs, sections, required entries, tokens, benchmark, readme) and a typed default export of the imported JSON. The page reads data only through this module.

Step 3, the tracer UI. Create site/components/Tabs.tsx: a shared keyboard tab helper (role tablist, native button elements with role tab, aria-selected, aria-controls, roving tabindex, ArrowLeft/ArrowRight and ArrowUp/ArrowDown move and select, Home and End jump). Create site/components/SquashView.tsx (client component) rendered inside a section with id `squash`: the recipe picker as a tablist of the five recipes (name in Plex Mono via the mono font variable, real description beneath), and a tabpanel holding the command line (the recipe's command string rendered as one text node) and the CLAUDE.local.md output rendered as one block per section, each labeled with its source path as one text node above the section's lines in a pre. page.tsx (server) imports the data module and passes the recipes and corpus files as props; do not import the JSON inside client components. Bug is selected initially. Task 2 extends this same component with the tree pane, output tabs, provenance and theme, so keep state for the selected recipe and the marked source in SquashView.

Step 4, remove the old demo. Replace the DemoSection import and usage in site/app/page.tsx with the squash section. Delete with git rm: site/components/DemoSection.tsx, site/components/InteractiveTerminal.tsx, site/components/Explorer.tsx, site/components/FileTree.tsx, site/components/FilePreview.tsx, site/lib/generate-demo-data.ts, site/lib/demo-types.ts, and the five unused starter SVGs in site/public/ (file, globe, next, vercel, window). Remove react-syntax-highlighter and @types/react-syntax-highlighter with `npm --prefix site uninstall` so package-lock.json follows. Keep site/app/favicon.ico.

Step 5. Run `npm --prefix site run data`, run the verify command, then commit the task's paths explicitly (including the git rm deletions and site/lib/squash-data.json) with a `feat(quick-261210-ukk): ...` message. Do not push.
  </action>
  <verify>
    <automated>ruby site/scripts/generate-squash-data.rb && H="$(sha256sum < site/lib/squash-data.json)" && ruby site/scripts/generate-squash-data.rb && test "$H" = "$(sha256sum < site/lib/squash-data.json)" && bundle exec rubocop site/scripts/generate-squash-data.rb && node -e 'const d=require("./site/lib/squash-data.json");const ok=(c,m)=>{if(!c){console.error("FAIL "+m);process.exit(1)}};const j=JSON.stringify;ok(d.corpus.files.length===30,"corpus files");ok(j(d.recipes.map(r=>r.name))===j(["bug","frontend","pr-review","ruby-feature","testing"]),"recipe names");const bug=d.recipes[0];ok(bug.command==="ruly squash bug","command");ok(bug.description==="Investigating and fixing a reported bug","description");ok(j(bug.outputs.map(o=>o.path).sort())===j([".claude/commands/triage.md",".claude/skills/bug-report/SKILL.md","CLAUDE.local.md"]),"bug outputs");const md=bug.outputs.find(o=>o.path==="CLAUDE.local.md");ok(j(md.sections.map(s=>s.source))===j(["core/communication.md","core/principles.md","bugs/investigation.md","bugs/logs.md","ruby/logging.md","ruby/style.md"]),"bug sections");const n=md.content.replace(/\n$/,"").split("\n").length;ok(md.sections[0].startLine===1&&md.sections.at(-1).endLine===n&&md.sections.every((s,i)=>i===0||s.startLine===md.sections[i-1].endLine+1),"contiguous sections");ok(bug.required.some(r=>r.path==="ruby/style.md"&&r.by==="ruby/logging.md"),"required");ok(bug.tokens.rulyTotal===2677&&bug.tokens.loadAll===9972,"tokens");ok(d.recipes[4].outputs.length===1,"testing writes only CLAUDE.local.md");ok(j(d.corpus.unreferenced)===j(["comms/issue-tracker.md","comms/status-updates.md","database/queries.md"]),"unreferenced");ok(d.readme.installCommand.startsWith("curl -fsSL https://raw.githubusercontent.com/patrickclery/ruly/main/setup.rb"),"install command")' && ! grep -qi "work.\?axle" site/lib/squash-data.json && ! grep -q "—" site/lib/squash-data.json && ! grep -qF "$HOME" site/lib/squash-data.json && test ! -e site/components/InteractiveTerminal.tsx && test ! -e site/components/DemoSection.tsx && test ! -e site/components/Explorer.tsx && test ! -e site/components/FileTree.tsx && test ! -e site/components/FilePreview.tsx && test ! -e site/lib/generate-demo-data.ts && test ! -e site/lib/demo-types.ts && test ! -e site/public/next.svg && test ! -e site/public/vercel.svg && test ! -e site/public/file.svg && test ! -e site/public/globe.svg && test ! -e site/public/window.svg && node -e 'const p=require("./site/package.json");const k=Object.keys({...p.dependencies,...p.devDependencies});if(k.some(x=>x.includes("syntax-highlighter"))||!p.scripts.data)process.exit(1)' && npm --prefix site run lint && npm --prefix site run build && node -e 'const h=require("fs").readFileSync("site/out/index.html","utf8").replace(/<script[\s\S]*?<\/script>/g,"");const need=["ruly squash bug","core/communication.md","ruby/style.md","Investigating and fixing a reported bug","Writing and fixing automated tests","role=\"tablist\""];const miss=need.filter(s=>!h.includes(s));if(miss.length){console.error("missing in rendered HTML:",miss);process.exit(1)}'</automated>
    Baselines: site/lib/squash-data.json absent [HEAD=0 EXPECT==1 file]; forbidden-name matches in site/ [HEAD=0 EXPECT==0, guard]; old demo files present [HEAD=7 components+lib files, 5 SVGs EXPECT==0]; syntax-highlighter deps [HEAD=2 EXPECT==0]; rendered needles "ruly squash bug", "core/communication.md" in site/ sources [HEAD=0 EXPECT>=1 in site/out/index.html markup].
  </verify>
  <done>squash-data.json is produced by real squashes, is byte-identical across two runs, passes the structural assertions and the forbidden-string scans; the built page renders the five-recipe picker and the bug recipe's CLAUDE.local.md sections with source paths (checked in markup with script payloads stripped); the old demo files, starter SVGs and the syntax highlighter packages are gone; lint, build and rubocop pass; the task is committed locally and not pushed.</done>
</task>

<task type="auto">
  <name>Task 2: The page around the squash: theme, fonts, header, hero, complete split view with provenance, install, footer</name>
  <files>site/app/layout.tsx, site/app/globals.css, site/app/page.tsx, site/components/SquashView.tsx, site/components/Tabs.tsx, site/components/CopyLine.tsx, site/components/ThemeToggle.tsx</files>
  <precondition>Network access to Google Fonts at build time (next/font/google downloads IBM Plex during `next build`).</precondition>
  <read_first>.planning/quick/261210-ukk-redesign-site-landing-page-as-the-squash/261210-ukk-CONTEXT.md, site/app/layout.tsx, site/app/globals.css, site/lib/squash-data.ts</read_first>
  <action>
Follow the loaded antislop skills and the CONTEXT.md sections Visual direction, Page structure items 1, 2, 3, 5 and 6, Copy rules, and Accessibility and function. Record a one-line reason for each major decision as you make it (for the R-31 list in SUMMARY.md).

layout.tsx: replace the current next/font families with IBM_Plex_Sans and IBM_Plex_Mono from next/font/google (weights 400 and 600, latin subset, exposed as CSS variables). Keep html lang="en" and add suppressHydrationWarning to html, because the theme script changes data-theme before hydration. Metadata: a unique title and a short description, both without U+2014, both saying what ruly does in plain words. In head, add one inline script whose body is a constant string with no interpolated data: it reads the stored choice from localStorage inside try/catch, falls back to matchMedia for prefers-color-scheme, and sets data-theme on document.documentElement. That script is the only raw-HTML injection in the site.

globals.css: remove the old color theme, the old effect classes and the old demo keyframes. Define light and dark token sets selected by the data-theme attribute (with color-scheme set to match): page surface, pane surface, border, ink, muted ink, dimmed ink for not-included tree rows, the amber marker fill, and a focus ring color. True neutral greys with no blue tint. The amber is a fill behind ink-colored text, never a text color, and is used only for included tree rows and the marked output section. Expose the tokens to Tailwind 4 through an inline theme block, map the sans and mono font variables, and define exactly two radius values (panes, controls). No shadows, no color ramps, no frosted backdrops, no halos, no background grid. Transitions only for the recipe-switch fade and the tree marker change, 250ms or less, and a prefers-reduced-motion: reduce rule that turns them off. Run the antislop-human contrast checker on every text and background pair in both themes (ink, muted, dimmed rows, ink on amber, focus ring against both surfaces, bar fills from Task 3 at 3:1 non-text) and keep the measured ratios for SUMMARY.md; every text pair must be at least 4.5:1 (3:1 for large text).

ThemeToggle.tsx (client): a native button with an accessible name that states what it does, cursor pointer, visible focus ring, distinct hover and active states. It flips data-theme between light and dark and stores the choice in localStorage. Read the current theme with useSyncExternalStore (server snapshot returns null so the label renders after hydration) instead of calling setState inside an effect, which the Next 16 react-hooks lint rules reject.

CopyLine.tsx (client): a plain code line (Plex Mono, horizontal scroll inside its own box) and a native copy button. No window chrome, no traffic-light dots, no typing animation. navigator.clipboard.writeText; on success the status text reads Copied, on failure (rejected promise or clipboard unavailable) it tells the reader to select the line and copy it by hand. The status text lives in an aria-live="polite" region and clears after a few seconds. Used for the squash command and the install command.

SquashView.tsx, complete it:
- Recipe picker stays the Tabs tablist from Task 1. Switching recipe resets the marked source, selects the CLAUDE.local.md output tab and fades the output pane in (opacity only, 250ms or less, none under reduced motion).
- Command line: CopyLine with the recipe's command string.
- Token line: the recipe's rulyTotal and loadAll formatted with Intl.NumberFormat("en-US") as separate single text nodes, plus a caveat that these are cl100k_base counts on ruly's synthetic fixture, not a real rules repo.
- Left pane, the tree: all corpus files grouped by directory, directories in path order. A file is included when it is in the recipe's listed array or its required array. Included rows are native buttons with the amber fill, a check glyph (text glyph or tiny inline SVG), heavier weight, and screen-reader text saying included; required files add visible text naming the file whose requires: pulled them in. Not-included rows are plain list items (no button, so no dead control) in the dimmed ink color with screen-reader text saying not included. The three unreferenced files therefore stay unmarked for every recipe.
- Right pane, the output: a Tabs tablist of the recipe's output files (CLAUDE.local.md first, then skills and commands, full relative paths in mono). CLAUDE.local.md renders section by section, each section labeled with its source path; skill and command files render their content with their source path label. When the recipe writes only CLAUDE.local.md (testing), a sentence under the tabs says it writes no skills or commands. Long lines scroll horizontally inside the pre; the pane scrolls vertically inside a bounded height.
- Provenance: activating an included rule row selects the CLAUDE.local.md tab, scrolls the output pane's own scroll container (not the window) to that section, marks the section with the amber fill behind its label, and moves focus to the section with preventScroll (the section gets tabIndex -1 and an accessible label naming its source). Activating an included skill or command row selects its output tab and marks it the same way. Use instant scrolling under reduced motion.
- Mobile: below the desktop breakpoint the panes stack, the tree pane collapses behind a native disclosure button with aria-expanded (the button is hidden at desktop widths, where the tree is always shown), tap targets are at least 44px tall, and nothing overflows the viewport horizontally.

page.tsx, rebuild around the squash section:
- Header: a skip link to #main (first focusable element), the wordmark `ruly` in Plex Mono as plain text (no logo), anchor links only to sections that exist on the page at this point (#squash and #install; Task 3 adds the feature anchors), a GitHub link (https://github.com/patrickclery/ruly) and ThemeToggle.
- main with id="main". Hero: one h1 with the current text "Compose the rules each task needs from one shared rules repo." (no pill or badge above it), one plain sentence of explanation, a primary action link to #install whose label names the action (not a generic call to action), and a secondary GitHub link. Keep the hero short so the squash view is visible without a long scroll on desktop.
- The squash section directly under the hero.
- Install section with id="install": readme.installCommand in a CopyLine and the requirements (Ruby 3.3+ with Bundler, and the gh CLI for GitHub sources).
- Footer in one row: GitHub, RubyGems (https://rubygems.org/gems/ruly) and the MIT license (https://github.com/patrickclery/ruly/blob/main/LICENSE.txt).
- Headings: exactly one h1, no skipped levels. Every control is a native button or a[href] with an accessible name, cursor pointer, a visible focus ring, and distinct hover and active states. Links and buttons use ink with underline or border, never the amber. Mono only for file names, file content and commands, never for headings. No U+2014, no emoji, no buzzwords, no generic calls to action, no invented statistics.

Run the verify command, then commit the task's paths explicitly with a `feat(quick-261210-ukk): ...` message. Do not push.
  </action>
  <verify>
    <automated>npm --prefix site run lint && npm --prefix site run build && grep -q 'IBM_Plex_Sans' site/app/layout.tsx && grep -q 'IBM_Plex_Mono' site/app/layout.tsx && ! grep -rq 'Geist' site/app && ! grep -rq "—" site/app site/components site/lib && ! grep -rEiq 'gradient|glow|blur' site/app site/components && node -e 'const fs=require("fs"),p=require("path");const re=/[\u{1F000}-\u{1FAFF}\u{FE0F}]/u;const bad=[];const walk=f=>{if(fs.statSync(f).isDirectory()){for(const e of fs.readdirSync(f))walk(p.join(f,e))}else if(/\.(tsx?|css|json|md|rb|mjs)$/.test(f)&&re.test(fs.readFileSync(f,"utf8")))bad.push(f)};process.argv.slice(1).forEach(walk);if(bad.length){console.error("emoji in:",bad);process.exit(1)}' site/app site/components site/lib && grep -qF 'localStorage' site/out/index.html && grep -qF 'prefers-color-scheme' site/out/index.html && grep -qF 'data-theme' site/out/index.html && test "$(grep -o '<h1' site/out/index.html | wc -l)" -eq 1 && node -e 'const h=require("fs").readFileSync("site/out/index.html","utf8").replace(/<script[\s\S]*?<\/script>/g,"");const need=["id=\"install\"","id=\"main\"","href=\"#main\"","issue-tracker.md","database/queries.md","not included","2,677","9,972","aria-live","aria-expanded","curl -fsSL https://raw.githubusercontent.com/patrickclery/ruly/main/setup.rb","rubygems.org/gems/ruly","LICENSE.txt"];const miss=need.filter(s=>!h.includes(s));if(miss.length){console.error("missing in rendered HTML:",miss);process.exit(1)}const ids=new Set([...h.matchAll(/\sid="([^"]+)"/g)].map(m=>m[1]));const bad=[...h.matchAll(/href="#([^"]*)"/g)].map(m=>m[1]).filter(a=>!ids.has(a));if(bad.length){console.error("anchors without target:",bad);process.exit(1)}'</automated>
    Baselines: IBM_Plex in site/app/layout.tsx [HEAD=0 EXPECT>=2]; old font family name in site/app [HEAD=3 EXPECT==0]; U+2014 lines in site/app site/components site/lib [HEAD=7 EXPECT==0]; decorative-effect alternation lines in site/app site/components [HEAD=15 EXPECT==0]; emoji files [HEAD=0 EXPECT==0, guard]; "localStorage", "issue-tracker.md", "not included", "2,677", "9,972", "aria-expanded", id="install" in site/ sources [HEAD=0 each EXPECT>=1 in built output]; h1 count [HEAD=1 EXPECT==1, guard].
  </verify>
  <done>The page has the header with skip link and theme toggle, the hero with one h1, the complete split view (tree with included and not-included rows, output tabs, provenance, copy button, token line, empty state, mobile collapse), the install section and the one-row footer; IBM Plex replaces the old fonts; both themes are defined with measured contrast; every in-page anchor resolves; lint and build pass; the task is committed locally and not pushed.</done>
</task>

<task type="auto">
  <name>Task 3: Feature before/afters from real squashes, benchmark bars, site README, full verification and SUMMARY inputs</name>
  <files>site/scripts/generate-squash-data.rb, site/lib/squash-data.json, site/lib/squash-data.ts, site/components/SubagentFiles.tsx, site/components/FeatureSections.tsx, site/components/Benchmark.tsx, site/app/page.tsx, site/README.md</files>
  <read_first>.planning/quick/261210-ukk-redesign-site-landing-page-as-the-squash/261210-ukk-CONTEXT.md, site/scripts/generate-squash-data.rb, site/lib/squash-data.ts, README.md (lines 306-370 for sync and overrides, 746-845 for output targets, 900-921 for drafting a recipe, 1012-1150 for subagents)</read_first>
  <action>
Extend the generator (same scan, same determinism):
- subagents: define the extra recipe `lead` only in the temp workspace (never edit bench/fixtures/corpus): description "Coordinating a bug fix with an investigator and a reviewer subagent", model sonnet, files core/principles.md, subagents bug_investigator (recipe bug, model haiku) and reviewer (recipe pr-review, no model). Store recipeYaml as the YAML dump of a recipes: hash holding only lead (drop the leading document marker), command `ruly squash lead`, files (every file the squash created, sorted) and agents (path and content of each .claude/agents/*.md, sorted). Fail unless bug_investigator.md contains `model: haiku` and reviewer.md contains `model: sonnet`, the real evidence for the subagent-then-recipe fallback.
- targets: recipe bug, three runs with flag null, `-a agents` and `-a claude-plugin`, each with command (the full command as one string, for example `ruly squash bug -a agents`), files (sorted created files; the default run may reuse the bug recipe run) and notice: the first log line containing `skips Claude-only parts` or `cannot carry always-on instructions` with its leading non-ASCII symbols and whitespace stripped (null for the default run); fail if the agents or plugin run has none. For the plugin run also store manifest, the content of ruly-plugin-bug/.claude-plugin/plugin.json (it must not contain an author key; fail if it does). Do not store AGENTS.md or any other content beyond what is listed here.
- checks: scan the log of every squash for the ambiguous-link header (`Ambiguous markdown link references detected`) and the duplicate-skill-requires header (`Skill requires optimization suggestion`) and store checks.triggered as the list of run commands that printed either (expected empty). Update site/lib/squash-data.ts types.

Build the sections between the squash section and the install section, each with its own id, h2 and a composition different from the others and from the squash view (per CONTEXT.md RHYTHM 2; no repeated centered title plus card grid):
- Subagents (Benchmark.tsx is separate; this and the next four live in FeatureSections.tsx as server components, with SubagentFiles.tsx as the one client piece): two columns. Left: the lead recipe YAML in a pre, its command in a CopyLine, and prose on the model fallback (each subagent's own model, then the recipe's model, then inherit), pointing at the real result: bug_investigator gets haiku from its entry, reviewer gets sonnet from the recipe. Right: SubagentFiles, a Tabs tablist of the two agent files showing full content in a bounded scrolling pre, and below it the list of files the squash wrote.
- Output targets: three side-by-side columns (stacked on mobile), one per run, each with the command, the file tree built from its files array (nested by path segment, mono) and its notice line as captured text. Prose: AGENTS.md is the cross-agent standard and skips the Claude-only parts (commands, subagents, hooks, MCP servers); a plugin cannot carry always-on rules, so they ship as the skill /bug:bug-rules, loaded when invoked. Show the plugin manifest in a pre.
- Sync and overrides: a prose column beside the two README YAML blocks (remotesYaml, overridesYaml) stacked. Prose rewritten from README.md, not copied (README prose contains U+2014): `ruly squash --sync` mirrors a shared recipes.yml and every file it uses into ~/.config/ruly/remotes/, and overrides: add to a shared recipe per machine (arrays unioned, scalars replaced, subagents merged by name). No invented output.
- Checks: prose only, as a short definition list: ambiguous anchor links (a heading that appears more than once, so a link to it can resolve to the wrong place) and duplicate skill requires (several skills require a file the recipe leaves out). When checks.triggered is empty, add one sentence that none of the squashes on this page triggered either check. Reason for prose (record in SUMMARY.md): no squash of the fixture prints a check message, and producing one would need an input that is not in the repo.
- Benchmark (Benchmark.tsx, server, id benchmark): one row per recipe from the recipes' tokens: recipe name in mono, a track whose full width is loadAll with a fill proportional to rulyTotal, and a text label with both numbers (Intl.NumberFormat en-US) and the reduction percentage. Bars use ink and neutral greys with at least 3:1 against the surface; no amber (it is reserved for inclusion). Then the medians from benchmark: 74.3% smaller than loading every rule and 68.4% smaller than a native layout's always-loaded set; three fixture rules are in no recipe (name them from corpus.unreferenced), and without them the medians are 70.9% and 63.0%. Format every percentage with toFixed(1) rendered as one text node so 63.0 keeps its decimal. State that the corpus is a synthetic fixture, not a real rules repo, counted with cl100k_base, and link https://github.com/patrickclery/ruly/blob/main/docs/benchmarks.md.
- Draft a recipe from a project: short prose (the recipe-from-project skill drafts a recipe from a project's current rules, skills, commands, subagents and MCP servers and writes it only after you approve), a link to https://github.com/patrickclery/ruly#drafting-a-recipe-from-a-project, and the warning, visually set apart with a border and not with color: do not squash ruly-tools inside the project you want to scan, because that squash overwrites CLAUDE.local.md and empties mcpServers in .mcp.json.

Add header anchor links for the new sections that exist (keep the header short; the anchor check fails on any link without a target).

Rewrite site/README.md (replacing the create-next-app text): what the site is; `npm run dev` and `npm run build`; `npm run data` regenerates site/lib/squash-data.json from real squashes of bench/fixtures/corpus and needs Ruby 3.3+ and `bundle install` at the repo root; refresh bench/results/tokens.json first with `bundle exec ruby bench/tokens.rb` when token numbers should change; the JSON is committed because the Pages workflow runs Node only; a push to main that touches site/ deploys. No U+2014, no emoji.

Run `npm --prefix site run data`, then the verify command, and fix every failure. Then commit the task's paths explicitly with a `feat(quick-261210-ukk): ...` message. Do not push. Leave Gemfile.lock as an unstaged modification.
  </action>
  <verify>
    <automated>ruby site/scripts/generate-squash-data.rb && H="$(sha256sum < site/lib/squash-data.json)" && ruby site/scripts/generate-squash-data.rb && test "$H" = "$(sha256sum < site/lib/squash-data.json)" && bundle exec rubocop site/scripts/generate-squash-data.rb && node -e 'const d=require("./site/lib/squash-data.json");const ok=(c,m)=>{if(!c){console.error("FAIL "+m);process.exit(1)}};const j=JSON.stringify;const s=d.subagents;ok(s.command==="ruly squash lead","lead command");ok(j(s.agents.map(a=>a.path))===j([".claude/agents/bug_investigator.md",".claude/agents/reviewer.md"]),"agent files");ok(s.agents[0].content.includes("model: haiku")&&s.agents[1].content.includes("model: sonnet"),"model fallback");ok(s.recipeYaml.includes("subagents:"),"lead yaml");const r=d.targets.runs;ok(d.targets.recipe==="bug"&&r.length===3,"three targets");ok(r[0].files.includes("CLAUDE.local.md"),"default run");ok(j(r[1].files)===j(["AGENTS.md"])&&r[1].notice==="AGENTS.md target skips Claude-only parts: commands (1)","agents run");ok(r[2].files.includes("ruly-plugin-bug/skills/bug-rules/SKILL.md")&&r[2].notice.includes("/bug:bug-rules")&&!r[2].manifest.includes("author"),"plugin run");ok(d.readme.remotesYaml.includes("github: patrickclery/rules")&&d.readme.overridesYaml.includes("this-machine-only.md"),"readme yaml");ok(Array.isArray(d.checks.triggered),"checks")' && ! grep -rqi "work.\?axle" site --exclude-dir=node_modules --exclude-dir=.next --exclude-dir=out && ! grep -rq "—" site/app site/components site/lib site/scripts site/README.md && node -e 'const fs=require("fs"),p=require("path");const re=/[\u{1F000}-\u{1FAFF}\u{FE0F}]/u;const bad=[];const walk=f=>{if(fs.statSync(f).isDirectory()){for(const e of fs.readdirSync(f))walk(p.join(f,e))}else if(/\.(tsx?|css|json|md|rb|mjs)$/.test(f)&&re.test(fs.readFileSync(f,"utf8")))bad.push(f)};process.argv.slice(1).forEach(walk);if(bad.length){console.error("emoji in:",bad);process.exit(1)}' site/app site/components site/lib site/scripts site/README.md && ! grep -rEiq 'gradient|glow|blur' site/app site/components && ! grep -qF "$HOME" site/lib/squash-data.json && N="$(git config user.name || true)" && { test -z "$N" || ! grep -qiF -- "$N" site/lib/squash-data.json; } && E="$(git config user.email || true)" && { test -z "$E" || ! grep -qiF -- "$E" site/lib/squash-data.json; } && npm --prefix site run lint && npm --prefix site run build && test "$(grep -o '<h1' site/out/index.html | wc -l)" -eq 1 && node -e 'const h=require("fs").readFileSync("site/out/index.html","utf8").replace(/<script[\s\S]*?<\/script>/g,"");const need=["ruly squash lead","bug_investigator.md","model: haiku","ruly squash bug -a agents","ruly squash bug -a claude-plugin","ruly-plugin-bug","AGENTS.md target skips Claude-only parts: commands (1)","/bug:bug-rules","github: patrickclery/rules","this-machine-only.md","1,620","74.3","68.4","70.9","63.0","docs/benchmarks.md","drafting-a-recipe-from-a-project","mcpServers","ruly-tools"];const miss=need.filter(x=>!h.includes(x));if(miss.length){console.error("missing in rendered HTML:",miss);process.exit(1)}const ids=new Set([...h.matchAll(/\sid="([^"]+)"/g)].map(m=>m[1]));const bad=[...h.matchAll(/href="#([^"]*)"/g)].map(m=>m[1]).filter(a=>!ids.has(a));if(bad.length){console.error("anchors without target:",bad);process.exit(1)}' && git diff --cached --quiet -- Gemfile.lock && ! git diff --quiet -- Gemfile.lock</automated>
    Baselines: "ruly squash lead", "bug_investigator", "ruly-plugin-bug", "this-machine-only", "1,620" in site/ sources [HEAD=0 each EXPECT>=1 in built output]; forbidden-name matches in site/ [HEAD=0 EXPECT==0, guard]; Gemfile.lock unstaged modification [HEAD=modified EXPECT==modified and unstaged, guard].
  </verify>
  <done>The subagents, output targets, sync and overrides, checks, benchmark and draft sections render from real data or prose with distinct layouts; the generator stays deterministic and scan-clean with the new runs; site/README.md documents `npm run data`; every site-wide gate from CONTEXT.md passes (lint, build, forbidden name, U+2014, emoji, anchors, one h1); Gemfile.lock is still an unstaged modification; commits are local only.</done>
</task>

</tasks>

<threat_model>
## Trust Boundaries

| Boundary | Description |
|----------|-------------|
| developer machine to public site | site/lib/squash-data.json is committed and served publicly on GitHub Pages; anything the generator captures from the local environment becomes public |
| bin/ruly subprocess to generator | squash output and stdout carry environment-derived values (temp paths, git identity from the developer's config) |
| JSON data to browser DOM | rule file content is rendered into the page |
| local commits to live site | a push to main touching site/ deploys immediately |

## STRIDE Threat Register

| Threat ID | Category | Component | Severity | Disposition | Mitigation Plan |
|-----------|----------|-----------|----------|-------------|-----------------|
| T-ukk-01 | Information Disclosure | site/scripts/generate-squash-data.rb env | high | mitigate | Subprocess env sets HOME, RULY_HOME and XDG_CONFIG_HOME inside the temp dir plus GIT_CONFIG_NOSYSTEM=1 and GIT_CONFIG_GLOBAL to the null device, so ruly cannot read the developer's git identity (observed leak via XDG_CONFIG_HOME into plugin.json author). Raw stdout is never stored; only the two notice lines, stripped. |
| T-ukk-02 | Information Disclosure | site/lib/squash-data.json | high | mitigate | Generator scans the serialized JSON before writing and aborts on the real home dir, any temp dir it created, git user.name or user.email, the forbidden client name, U+2014 and emoji. Task 1 and Task 3 verify repeat the home, name, email and client-name checks independently with grep. |
| T-ukk-03 | Information Disclosure | site/ (all files) | high | mitigate | The forbidden client name is assembled at runtime in the generator so no source file contains it; the CONTEXT.md site-wide grep runs in Task 3 verify. |
| T-ukk-04 | Tampering | rendered file content (SquashView, FeatureSections) | medium | mitigate | File content renders only as React text nodes inside pre elements. The single raw-HTML injection is the constant theme script in layout.tsx with no interpolated data. |
| T-ukk-05 | Tampering | generator subprocess calls | low | mitigate | bin/ruly runs as an argv array through Open3 with no shell; recipe names come from the corpus recipes.yml plus the one hard-coded extra recipe and are checked against the squash_runner.rb name pattern. The fixture corpus is never modified (the extra recipe exists only in the temp workspace). |
| T-ukk-06 | Tampering | live site deploy | medium | mitigate | No push in any task; the orchestrator pushes after its browser check. Commits stage explicit paths only. |
| T-ukk-07 | Information Disclosure | Gemfile.lock | low | mitigate | Never staged, committed or reverted; Task 3 verify asserts it is still an unstaged modification. |
| T-ukk-SC | Tampering | npm/pip/cargo installs | high | accept | No new packages. `npm ci` installs the existing lockfile and `npm uninstall` only removes the two syntax highlighter packages. If a new dependency seems needed, stop and report instead of installing. |
</threat_model>

<verification>
Run from the repo root after Task 3 (Task 3's verify covers all of it):
- `npm --prefix site run lint` and `npm --prefix site run build` pass.
- `grep -ri "work.\?axle" site --exclude-dir=node_modules --exclude-dir=.next --exclude-dir=out` prints nothing.
- `grep -r "—" site/app site/components site/lib` prints nothing (HEAD baseline 7).
- `ruby site/scripts/generate-squash-data.rb` twice gives a byte-identical site/lib/squash-data.json, and `bundle exec rubocop site/scripts/generate-squash-data.rb` is clean.
- `git status --short` still shows Gemfile.lock as modified and unstaged; `git log origin/main..HEAD` lists this task's commits (nothing pushed).
- The orchestrator runs the browser check and the antislop Delivery Gate afterwards; mobile overflow, tap target size, focus rings and both themes are confirmed there.
</verification>

<success_criteria>
- The landing page shows the real squash of each of the five fixture recipes with tree markers, provenance and token lines, in light and dark themes.
- Each feature section is a real before/after or prose, never invented output, and each has its own layout.
- The old demo, its invented data, the starter SVGs and the syntax highlighter packages are gone.
- All CONTEXT.md verification commands pass, nothing is pushed, and Gemfile.lock is untouched.
</success_criteria>

<output>
Create `.planning/quick/261210-ukk-redesign-site-landing-page-as-the-squash/261210-ukk-SUMMARY.md` when done. Besides the standard summary sections it must contain:
- R-31: a one-line written reason for each major decision (surfaces, theme mechanism, accent use, type, radius values, tree semantics, output tabs, provenance behavior, motion, each feature section's layout, Checks as prose, bar encoding, the extra `lead` recipe).
- R-35: every interactive element on the page with its behavior (recipe tabs, output file tabs, agent file tabs, included tree rows, tree disclosure button, each copy button, theme toggle, skip link, header anchors, hero actions, footer links, external links).
- The measured contrast ratio for every text and background pair in both themes, and for the bar fills.
- The list of checks the generator enforces and what it fails on.
- Confirmation that Gemfile.lock was not staged and that nothing was pushed.
</output>
