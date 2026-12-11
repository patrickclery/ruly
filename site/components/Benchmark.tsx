import type { Benchmark as BenchmarkData, Recipe } from "@/lib/squash-data";

const numbers = new Intl.NumberFormat("en-US");

function pct(value: number): string {
  return `${value.toFixed(1)}%`;
}

export default function Benchmark({
  benchmark,
  recipes,
  unreferenced,
}: {
  benchmark: BenchmarkData;
  recipes: Recipe[];
  unreferenced: string[];
}) {
  const unreferencedList = unreferenced.map((path, i) => (
    <span key={path}>
      {i > 0 && (i === unreferenced.length - 1 ? " and " : ", ")}
      <code className="font-mono text-[0.92em] text-ink">{path}</code>
    </span>
  ));

  return (
    <section id="benchmark" aria-labelledby="benchmark-title" className="scroll-mt-4 border-t border-line bg-pane">
      <div className="mx-auto max-w-6xl px-4 py-14">
        <h2 id="benchmark-title" className="text-2xl font-semibold tracking-tight">
          Tokens per recipe on the fixture
        </h2>

        <div className="mt-6 grid gap-x-10 gap-y-4 sm:grid-cols-2 lg:max-w-3xl">
          <p>
            <span className="block text-4xl font-semibold tracking-tight">{pct(benchmark.medians.vsLoadAll)}</span>
            <span className="mt-1 block text-muted">median reduction against loading every rule</span>
          </p>
          <p>
            <span className="block text-4xl font-semibold tracking-tight">{pct(benchmark.medians.vsNativeFloor)}</span>
            <span className="mt-1 block text-muted">
              median reduction against a native layout&apos;s always-loaded set
            </span>
          </p>
        </div>

        <figure className="mt-10">
          <figcaption className="text-sm text-muted">
            Each track is the {numbers.format(benchmark.baselines.loadAll)} tokens it takes to load every rule; the
            filled part is what the recipe&apos;s squash produces.
          </figcaption>
          <ul className="mt-4 space-y-4">
            {recipes.map((recipe) => {
              const { rulyTotal, loadAll, reductionVsLoadAllPct } = recipe.tokens;
              return (
                <li key={recipe.name} className="grid gap-x-4 gap-y-1 md:grid-cols-[9rem_minmax(0,1fr)_17rem] md:items-center">
                  <span className="font-mono text-sm">{recipe.name}</span>
                  <span
                    aria-hidden="true"
                    className="block h-4 overflow-hidden rounded-control border border-control bg-track"
                  >
                    <span className="block h-full bg-bar" style={{ width: `${(rulyTotal / loadAll) * 100}%` }} />
                  </span>
                  <span className="text-sm text-muted">
                    <span className="font-semibold text-ink">{numbers.format(rulyTotal)}</span> of{" "}
                    <span>{numbers.format(loadAll)}</span> tokens, <span>{pct(reductionVsLoadAllPct)}</span> smaller
                  </span>
                </li>
              );
            })}
          </ul>
        </figure>

        <div className="mt-10 max-w-3xl space-y-3 text-muted">
          <p>
            Three fixture rules are in no recipe: {unreferencedList}. Without them the medians are{" "}
            <span className="text-ink">{pct(benchmark.mediansExcludingUnreferenced.vsLoadAll)}</span> and{" "}
            <span className="text-ink">{pct(benchmark.mediansExcludingUnreferenced.vsNativeFloor)}</span>.
          </p>
          <p>
            The corpus is a synthetic fixture in the ruly repo, not a real rules repo, and every count uses{" "}
            <code className="font-mono text-[0.92em] text-ink">{benchmark.encoding}</code>. The ruly figure is the
            squashed output plus its skill and command descriptions.{" "}
            <a
              href="https://github.com/patrickclery/ruly/blob/main/docs/benchmarks.md"
              className="underline underline-offset-4 hover:decoration-2 active:bg-press"
            >
              How the benchmark is measured
            </a>
          </p>
        </div>
      </div>
    </section>
  );
}
