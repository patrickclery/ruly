import Benchmark from "@/components/Benchmark";
import CopyLine from "@/components/CopyLine";
import { ChecksSection, DraftSection, SubagentsSection, SyncSection, TargetsSection } from "@/components/FeatureSections";
import SquashView from "@/components/SquashView";
import ThemeToggle from "@/components/ThemeToggle";
import data from "@/lib/squash-data";

const REPO_URL = "https://github.com/patrickclery/ruly";

const NAV = [
  { href: "#squash", label: "The squash" },
  { href: "#subagents", label: "Subagents" },
  { href: "#targets", label: "Targets" },
  { href: "#benchmark", label: "Benchmark" },
  { href: "#install", label: "Install" },
];

const navLink =
  "inline-flex min-h-11 items-center rounded-control px-2 text-sm underline-offset-4 hover:underline active:bg-press sm:min-h-9";

export default function Home() {
  return (
    <>
      <a
        href="#main"
        className="sr-only rounded-control bg-ink px-3 py-2 text-page focus:not-sr-only focus:absolute focus:top-2 focus:left-2 focus:z-10 focus:inline-flex focus:min-h-11 focus:items-center focus:px-3"
      >
        Skip to content
      </a>

      <header className="border-b border-line">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center gap-x-4 px-4 py-2">
          <span className="font-mono text-lg font-semibold">ruly</span>
          <nav aria-label="Sections" className="order-last w-full sm:order-none sm:w-auto">
            <ul className="-ml-2 flex flex-wrap gap-x-1">
              {NAV.map((item) => (
                <li key={item.href}>
                  <a href={item.href} className={navLink}>
                    {item.label}
                  </a>
                </li>
              ))}
            </ul>
          </nav>
          <div className="ml-auto flex items-center gap-2">
            <a href={REPO_URL} className={navLink}>
              GitHub
            </a>
            <ThemeToggle />
          </div>
        </div>
      </header>

      <main id="main">
        <section aria-labelledby="hero-title" className="mx-auto max-w-6xl px-4 pt-10 pb-8 lg:pt-14">
          <h1
            id="hero-title"
            className="max-w-3xl text-3xl leading-tight font-semibold tracking-tight sm:text-4xl lg:text-[2.75rem]"
          >
            Compose the rules each task needs from one shared rules repo.
          </h1>
          <p className="mt-4 max-w-2xl text-lg leading-relaxed text-muted">
            A recipe names the rule files, skills and commands for one task, and{" "}
            <code className="font-mono text-ink">ruly squash</code> compiles them into the files your coding agent
            reads.
          </p>
          <div className="mt-6 flex flex-wrap gap-3">
            <a
              href="#install"
              className="inline-flex min-h-11 items-center rounded-control bg-ink px-4 font-semibold text-page hover:bg-muted active:underline"
            >
              Install ruly
            </a>
            <a
              href={REPO_URL}
              className="inline-flex min-h-11 items-center rounded-control border border-control px-4 font-semibold hover:bg-hover active:bg-press"
            >
              Read the source on GitHub
            </a>
          </div>
        </section>

        <section id="squash" aria-labelledby="squash-title" className="mx-auto max-w-6xl scroll-mt-4 px-4 pb-16">
          <h2 id="squash-title" className="text-2xl font-semibold tracking-tight">
            What a squash writes
          </h2>
          <p className="mt-2 max-w-3xl text-muted">
            The {data.corpus.files.length} files below are the benchmark fixture in the ruly repo. Pick one of its
            five recipes to see the output a real <code className="font-mono text-ink">ruly squash</code> wrote for
            it, each section labeled with the file it came from.
          </p>
          <div className="mt-6">
            <SquashView recipes={data.recipes} corpus={data.corpus.files} />
          </div>
        </section>

        <SubagentsSection subagents={data.subagents} />
        <TargetsSection targets={data.targets} />
        <SyncSection readme={data.readme} />
        <ChecksSection triggered={data.checks.triggered} />
        <Benchmark benchmark={data.benchmark} recipes={data.recipes} unreferenced={data.corpus.unreferenced} />
        <DraftSection />

        <section id="install" aria-labelledby="install-title" className="border-t border-line bg-pane">
          <div className="mx-auto grid max-w-6xl gap-6 px-4 py-14 lg:grid-cols-[minmax(0,20rem)_1fr]">
            <div>
              <h2 id="install-title" className="text-2xl font-semibold tracking-tight">
                Install
              </h2>
              <p className="mt-2 text-muted">
                Needs Ruby 3.3 or later with Bundler, and the <code className="font-mono text-ink">gh</code> CLI
                for recipes that pull files from GitHub.
              </p>
            </div>
            <div className="min-w-0">
              <CopyLine text={data.readme.installCommand} label="install command" />
              <p className="mt-2 text-sm text-muted">
                The script installs ruly to <code className="font-mono text-ink">~/ruly</code>, puts the{" "}
                <code className="font-mono text-ink">ruly</code> command on your PATH and creates{" "}
                <code className="font-mono text-ink">~/.config/ruly/recipes.yml</code>.
              </p>
            </div>
          </div>
        </section>
      </main>

      <footer className="border-t border-line">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center gap-x-4 gap-y-1 px-4 py-4 text-sm">
          <span className="font-mono font-semibold">ruly</span>
          <a href={REPO_URL} className={navLink}>
            GitHub
          </a>
          <a href="https://rubygems.org/gems/ruly" className={navLink}>
            RubyGems
          </a>
          <a href={`${REPO_URL}/blob/main/LICENSE.txt`} className={navLink}>
            MIT license
          </a>
        </div>
      </footer>
    </>
  );
}
