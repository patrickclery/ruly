# Quick task 261210-ukk: redesign site/ as "The squash"

Decisions below were made with the user in the orchestrating session. They are locked. Do not revisit them; plan and build to them.

## Goal

Replace the current landing page in `site/` (Next.js 16 static export, basePath `/ruly`, deployed to GitHub Pages from `main` on any `site/**` change) with a page that shows what ruly does instead of describing it: many rule files go in, one instruction file comes out.

The user chose this direction out of six proposals. The current page was rejected as generic AI output: eyebrow pill above the H1, green radial glow, glowing cards, six identical icon cards, slate plus green palette, default Geist, a 70 word subtitle, a scripted fake terminal with traffic-light dots.

## Hard constraints from the user

- The string "workaxle" (any casing, any spacing such as "work axle") must not appear anywhere under `site/`, including generated data, comments and metadata. The data generator must fail if its output contains it.
- Everything shown as ruly input or output must be real: real files from `bench/fixtures/corpus`, real output captured from a real `bin/ruly squash`, real numbers from `bench/results/tokens.json`, or config copied from README.md. Nothing invented. If a real example cannot be produced for a feature, describe the feature in prose and show no example.

## Design Read

Reading this as: product page for developers evaluating a rules compiler, in a build-output/diff style, dial ENERGY 2 / RHYTHM 2 / MOTION 2.

Before writing UI, the executor must load these skills with the Skill tool and follow them: `antislop:antislop`, `antislop:antislop-ui`, `antislop:antislop-copywriting`, `antislop:antislop-human`, `antislop:antislop-layoutmobile`. antislop mode is already resolved: DURING (session override). Do not ask the mode question. The orchestrator runs the Delivery Gate afterwards; the executor's SUMMARY.md must list a one-line written reason for each major decision (R-31) and a list of every interactive element with its behavior (R-35).

## Visual direction (each with its reason)

- **Surfaces:** editor-neutral, true neutral greys (no blue-slate tint). Reason: the page is a view of files, so it should look like the place files are read.
- **Theme:** light and dark, with a working toggle. Default follows `prefers-color-scheme`, the choice persists in `localStorage`, and an inline script in `<head>` sets it before paint so there is no flash. Reason: developers read files in both, and there is no brand reason to force one (R-21). Both themes must be complete (R-34).
- **Accent:** one, a butternut-squash amber, used only to mark "this file is included in the selected recipe" and the matching section in the output, like a highlighter. Reason: it is the single fact the page exists to show, and it names the command. Amber text fails contrast on light surfaces, so use it as a marker/fill behind ink-colored text; links and buttons use ink with underline or border, not the accent. No other hue. No red/green diff colors.
- **Type:** IBM Plex Sans for prose and IBM Plex Mono for file content, via `next/font/google`. Reason: Plex was drawn for technical documentation and its sans and mono share proportions, so prose and file panes sit together. Mono is for file names, file content and commands only, never for headings.
- **Radius and elevation:** small radius on panes and buttons (one value for panes, one for controls), no pills, no shadows except none at all, no glow, no gradients, no background grid, no blur.
- **Icons:** none decorative. Tree disclosure and check marks may be text glyphs or tiny inline SVG. No icon library.
- **Wordmark:** the text `ruly` set in Plex Mono. Do not create a logo.
- **Motion:** only on recipe switch: tree rows change marker state and the output pane cross-fades, 250ms or less. Disabled under `prefers-reduced-motion: reduce`. No loops, no scroll reveals.
- **No terminal costume:** commands are shown as a plain code line with a copy button. No window chrome, no traffic-light dots, no typed-out animation.

## Page structure

Section compositions must differ from each other (RHYTHM 2): no repeated "centered title plus card grid".

1. **Header:** wordmark, anchor links only to sections that exist on the page, GitHub link, theme toggle. Skip link to main.
2. **Hero:** one `h1` (keep the meaning of the current one: compose the rules each task needs from one shared rules repo), one sentence of plain explanation (not the current 70 word paragraph), a primary action that scrolls to the install section and a secondary link to GitHub. No pill or badge above the h1.
3. **The squash view (the focal point, directly under the hero text, visible without a long scroll on desktop):**
   - Recipe picker for the five fixture recipes: `bug`, `frontend`, `pr-review`, `ruby-feature`, `testing`, each with its real `description` from the fixture `recipes.yml`. Keyboard operable (proper tabs or radio group semantics with arrow keys).
   - The command for the selected recipe (`ruly squash bug`) as a code line with a copy button.
   - Left pane: the full fixture tree (all 30 files, by directory). Files in the selected recipe carry the amber marker plus a non-color cue (check glyph and weight). Files not in the recipe stay readable (contrast still at least 4.5:1) and are labeled as not included for screen readers. The three files in no recipe stay unmarked for every recipe, which is honest.
   - Right pane: the real output of that squash. Tabs or a list for each file written: `CLAUDE.local.md` plus each skill and command file ruly wrote under `.claude/`. If a recipe writes no skills or commands, say so in a sentence (empty state).
   - Provenance: activating an included file on the left scrolls the right pane to the section that came from it and marks it. Each output section shows its source path.
   - Real token line per recipe from `bench/results/tokens.json`: ruly total versus load-all, with the caveat that the numbers are for the synthetic fixture.
   - Mobile: panes stack, the tree is collapsible, nothing overflows the viewport horizontally, long code scrolls inside its own pane, tap targets at least 44px.
4. **Feature sections, each a real before/after, each laid out differently.** Include a section only if its example is real:
   - Subagents: a recipe with `subagents:` and the real `.claude/agents/*.md` files a squash writes for it. The generator may define an extra recipe on top of the fixture corpus for this, since the fixture recipes have none. Mention the model fallback: subagent, then recipe, then inherit.
   - Output targets: the same recipe squashed three ways (default, `-a agents`, `-a claude-plugin`) with the real file tree each produces. Keep the fact that AGENTS.md skips the Claude-only parts, and that a plugin carries the rules as a skill.
   - Sync and overrides: prose plus the real `remotes:` and `overrides:` config from README.md. No fake output.
   - Checks: what each squash checks (ambiguous anchor links, duplicate skill requires). Show a real captured check message only if one can be produced from the repo; otherwise prose.
   - Benchmark: horizontal bars per recipe built from `bench/results/tokens.json` (ruly total against load-all), the medians 74.3% and 68.4%, the "three fixture rules are in no recipe" caveat with 70.9% and 63.0%, the statement that this is a synthetic fixture and not a real rules repo, and a link to `docs/benchmarks.md` on GitHub. Bars need text labels with the numbers; not color alone.
   - Draft a recipe from a project: short prose, the link to the README section, and keep the warning not to squash `ruly-tools` inside the project being scanned (it overwrites `CLAUDE.local.md` and empties `mcpServers` in `.mcp.json`).
5. **Install:** `id="install"`, the real install command from README.md with a copy button, and the requirements (Ruby 3.3+, `gh`).
6. **Footer:** GitHub, RubyGems, license. One row, not a four column template.

## Data

- Add a generator script (Ruby, under `site/scripts/` or `bench/`) that runs the real `bin/ruly squash` on a temp copy of `bench/fixtures/corpus`, the way `bench/lib/ruly_bench/squash_runner.rb` does (temp HOME and RULY_HOME), and writes one JSON file under `site/lib/` holding: the corpus tree, each recipe's description and file membership, each written output file's content, and the mapping from corpus file to its section in `CLAUDE.local.md`. Commit the JSON: the Pages build has Node only, no Ruby.
- The JSON must not contain temp paths, the developer's home directory, or any personal information. The generator scrubs or fails.
- Token numbers are read from `bench/results/tokens.json`, not recomputed and not typed by hand.
- Add an npm script to regenerate, and note it in `site/README.md`.

## Remove

`components/InteractiveTerminal.tsx`, `components/DemoSection.tsx`, `lib/generate-demo-data.ts` (its content is invented and describes a `profiles.yml` that ruly does not have), the unused Next starter SVGs in `site/public/`, and `react-syntax-highlighter` if it is no longer used. Rewrite or delete `Explorer`, `FileTree`, `FilePreview` as needed.

## Copy rules

- No em dash character anywhere, including the `<title>` (the current title has one).
- No emoji. No buzzwords (seamless, powerful, effortless, and the like). No generic CTAs ("Get Started", "Learn More").
- No testimonials, no logo bar, no FAQ, no invented statistics.

## Accessibility and function

- `html lang`, unique `<title>`, landmarks, one `h1`, no skipped heading levels.
- Every control is a native `button` or `a[href]` with an accessible name, `cursor: pointer`, visible focus ring, distinct hover and active states. No dead controls. Every anchor points to an id that exists.
- All text at least 4.5:1 (3:1 for large text) in both themes, including dimmed tree rows and placeholder text.
- Copy buttons report success ("Copied") and failure in text, via an `aria-live` region.

## Verification the executor must run

- `cd site && npm run lint && npm run build` both pass.
- `grep -ri "work.\?axle" site --exclude-dir=node_modules --exclude-dir=.next --exclude-dir=out` returns nothing.
- `grep -r "—" site/app site/components site/lib` returns nothing.
- Do NOT push. A push to `main` touching `site/**` deploys the live site; the orchestrator checks the page in a browser first and pushes afterwards.
- Leave the unrelated modified `Gemfile.lock` in the working tree alone: do not stage, commit or revert it.
