---
phase: quick-261210-ukk
plan: 01
status: complete
subsystem: site
tags: [site, nextjs, landing-page, data-generator, accessibility, theming]
requires: [bench/fixtures/corpus, bench/results/tokens.json, README.md, bin/ruly]
provides: [site/scripts/generate-squash-data.rb, site/lib/squash-data.json, squash landing page]
affects: [site/, GitHub Pages deploy on next push to main]
tech-stack:
  added: [IBM Plex Sans and Mono via next/font/google]
  removed: [react-syntax-highlighter, "@types/react-syntax-highlighter", Geist fonts]
  patterns: [committed JSON generated from real CLI runs, data-theme token sets, roving-tabindex Tabs helper]
key-files:
  created:
    - site/scripts/generate-squash-data.rb
    - site/lib/squash-data.json
    - site/lib/squash-data.ts
    - site/components/Tabs.tsx
    - site/components/SquashView.tsx
    - site/components/CopyLine.tsx
    - site/components/ThemeToggle.tsx
    - site/components/SubagentFiles.tsx
    - site/components/FeatureSections.tsx
    - site/components/Benchmark.tsx
  modified:
    - site/app/page.tsx
    - site/app/layout.tsx
    - site/app/globals.css
    - site/package.json
    - site/package-lock.json
    - site/README.md
  deleted:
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
decisions:
  - "Agent files keep everything ruly writes except the one Last generated timestamp line, which changes every run; the generator fails unless exactly one such line exists, and the page says it was left out"
  - "CLAUDE.local.md output wraps long lines inside its pane instead of scrolling sideways, because the fixture's prose lines run to 358 characters"
  - "Commits landed on main as the orchestrator's sequential instruction directs, although the generic protected-branch guard flags main; nothing pushed"
metrics:
  duration: "about 16 min (start 2026-12-11T04:17:21Z)"
  completed: 2026-12-11
actuals:
  tokens: 101000
  tasks: 3
  commits: 3
plan_head_before: 867df213d652f38e6cd3a654b79de3ab70b57fee
plan_head_after: 8c7f643fdf50a6fb7e69f1f563ca77667e1dbd8a
---

# Quick 261210-ukk Plan 01: The squash landing page Summary

The site's landing page now shows real `bin/ruly squash` output for the five fixture recipes. A recipe picker drives an amber-marked fixture tree and an output pane where every section carries its source path. Below it are feature before/afters taken from real squashes, the token bars from `bench/results/tokens.json`, and install config copied from README.md, in light and dark themes.

## Commits

| Task | Commit | Message |
| ---- | ------ | ------- |
| 1 | 95af66a | feat(quick-261210-ukk): generate squash data from real ruly squashes and show it on the site |
| 2 | 66099a3 | feat(quick-261210-ukk): build the squash page with themes, provenance and install |
| 3 | 8c7f643 | feat(quick-261210-ukk): add feature sections from real squashes and the benchmark bars |

Nothing pushed (`git log origin/main..HEAD` lists the 3 task commits plus the orchestrator's pre-dispatch docs commit 867df21). Gemfile.lock was never staged, committed or reverted and is still ` M` in `git status`.

## Verification

- Task 1, 2 and 3 `<automated>` verify commands: all PASS (the full Task 3 command, which repeats the site-wide gates, was re-run after the last edit).
- `npm --prefix site run lint`: eslint printed no findings.
- `npm --prefix site run build`: ends with `Route (app) ┌ ○ / └ ○ /_not-found  ○ (Static) prerendered as static content`. One Next warning about the root `package-lock.json` being inferred as workspace root. It was there before this task and is out of scope.
- `ruby site/scripts/generate-squash-data.rb` twice: byte-identical JSON. `bundle exec rubocop` on it: no offenses.
- Forbidden name grep, U+2014 grep, emoji walk, `$HOME`, git user.name and user.email greps on the JSON: all empty.
- Browser check: I served `site/out` at `/ruly` and drove headless Chrome over CDP at 1440x900, 820x1180 and 375x812, in both color schemes and with reduced motion. No console errors. No horizontal overflow (scrollWidth 375 at 375). See R-35 below.

## R-31: one-line reasons for each major decision

- **Surfaces:** true neutral greys (R=G=B), because the page is a view of files and should look like the place files are read.
- **Theme mechanism:** a `data-theme` attribute set by a constant inline head script (localStorage, else `prefers-color-scheme`), because it applies before paint so there is no flash, and with JS off a media query still picks the OS theme.
- **Accent use:** one butternut amber, only as a fill behind dark text on included tree rows and the marked output section label, because "this file is in the recipe" is the one fact the page exists to show. Links and buttons stay ink with underline or border.
- **Type:** IBM Plex Sans for prose and Plex Mono for file names, content and commands, because Plex was drawn for technical documentation and the two share proportions. Headings stay sans.
- **Radius values:** 6px for panes and 3px for controls, two values only, because the page should read as an editor, not a card stack.
- **No shadows, glows, gradients, blur or grid:** borders separate panes, because elevation means nothing on a page of files.
- **Hero:** left-aligned h1, one sentence and two actions, kept short, because the squash view is the focal point and should start in the first screen on desktop.
- **Tree semantics:** included rows are buttons (they do something: jump to the output). Not-included rows are plain list items in dimmed ink (5.2:1 or more), so there are no dead controls. Both carry screen-reader text with the full path and "included" or "not included".
- **Required files:** a visible "pulled in by ruby/logging.md" line, because `requires:` is the dependency feature and this shows it working on real data.
- **Output tabs:** one tab per written file (CLAUDE.local.md first, then skills, then commands), because the output really is several files.
- **Provenance behavior:** activating an included row scrolls only the output pane, marks the section label amber and moves focus to the section. On stacked mobile panes the pane is brought on screen, because the click has to visibly land somewhere.
- **Sticky source labels and sticky output pane:** while you scroll a long CLAUDE.local.md the current source path stays visible, and on desktop the output pane stays in view while you scan the 30-file tree.
- **Spacing:** sections use 48 to 56px vertical padding, tighter around the squash view, and the gap between a heading and its content is smaller than the gap between sections. Whitespace groups each section, not the page as a whole.
- **Motion:** only the output pane cross-fade on recipe switch (opacity, 180ms) and the 150ms marker color change, both off under reduced motion, because a recipe switch is the one moment the content changes.
- **Subagents layout:** two columns, recipe YAML and command on the left, the real agent files in tabs on the right, because the point is input next to output.
- **Output targets layout:** three equal columns (stacked on mobile), because the comparison is the same recipe three ways and parallel columns make the difference in file trees visible.
- **Sync layout:** YAML blocks wide on the left, prose narrow on the right, on a pane-colored band. This is the reverse of the subagents section, so the two-column sections do not repeat.
- **Checks as prose:** a two-row definition list beside a short intro, because no squash of the fixture prints a check message and producing one would need input that is not in the repo.
- **Bar encoding:** each track is the 9,972 load-all tokens with a control-colored border, filled in grey to the recipe's ruly total, with both numbers and the reduction as text. No amber here, because amber means "included".
- **Draft layout:** one narrow column with the warning in a 2px ink border box, set apart by weight, not color.
- **Extra `lead` recipe:** defined only in the temp workspace's `.recipes.yml`, because the fixture recipes have no subagents and the fixture itself must not change. The page says the data script adds it.
- **Footer:** one row (wordmark, GitHub, RubyGems, MIT license), because that is all the site links to.

## R-35: interactive elements and what each does

All verified by scripted clicks or keys in headless Chrome, with no console errors:

- **Skip link** (first Tab stop): visible on focus, goes to `#main`.
- **Header anchors** The squash, Subagents, Targets, Benchmark, Install: scroll to `#squash`, `#subagents`, `#targets`, `#benchmark`, `#install`. Every in-page href has a target, which the verify script checks.
- **Header GitHub link:** https://github.com/patrickclery/ruly.
- **Theme toggle:** switches `data-theme` light/dark and stores it in localStorage (`ruly-theme`). The choice survives reload. Its label says what it will switch to.
- **Hero "Install ruly":** goes to `#install`. **Hero "Read the source on GitHub":** goes to the repo.
- **Recipe tabs** (5): click or ArrowLeft/Right/Up/Down to move and select, Home and End to jump. Switching updates the command line, the token line, the tree markers and the output tabs. It also resets the marked section and fades the output in.
- **Squash command Copy button:** copies `ruly squash <recipe>`. The aria-live text reads "Copied" on success. On failure (rejected promise or no clipboard, both tested) it reads "Copy failed. Select the line and copy it by hand." It clears after 4s.
- **Tree disclosure button** (below 1024px only): shows or hides the 30-file tree and sets `aria-expanded`. Its label gives the count of files in the recipe.
- **Included tree rows** (rule files): select the CLAUDE.local.md tab, scroll the output pane to that file's section, mark its label amber and focus the section (tested with ruby/style.md: focus "Section from ruby/style.md").
- **Included tree rows** (skills and commands): select that file's output tab and mark it (tested with skills/bug-report.md).
- **Output file tabs:** switch between CLAUDE.local.md and the skill and command files, using the same keyboard model, and reset the pane scroll. The testing recipe shows one tab plus the sentence that it writes no skill or command files.
- **Output pane:** focusable (tabIndex 0) so keyboard users can scroll it.
- **Subagent file tabs** (2): switch between bug_investigator.md and reviewer.md (ArrowRight tested).
- **Subagent command Copy button** and **install command Copy button:** same behavior as the squash command copy.
- **AGENTS.md link** (targets prose): https://agents.md.
- **"How the benchmark is measured":** docs/benchmarks.md on GitHub.
- **"How to run the recipe-from-project skill":** README anchor `#drafting-a-recipe-from-a-project`.
- **Footer links:** GitHub, RubyGems (https://rubygems.org/gems/ruly), MIT license (LICENSE.txt on GitHub).
- **Scrollable pre blocks** (lead YAML, plugin manifest, sync YAML, copy lines): focusable so they can be scrolled from the keyboard.

## Measured contrast (antislop-human contrast-check.py)

| Pair | Light | Dark |
| ---- | ----- | ---- |
| ink on page / pane | #171717 on #f4f4f4 16.30, on #ffffff 17.93 | #ececec on #141414 15.59, on #1c1c1c 14.43 |
| muted on page / pane | #4d4d4d 7.69 / 8.45 | #b3b3b3 8.79 / 8.13 |
| dimmed (not-included rows) on page / pane | #666666 5.22 / 5.74 | #9c9c9c 6.71 / 6.21 |
| text on amber marker | #171717 on #f2b544 9.79 | #141414 on #d99a2e 7.56 |
| ink on hover / pressed | 15.04 / 13.33 | 12.81 / 11.17 |
| primary button text | #f4f4f4 on #171717 16.30, hover on #4d4d4d 7.69 | #141414 on #ececec 15.59, hover on #b3b3b3 8.79 |
| focus ring (non-text, 3:1) | #171717 vs page 16.30, pane 17.93, marker 9.79 | #ececec vs page 15.59, pane 14.43 |
| control borders (non-text, 3:1) | #767676 vs page 4.13, pane 4.54 | #8c8c8c vs page 5.48, pane 5.07 |
| bar fill (non-text, 3:1) | #4d4d4d vs pane 8.45, vs track #e6e6e6 6.77 | #b3b3b3 vs pane 8.13, vs track #2e2e2e 6.48 |

The light amber fill against the white pane is 1.83:1. Inclusion is still readable without seeing that fill: each included row has a check glyph and heavier text in #171717 at 9.79:1, plus screen-reader text. The focus ring is offset 2px outside each control, so in dark mode it sits on the page or pane, never on the amber.

## Generator checks (site/scripts/generate-squash-data.rb)

The generator aborts without writing the JSON, naming the failed check, when:

- the corpus .md count differs from `corpus_stats.files` in tokens.json (30);
- a recipe name fails `/\A[\w.-]+\z/`, or any squash exits non-zero (it prints the last 20 lines of output);
- a rule body appears more than once in CLAUDE.local.md, matches overlap, non-whitespace text sits outside the matched rule bodies, or a listed rule file has no section;
- an output file is in the recipe's output but no listed or `requires:`-reachable file explains it, a skill or command output maps to a file the recipe does not list, or a listed skill or command has no output;
- tokens.json has no entry for a recipe, or a file tokens.json marks unreferenced is included by a recipe;
- the README install command or the `remotes:` / `overrides:` YAML blocks are not found;
- `lead` does not write both agent files, or bug_investigator.md lacks `model: haiku`, or reviewer.md lacks `model: sonnet`;
- an agent file does not have exactly one `Last generated` line;
- the `-a agents` or `-a claude-plugin` run prints no target notice, or plugin.json has an `author` key;
- the serialized JSON contains the forbidden client name (pattern assembled at runtime from reversed halves), U+2014, an emoji (U+1F000 to U+1FAFF or U+FE0F), the real home directory, the temp-dir prefix or any temp dir it created, or the developer's git user.name or user.email.

Each subprocess runs as an argv array with no shell. HOME, RULY_HOME and XDG_CONFIG_HOME point inside the temp dir, with GIT_CONFIG_NOSYSTEM=1 and GIT_CONFIG_GLOBAL=/dev/null. Raw stdout is never stored; only the two notice lines are kept, with their leading symbol stripped.

## Feature sections: real data or prose

- Subagents, output targets, sync and overrides, and benchmark use real captured output, real tokens.json numbers or README config.
- Checks is prose only. None of the squashes printed an ambiguous-link or duplicate-skill-requires message (`checks.triggered` is empty), and producing one would need an input that is not in the repo.
- The draft-a-recipe section is prose plus the README link and the warning, as planned. Showing it in use would need a network fetch and a real project.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Agent files made the JSON non-deterministic**
- **Found during:** Task 3
- **Issue:** ruly writes `*Last generated: <timestamp>*` into each `.claude/agents/*.md`, so two generator runs differed.
- **Fix:** the generator removes only that line (and fails unless exactly one exists). The page states that the line was left out.
- **Files:** site/scripts/generate-squash-data.rb, site/components/FeatureSections.tsx
- **Commit:** 8c7f643

**2. [Rule 3 - Blocking] Subprocess log decoded as US-ASCII**
- **Found during:** Task 3
- **Issue:** the shell locale made `Open3` return US-ASCII, and the notice regex raised `invalid byte sequence` on the emoji prefix.
- **Fix:** force UTF-8 on the log and set `Encoding.default_external` to UTF-8 in the generator.
- **Commit:** 8c7f643

**3. [Rule 2 - Accessibility] Tree rows lacked directory context for screen readers**
- **Found during:** Task 2 (the verify needle `database/queries.md` was missing)
- **Fix:** the visible base name is aria-hidden, and screen-reader text gives the full corpus path plus included or not included.
- **Commit:** 66099a3

**4. [Design] Output content wraps instead of scrolling horizontally**
- **Found during:** Task 2
- **Issue:** the plan says long lines scroll sideways inside the pre. The fixture's prose lines run to 358 characters, which would mean horizontal scrolling for every paragraph.
- **Fix:** output and agent-file content use `pre-wrap`. Commands, YAML and the manifest still scroll sideways inside their own box. Nothing overflows the viewport.

**5. [Design] Output pane is sticky at desktop widths**
- **Found during:** Task 2 browser check
- **Issue:** the 30-row tree is taller than the bounded output pane, which left an empty block beside it.
- **Fix:** the pane is `lg:sticky` with a height capped at `min(40rem, 100vh - 9rem)`.

**6. [Tooling] rubocop Naming/FileName disabled for the generator file**
- The plan and the npm script fix the kebab-case filename. The disable and enable comments carry the reason.

**7. [Process] Commits on main**
- The executor's generic protected-branch guard flags `main`. The orchestrator dispatched this run as a sequential executor on `main` and the plan's verification expects the commits there. I committed locally and pushed nothing.

**8. [Scope] Header anchors**
- The header links to The squash, Subagents, Targets, Benchmark and Install. Sync, Checks and Draft are on the page with ids but not in the header, which keeps it to one row at desktop widths.

## Known Stubs

None. A grep for TODO, FIXME, placeholder, "coming soon" and "not available" in site/app, site/components, site/lib, site/scripts and site/README.md finds nothing.

## Threat Flags

None. The page adds no network endpoints, auth paths or file access beyond the planned threat model. File content renders only as React text nodes. The only raw-HTML injection is the constant theme script.

## Not done or left to the orchestrator

- STATE.md, ROADMAP.md and the docs commit are left to the orchestrator, per the dispatch constraints.
- The push and the final browser check against the live deploy are left to the orchestrator.

## Self-Check: PASSED

- FOUND: site/scripts/generate-squash-data.rb, site/lib/squash-data.json, site/lib/squash-data.ts, site/components/{Tabs,SquashView,CopyLine,ThemeToggle,SubagentFiles,FeatureSections,Benchmark}.tsx, site/README.md
- FOUND commits: 95af66a, 66099a3, 8c7f643 (ancestors of HEAD)
- Old demo files and starter SVGs: absent
