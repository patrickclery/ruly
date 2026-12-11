# ruly site

The landing page for ruly, published to GitHub Pages at `/ruly`. It is a Next.js static export: the
page shows the files in `bench/fixtures/corpus` and the real output of squashing each of the
fixture's recipes.

## Develop

```bash
npm ci
npm run dev     # http://localhost:3000/ruly
npm run build   # static export to out/
npm run lint
```

## Data

Everything the page shows as ruly input or output comes from `lib/squash-data.json`. Regenerate it
with:

```bash
npm run data
```

That runs `scripts/generate-squash-data.rb`, which copies `bench/fixtures/corpus` to a temp
directory, runs the real `bin/ruly squash` for each recipe (plus the `-a agents` and
`-a claude-plugin` targets and an extra `lead` recipe with subagents), and writes the JSON. It needs
Ruby 3.3 or later and `bundle install` at the repo root. Token numbers are copied from
`bench/results/tokens.json` and config blocks from the root `README.md`; nothing is typed by hand.

The script refuses to write the JSON if it finds a temp path, your home directory, your git name or
email, an em dash or an emoji in it. Running it twice gives a byte-identical file.

When the token numbers should change, refresh them first from the repo root:

```bash
bundle exec ruby bench/tokens.rb
```

then run `npm run data` again.

The JSON is committed because the Pages workflow runs Node only, with no Ruby.

## Deploy

`.github/workflows/deploy-site.yml` builds and deploys on every push to `main` that touches `site/`.
Check the page locally before pushing.
