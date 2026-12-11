"use client";

import { useEffect, useRef, useState } from "react";
import CopyLine from "@/components/CopyLine";
import Tabs, { panelId, tabId } from "@/components/Tabs";
import { isMainOutput, type CorpusFile, type Output, type Recipe } from "@/lib/squash-data";

interface SquashViewProps {
  recipes: Recipe[];
  corpus: CorpusFile[];
}

const MAIN_OUTPUT = "CLAUDE.local.md";
const numbers = new Intl.NumberFormat("en-US");

function CheckGlyph() {
  return (
    <svg viewBox="0 0 16 16" width="14" height="14" aria-hidden="true" className="shrink-0">
      <path d="M3 8.5l3.2 3.2L13 4.5" fill="none" stroke="currentColor" strokeWidth="2.2" />
    </svg>
  );
}

function baseName(path: string): string {
  return path.slice(path.lastIndexOf("/") + 1);
}

function prefersReducedMotion(): boolean {
  return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
}

export default function SquashView({ recipes, corpus }: SquashViewProps) {
  const [recipeName, setRecipeName] = useState(recipes[0].name);
  const [outputPath, setOutputPath] = useState(MAIN_OUTPUT);
  const [marked, setMarked] = useState<string | null>(null);
  const [revealRequest, setRevealRequest] = useState(0);
  const [treeOpen, setTreeOpen] = useState(false);
  const outputRef = useRef<HTMLDivElement>(null);

  const recipe = recipes.find((r) => r.name === recipeName) ?? recipes[0];
  const output: Output = recipe.outputs.find((o) => o.path === outputPath) ?? recipe.outputs[0];
  const requiredBy = new Map(recipe.required.map((entry) => [entry.path, entry.by]));
  const included = new Set([...recipe.listed, ...requiredBy.keys()]);
  const dirs = [...new Set(corpus.map((file) => file.dir))].sort();

  useEffect(() => {
    if (!revealRequest || !marked) return;
    const container = outputRef.current;
    const target = container?.querySelector<HTMLElement>(`[data-source="${CSS.escape(marked)}"]`);
    if (!container || !target) return;
    const behavior = prefersReducedMotion() ? "auto" : "smooth";
    container.scrollTo({ top: target.offsetTop, behavior });
    target.focus({ preventScroll: true });
    // Stacked panes (mobile): bring the output pane on screen if it is not.
    const rect = container.getBoundingClientRect();
    if (rect.bottom < 0 || rect.top > window.innerHeight) container.scrollIntoView({ block: "start", behavior });
  }, [revealRequest, marked]);

  function selectRecipe(name: string) {
    setRecipeName(name);
    setOutputPath(MAIN_OUTPUT);
    setMarked(null);
  }

  function selectOutput(path: string) {
    setOutputPath(path);
    setMarked(null);
    outputRef.current?.scrollTo({ top: 0 });
  }

  function reveal(file: CorpusFile) {
    const target = file.kind === "rule" ? MAIN_OUTPUT : recipe.outputs.find((o) => !isMainOutput(o) && o.source === file.path)?.path;
    if (!target) return;
    setOutputPath(target);
    setMarked(file.path);
    setRevealRequest((n) => n + 1);
  }

  const extraOutputs = recipe.outputs.length - 1;

  return (
    <div>
      <Tabs
        label="Recipe"
        idPrefix="recipe"
        items={recipes.map((r) => ({
          id: r.name,
          content: (
            <>
              <span
                className={`block font-mono text-[15px] ${r.name === recipe.name ? "font-semibold underline decoration-2 underline-offset-4" : ""}`}
              >
                {r.name}
              </span>
              <span className="mt-1 block text-sm leading-snug text-muted">{r.description}</span>
            </>
          ),
        }))}
        selected={recipe.name}
        onSelect={selectRecipe}
        className="grid grid-cols-1 gap-2 sm:grid-cols-2 lg:grid-cols-5"
        tabClassName="min-h-11 rounded-control border border-line px-3 py-2.5 text-left hover:border-control hover:bg-hover active:bg-press aria-selected:border-ink aria-selected:bg-pane"
      />

      <div role="tabpanel" id={panelId("recipe")} aria-labelledby={tabId("recipe", recipe.name)} className="mt-5">
        <div className="grid gap-x-6 gap-y-2 lg:grid-cols-[minmax(0,26rem)_1fr] lg:items-start">
          <CopyLine text={recipe.command} label="squash command" />
          <p className="text-sm leading-6 text-muted">
            <span className="font-semibold text-ink">{numbers.format(recipe.tokens.rulyTotal)}</span> tokens of
            output (CLAUDE.local.md plus skill and command descriptions) against{" "}
            <span className="font-semibold text-ink">{numbers.format(recipe.tokens.loadAll)}</span> to load every
            rule in the fixture. Counted with cl100k_base on the synthetic bench fixture, not a real rules repo.
          </p>
        </div>

        <div className="mt-4 grid gap-4 lg:grid-cols-[19rem_minmax(0,1fr)] lg:items-start">
          {/* Input: the fixture tree */}
          <div className="rounded-pane border border-line bg-pane">
            <div className="border-b border-line px-4 py-3">
              <h3 className="font-semibold">Input</h3>
              <p className="mt-0.5 text-sm text-muted">
                <span className="font-mono">bench/fixtures/corpus/</span>. Highlighted files are in this recipe;
                select one to find it in the output.
              </p>
              <button
                type="button"
                aria-expanded={treeOpen}
                aria-controls="squash-tree"
                onClick={() => setTreeOpen((open) => !open)}
                className="mt-3 min-h-11 w-full rounded-control border border-control px-3 text-left text-sm font-semibold hover:bg-hover active:bg-press lg:hidden"
              >
                {treeOpen ? "Hide the fixture files" : `Show the ${corpus.length} fixture files (${included.size} in ${recipe.name})`}
              </button>
            </div>
            <ul id="squash-tree" className={`${treeOpen ? "block" : "hidden"} space-y-3 px-2 py-3 lg:block`}>
              {dirs.map((dir) => (
                <li key={dir}>
                  <p className="px-2 font-mono text-xs text-muted">{dir}/</p>
                  <ul className="mt-1 space-y-0.5">
                    {corpus
                      .filter((file) => file.dir === dir)
                      .map((file) => {
                        if (!included.has(file.path)) {
                          return (
                            <li key={file.path} className="marker-change flex gap-2 px-2 py-1 font-mono text-[13px] leading-5 text-dimmed">
                              <span className="w-3.5 shrink-0" aria-hidden="true" />
                              <span className="min-w-0 break-all">
                                <span aria-hidden="true">{baseName(file.path)}</span>
                                <span className="sr-only">{file.path}</span>
                                <span className="sr-only"> (not included)</span>
                              </span>
                            </li>
                          );
                        }
                        const by = requiredBy.get(file.path);
                        return (
                          <li key={file.path}>
                            <button
                              type="button"
                              onClick={() => reveal(file)}
                              className={`marker-change flex min-h-11 w-full items-center gap-2 rounded-control bg-marker px-2 py-1 text-left font-mono text-[13px] leading-5 font-semibold text-on-marker hover:underline active:decoration-2 lg:min-h-0 ${marked === file.path ? "outline-2 -outline-offset-2 outline-on-marker" : ""}`}
                            >
                              <CheckGlyph />
                              <span className="min-w-0 break-all">
                                <span aria-hidden="true">{baseName(file.path)}</span>
                                <span className="sr-only">{file.path}</span>
                                <span className="sr-only"> (included)</span>
                                {by && <span className="block font-sans text-xs font-normal">pulled in by {by}</span>}
                              </span>
                            </button>
                          </li>
                        );
                      })}
                  </ul>
                </li>
              ))}
            </ul>
          </div>

          {/* Output: the files the squash wrote */}
          <div className="min-w-0 rounded-pane border border-line bg-pane lg:sticky lg:top-4">
            <div className="border-b border-line px-4 pt-3">
              <h3 className="font-semibold">Output</h3>
              <Tabs
                label={`Files written by ${recipe.command}`}
                idPrefix="output"
                items={recipe.outputs.map((o) => ({ id: o.path, content: o.path }))}
                selected={output.path}
                onSelect={selectOutput}
                className="mt-2 flex flex-wrap gap-x-1"
                tabClassName="-mb-px min-h-11 border-b-2 border-transparent px-2 font-mono text-[13px] text-muted hover:text-ink hover:border-control active:bg-press aria-selected:border-ink aria-selected:font-semibold aria-selected:text-ink lg:min-h-9"
              />
            </div>
            {extraOutputs === 0 && (
              <p className="border-b border-line px-4 py-2 text-sm text-muted">
                This recipe lists no skills or commands, so the squash writes no skill or command files.
              </p>
            )}
            <div
              key={recipe.name}
              ref={outputRef}
              role="tabpanel"
              id={panelId("output")}
              aria-labelledby={tabId("output", output.path)}
              tabIndex={0}
              className="output-in relative h-[70vh] overflow-y-auto lg:h-[min(40rem,calc(100vh-9rem))]"
            >
              {isMainOutput(output) ? (
                <MainOutputView content={output.content} sections={output.sections} marked={marked} />
              ) : (
                <SourcedOutputView output={output} marked={marked} />
              )}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

function SourceLabel({ source, detail, marked }: { source: string; detail?: string; marked: boolean }) {
  return (
    <p
      className={`sticky top-0 flex flex-wrap items-baseline gap-x-3 border-y border-line px-4 py-1.5 text-xs ${marked ? "bg-marker text-on-marker" : "bg-page text-muted"}`}
    >
      <span className={`font-mono ${marked ? "font-semibold" : ""}`}>{source}</span>
      {detail && <span>{detail}</span>}
    </p>
  );
}

function MainOutputView({
  content,
  sections,
  marked,
}: {
  content: string;
  sections: { source: string; startLine: number; endLine: number }[];
  marked: string | null;
}) {
  const lines = content.replace(/\n$/, "").split("\n");
  return (
    <>
      {sections.map((section) => (
        <div
          key={section.source}
          data-source={section.source}
          tabIndex={-1}
          aria-label={`Section from ${section.source}`}
          className="focus-visible:outline-offset-[-2px]"
        >
          <SourceLabel
            source={section.source}
            detail={`lines ${section.startLine}-${section.endLine}`}
            marked={marked === section.source}
          />
          <pre className="px-4 py-3 font-mono text-[13px] leading-5 break-words whitespace-pre-wrap">
            {lines.slice(section.startLine - 1, section.endLine).join("\n")}
          </pre>
        </div>
      ))}
    </>
  );
}

function SourcedOutputView({ output, marked }: { output: { path: string; content: string; source: string }; marked: string | null }) {
  return (
    <div data-source={output.source} tabIndex={-1} aria-label={`${output.path}, from ${output.source}`}>
      <SourceLabel source={output.source} detail="source file" marked={marked === output.source} />
      <pre className="px-4 py-3 font-mono text-[13px] leading-5 break-words whitespace-pre-wrap">{output.content}</pre>
    </div>
  );
}
