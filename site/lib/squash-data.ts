// Typed access to squash-data.json, which scripts/generate-squash-data.rb writes from real
// `ruly squash` runs on bench/fixtures/corpus. The page reads data only through this module.
import raw from "./squash-data.json";

export type FileKind = "rule" | "skill" | "command";

export interface CorpusFile {
  path: string;
  dir: string;
  kind: FileKind;
  /** requires: entries resolved to corpus-relative paths */
  requires: string[];
}

export interface Section {
  source: string;
  /** 1-based, inclusive */
  startLine: number;
  endLine: number;
}

export interface MainOutput {
  path: "CLAUDE.local.md";
  content: string;
  sections: Section[];
}

export interface SourcedOutput {
  path: string;
  content: string;
  source: string;
}

export type Output = MainOutput | SourcedOutput;

export interface RequiredEntry {
  path: string;
  /** the first included file whose requires: pulled this one in */
  by: string;
}

export interface RecipeTokens {
  rulyTotal: number;
  loadAll: number;
  nativeFloor: number;
  reductionVsLoadAllPct: number;
}

export interface Recipe {
  name: string;
  description: string;
  command: string;
  listed: string[];
  required: RequiredEntry[];
  outputs: Output[];
  tokens: RecipeTokens;
}

export interface Medians {
  vsLoadAll: number;
  vsNativeFloor: number;
}

export interface Benchmark {
  encoding: string;
  label: string;
  baselines: { loadAll: number; nativeFloor: number };
  medians: Medians;
  mediansExcludingUnreferenced: Medians;
}

export interface Readme {
  installCommand: string;
  remotesYaml: string;
  overridesYaml: string;
}

export interface AgentFile {
  path: string;
  /** as written, minus the one "Last generated" timestamp line */
  content: string;
}

export interface Subagents {
  recipeYaml: string;
  command: string;
  /** every file the squash created */
  files: string[];
  agents: AgentFile[];
}

export interface TargetRun {
  /** null for the default target */
  flag: string | null;
  command: string;
  files: string[];
  /** the notice line ruly printed for this target, null for the default run */
  notice: string | null;
  /** plugin.json, only on the claude-plugin run */
  manifest?: string;
}

export interface Targets {
  recipe: string;
  runs: TargetRun[];
}

export interface SquashData {
  corpus: { files: CorpusFile[]; unreferenced: string[] };
  recipes: Recipe[];
  subagents: Subagents;
  targets: Targets;
  /** commands whose squash printed an ambiguous-link or duplicate-skill-requires check message */
  checks: { triggered: string[] };
  benchmark: Benchmark;
  readme: Readme;
}

export function isMainOutput(output: Output): output is MainOutput {
  return "sections" in output;
}

const data = raw as SquashData;

export default data;
