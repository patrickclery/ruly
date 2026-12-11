import CopyLine from "@/components/CopyLine";
import SubagentFiles from "@/components/SubagentFiles";
import type { Readme, Subagents, Targets } from "@/lib/squash-data";

const REPO_URL = "https://github.com/patrickclery/ruly";

const inlineCode = "font-mono text-[0.92em] text-ink";
const textLink = "underline underline-offset-4 hover:decoration-2 active:bg-press";

interface TreeNode {
  name: string;
  children: TreeNode[];
}

function buildTree(paths: string[]): TreeNode[] {
  const root: TreeNode[] = [];
  for (const path of paths) {
    let level = root;
    for (const part of path.split("/")) {
      let node = level.find((n) => n.name === part);
      if (!node) {
        node = { name: part, children: [] };
        level.push(node);
      }
      level = node.children;
    }
  }
  return root;
}

/** Nested list of the files a squash created, in mono, directories marked with a trailing slash. */
export function PathTree({ paths, label }: { paths: string[]; label: string }) {
  const render = (nodes: TreeNode[], depth: number) => (
    <ul className={depth === 0 ? "" : "ml-4 border-l border-line pl-3"}>
      {nodes.map((node) => (
        <li key={node.name} className="leading-6">
          {node.children.length ? `${node.name}/` : node.name}
          {node.children.length > 0 && render(node.children, depth + 1)}
        </li>
      ))}
    </ul>
  );
  return (
    <div aria-label={label} role="group" className="font-mono text-[13px] break-all">
      {render(buildTree(paths), 0)}
    </div>
  );
}

function SectionHeading({ id, children }: { id: string; children: React.ReactNode }) {
  return (
    <h2 id={id} className="text-2xl font-semibold tracking-tight">
      {children}
    </h2>
  );
}

export function SubagentsSection({ subagents }: { subagents: Subagents }) {
  return (
    <section id="subagents" aria-labelledby="subagents-title" className="scroll-mt-4 border-t border-line">
      <div className="mx-auto grid max-w-6xl gap-8 px-4 py-14 lg:grid-cols-[minmax(0,5fr)_minmax(0,7fr)]">
        <div className="min-w-0">
          <SectionHeading id="subagents-title">Subagents get their own recipe and model</SectionHeading>
          <p className="mt-3 text-muted">
            A recipe can list subagents, each built from another recipe. The squash writes one file per subagent
            to <code className={inlineCode}>.claude/agents/</code>. A subagent takes its model from its own entry,
            then from the parent recipe&apos;s <code className={inlineCode}>model:</code>, and otherwise inherits
            the session&apos;s model.
          </p>
          <p className="mt-3 text-muted">
            Here <code className={inlineCode}>bug_investigator</code> sets <code className={inlineCode}>haiku</code>{" "}
            itself, and <code className={inlineCode}>reviewer</code> sets nothing, so it gets{" "}
            <code className={inlineCode}>sonnet</code> from <code className={inlineCode}>lead</code>. The fixture
            recipes have no subagents, so the site&apos;s data script adds this recipe to a temp copy of the
            fixture before squashing.
          </p>
          <pre
            tabIndex={0}
            className="mt-5 overflow-x-auto rounded-pane border border-line bg-pane px-4 py-3 font-mono text-[13px] leading-5"
          >
            {subagents.recipeYaml}
          </pre>
          <CopyLine text={subagents.command} label="subagent squash command" className="mt-3" />
        </div>
        <div className="min-w-0">
          <SubagentFiles agents={subagents.agents} />
          <p className="mt-2 text-sm text-muted">
            Shown as written, except the Last generated timestamp line near the end of each file, which changes
            on every squash.
          </p>
          <h3 className="mt-6 text-sm font-semibold">Every file the squash wrote</h3>
          <div className="mt-2">
            <PathTree paths={subagents.files} label={`Files written by ${subagents.command}`} />
          </div>
        </div>
      </div>
    </section>
  );
}

const TARGET_NAMES: Record<string, string> = {
  "": "Claude Code (default)",
  "-a agents": "AGENTS.md",
  "-a claude-plugin": "Claude Code plugin",
};

export function TargetsSection({ targets }: { targets: Targets }) {
  const plugin = targets.runs.find((run) => run.manifest);
  return (
    <section id="targets" aria-labelledby="targets-title" className="scroll-mt-4 border-t border-line">
      <div className="mx-auto max-w-6xl px-4 py-14">
        <SectionHeading id="targets-title">One recipe, three output targets</SectionHeading>
        <p className="mt-3 max-w-3xl text-muted">
          The same <code className={inlineCode}>{targets.recipe}</code> recipe squashed three ways.{" "}
          <a href="https://agents.md" className={textLink}>
            AGENTS.md
          </a>{" "}
          is the cross-agent instruction file standard, so that target skips the Claude-only parts: commands,
          subagents, hooks and MCP servers. A Claude Code plugin cannot carry always-on instructions, so the plugin
          target ships the rules as a skill that loads when it is invoked.
        </p>
        <ol className="mt-8 grid gap-4 md:grid-cols-3">
          {targets.runs.map((run) => (
            <li key={run.command} className="flex min-w-0 flex-col rounded-pane border border-line bg-pane">
              <div className="border-b border-line px-4 py-3">
                <h3 className="font-semibold">{TARGET_NAMES[run.flag ?? ""] ?? run.flag}</h3>
                <code className="mt-1 block font-mono text-[13px] break-all text-muted">{run.command}</code>
              </div>
              <div className="flex-1 px-4 py-3">
                <PathTree paths={run.files} label={`Files written by ${run.command}`} />
              </div>
              <div className="border-t border-line px-4 py-3 text-sm">
                {run.notice ? (
                  <>
                    <p className="text-muted">ruly printed</p>
                    <p className="mt-1 font-mono text-[13px] leading-5 break-words">{run.notice}</p>
                  </>
                ) : (
                  <p className="text-muted">No target notice: this is the full Claude Code output.</p>
                )}
              </div>
            </li>
          ))}
        </ol>
        {plugin?.manifest && (
          <figure className="mt-6 max-w-2xl">
            <figcaption className="text-sm text-muted">
              The plugin manifest,{" "}
              <code className={inlineCode}>{`ruly-plugin-${targets.recipe}/.claude-plugin/plugin.json`}</code>
            </figcaption>
            <pre
              tabIndex={0}
              className="mt-2 overflow-x-auto rounded-pane border border-line bg-pane px-4 py-3 font-mono text-[13px] leading-5"
            >
              {plugin.manifest}
            </pre>
          </figure>
        )}
      </div>
    </section>
  );
}

export function SyncSection({ readme }: { readme: Readme }) {
  return (
    <section id="sync" aria-labelledby="sync-title" className="scroll-mt-4 border-t border-line bg-pane">
      <div className="mx-auto grid max-w-6xl gap-8 px-4 py-14 lg:grid-cols-[minmax(0,7fr)_minmax(0,4fr)]">
        <div className="min-w-0 space-y-4 lg:order-1">
          <figure>
            <figcaption className="text-sm text-muted">
              <code className={inlineCode}>remotes:</code> in <code className={inlineCode}>~/.config/ruly/recipes.yml</code>
            </figcaption>
            <pre
              tabIndex={0}
              className="mt-2 overflow-x-auto rounded-pane border border-line bg-page px-4 py-3 font-mono text-[13px] leading-5"
            >
              {readme.remotesYaml}
            </pre>
          </figure>
          <figure>
            <figcaption className="text-sm text-muted">
              <code className={inlineCode}>overrides:</code> for one machine
            </figcaption>
            <pre
              tabIndex={0}
              className="mt-2 overflow-x-auto rounded-pane border border-line bg-page px-4 py-3 font-mono text-[13px] leading-5"
            >
              {readme.overridesYaml}
            </pre>
          </figure>
          <p className="text-sm text-muted">Both blocks are copied from the README.</p>
        </div>
        <div className="min-w-0 lg:order-2">
          <SectionHeading id="sync-title">One rules repo on every machine</SectionHeading>
          <p className="mt-3 text-muted">
            <code className={inlineCode}>ruly squash --sync</code> mirrors a shared{" "}
            <code className={inlineCode}>recipes.yml</code> and every file its recipes use into{" "}
            <code className={inlineCode}>~/.config/ruly/remotes/</code>. Without{" "}
            <code className={inlineCode}>--sync</code>, ruly makes no network calls for recipes and reads the
            mirror as it is.
          </p>
          <p className="mt-3 text-muted">
            An <code className={inlineCode}>overrides:</code> entry adds to a shared recipe on one machine instead
            of restating it: arrays are unioned, scalars replaced, and subagents merged by name.
          </p>
        </div>
      </div>
    </section>
  );
}

export function ChecksSection({ triggered }: { triggered: string[] }) {
  return (
    <section id="checks" aria-labelledby="checks-title" className="scroll-mt-4 border-t border-line">
      <div className="mx-auto grid max-w-6xl gap-6 px-4 py-12 md:grid-cols-[minmax(0,1fr)_minmax(0,2fr)]">
        <div>
          <SectionHeading id="checks-title">Checks on every squash</SectionHeading>
          <p className="mt-3 text-muted">
            Every squash that writes files, so not <code className={inlineCode}>--dry-run</code>, checks the
            output for two problems.
          </p>
        </div>
        <div>
          <dl className="divide-y divide-line border-y border-line">
            <div className="grid gap-1 py-4 sm:grid-cols-[12rem_1fr] sm:gap-6">
              <dt className="font-semibold">Ambiguous anchor links</dt>
              <dd className="text-muted">
                A heading that appears more than once in the squashed file, so a link to it can land on the wrong
                copy.
              </dd>
            </div>
            <div className="grid gap-1 py-4 sm:grid-cols-[12rem_1fr] sm:gap-6">
              <dt className="font-semibold">Duplicate skill requires</dt>
              <dd className="text-muted">A file that several skills require but the recipe leaves out.</dd>
            </div>
          </dl>
          {triggered.length === 0 ? (
            <p className="mt-4 text-sm text-muted">
              None of the squashes on this page triggered either check, so there is no real message to show here.
            </p>
          ) : (
            <p className="mt-4 text-sm text-muted">Triggered by: {triggered.join(", ")}</p>
          )}
        </div>
      </div>
    </section>
  );
}

export function DraftSection() {
  return (
    <section id="draft" aria-labelledby="draft-title" className="scroll-mt-4 border-t border-line">
      <div className="mx-auto max-w-6xl px-4 py-14">
        <div className="max-w-2xl">
          <SectionHeading id="draft-title">Draft a recipe from an existing project</SectionHeading>
          <p className="mt-3 text-muted">
            The <code className={inlineCode}>recipe-from-project</code> skill reads a project&apos;s current
            rules, skills, commands, subagents and MCP servers, drafts a recipe from them, and writes it to your
            rules repo only after you approve the draft. ruly fetches the skill from GitHub at squash time, so
            that squash needs the network.
          </p>
          <p className="mt-3">
            <a href={`${REPO_URL}#drafting-a-recipe-from-a-project`} className={`${textLink} inline-flex min-h-11 items-center`}>
              How to run the recipe-from-project skill
            </a>
          </p>
          <div className="mt-6 rounded-pane border-2 border-ink px-4 py-3">
            <p className="font-semibold">Squash ruly-tools somewhere else</p>
            <p className="mt-1 text-muted">
              Do not squash <code className={inlineCode}>ruly-tools</code> inside the project you want to scan.
              That squash overwrites <code className={inlineCode}>CLAUDE.local.md</code> and empties{" "}
              <code className={inlineCode}>mcpServers</code> in <code className={inlineCode}>.mcp.json</code>,
              which are the files the skill reads.
            </p>
          </div>
        </div>
      </div>
    </section>
  );
}
