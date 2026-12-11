# rubocop:disable Naming/FileName -- npm scripts and the plan name this file in kebab case
# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'open3'
require 'rbconfig'
require 'tmpdir'
require 'yaml'

# Builds site/lib/squash-data.json from real `bin/ruly squash` runs on temp copies of bench/fixtures/corpus.
# The site build runs Node only, so the JSON is committed. Run it with `npm run data` inside site/.
#
# Every squash runs with HOME, RULY_HOME and XDG_CONFIG_HOME inside a temp dir and with git's global and
# system config switched off, so nothing from the developer's machine reaches the output. The serialized
# JSON is scanned before it is written, and the script aborts without writing on any finding.
class SquashDataGenerator
  REPO_ROOT = File.expand_path('../..', __dir__)
  CORPUS_DIR = File.join(REPO_ROOT, 'bench/fixtures/corpus')
  TOKENS_PATH = File.join(REPO_ROOT, 'bench/results/tokens.json')
  README_PATH = File.join(REPO_ROOT, 'README.md')
  OUTPUT_PATH = File.join(REPO_ROOT, 'site/lib/squash-data.json')
  # Same pattern bench/lib/ruly_bench/squash_runner.rb accepts.
  RECIPE_NAME = /\A[\w.-]+\z/
  TMP_PREFIX = 'ruly-site-data'
  OUTPUT_TAIL_LINES = 20
  FRONTMATTER = /\A---\n.*?\n---\n/m
  EM_DASH = [0x2014].pack('U')
  EMOJI = /[\u{1F000}-\u{1FAFF}\u{FE0F}]/
  # Built from reversed halves at runtime so this file never contains the name it guards against.
  CLIENT_NAME = Regexp.new(%w[krow elxa].map(&:reverse).join('[ _.-]?'), Regexp::IGNORECASE)
  SKILL_OUTPUT = %r{\A\.claude/skills/([^/]+)/SKILL\.md\z}
  COMMAND_OUTPUT = %r{\A\.claude/commands/(.+)\z}

  # Raised for any check that fails; the message names the check.
  class Failure < StandardError; end

  def initialize
    @tmp_dirs = []
    @tokens = JSON.parse(File.read(TOKENS_PATH))
    @recipes_config = YAML.safe_load_file(File.join(CORPUS_DIR, 'recipes.yml')).fetch('recipes')
    @git_identity = %w[user.name user.email].map { |key| git_config(key) }
  end

  def run
    json = "#{JSON.pretty_generate(build)}\n"
    scan!(json)
    File.write(OUTPUT_PATH, json)
    puts "Wrote #{OUTPUT_PATH.delete_prefix("#{REPO_ROOT}/")} (#{json.bytesize} bytes)"
  rescue Failure => e
    abort "generate-squash-data: #{e.message}"
  end

  private

  def git_config(key)
    output, status = Open3.capture2('git', 'config', key, chdir: REPO_ROOT)
    status.success? ? output.strip : ''
  end

  def build
    corpus = corpus_files
    recipes = @recipes_config.map { |name, config| recipe_entry(name, config, corpus) }
    {
      benchmark:,
      corpus: {files: corpus, unreferenced: unreferenced(recipes)},
      readme:,
      recipes:
    }
  end

  def corpus_files
    paths = Dir.glob('**/*.md', base: CORPUS_DIR).reject { |path| path == 'CLAUDE.local.md' }.sort
    expected = @tokens.fetch('corpus_stats').fetch('files')
    raise Failure, "corpus has #{paths.size} .md files, tokens.json says #{expected}" unless paths.size == expected

    paths.map { |path| {dir: File.dirname(path), kind: kind_of(path), path:, requires: requires_of(path)} }
  end

  def kind_of(path)
    return 'skill' if path.start_with?('skills/')
    return 'command' if path.start_with?('commands/')

    'rule'
  end

  def requires_of(path)
    match = File.read(File.join(CORPUS_DIR, path))[FRONTMATTER]
    return [] unless match

    front = YAML.safe_load(match.delete_prefix("---\n").delete_suffix("---\n")) || {}
    Array(front['requires']).map { |req| corpus_relative(File.join(File.dirname(path), req)) }
  end

  def corpus_relative(path)
    File.expand_path(path, CORPUS_DIR).delete_prefix("#{CORPUS_DIR}/")
  end

  def recipe_entry(name, config, corpus)
    listed = listed_files(config)
    squash([name]) do |work, created, _log|
      claude = File.read(File.join(work, 'CLAUDE.local.md'))
      sections = sections_for(claude, corpus, name)
      missing = listed.select { |path| kind_of(path) == 'rule' } - sections.map { |section| section[:source] }
      raise Failure, "#{name}: listed rule files without a section: #{missing.join(', ')}" if missing.any?

      {
        command: "ruly squash #{name}",
        description: config.fetch('description'),
        listed:,
        name:,
        outputs: [{content: claude, path: 'CLAUDE.local.md', sections:}] + extra_outputs(work, created, listed, name),
        required: required_entries(sections, listed, corpus, name),
        tokens: recipe_tokens(name)
      }
    end
  end

  def listed_files(config)
    %w[files skills commands].flat_map { |key| Array(config[key]) }.flat_map { |entry| expand_entry(entry) }.uniq
  end

  def expand_entry(entry)
    full = File.join(CORPUS_DIR, entry)
    return [corpus_relative(full)] unless File.directory?(full)

    Dir.glob('**/*.md', base: full).sort.map { |rel| corpus_relative(File.join(full, rel)) }
  end

  # Runs `ruly squash *args` in a fresh temp workspace and yields the workspace, the sorted files the squash
  # created (relative to the workspace, .recipes.yml excluded) and the combined log. The log carries temp
  # paths, so callers may only pull targeted lines out of it.
  def squash(args, extra_recipes = {})
    raise Failure, "invalid recipe name #{args.first.inspect}" unless args.first.to_s.match?(RECIPE_NAME)

    Dir.mktmpdir(TMP_PREFIX) do |tmp|
      @tmp_dirs.push(tmp, File.realpath(tmp))
      home = File.join(tmp, 'home')
      work = File.join(tmp, 'work')
      prepare_workspace(home, work, extra_recipes)
      before = workspace_files(work)
      log = run_ruly(args, home, work)
      yield work, (workspace_files(work) - before).sort, log
    end
  end

  def prepare_workspace(home, work, extra_recipes)
    FileUtils.mkdir_p([home, work])
    Dir.children(CORPUS_DIR).sort.each do |entry|
      next if entry.start_with?('.') || entry == 'CLAUDE.local.md'

      FileUtils.cp_r(File.join(CORPUS_DIR, entry), work)
    end
    target = File.join(work, '.recipes.yml')
    if extra_recipes.empty?
      FileUtils.cp(File.join(work, 'recipes.yml'), target)
    else
      File.write(target, YAML.dump({'recipes' => @recipes_config.merge(extra_recipes)}))
    end
  end

  def workspace_files(work)
    Dir.glob('**/*', File::FNM_DOTMATCH, base: work)
       .select { |rel| File.file?(File.join(work, rel)) }
       .reject { |rel| rel == '.recipes.yml' }
  end

  def run_ruly(args, home, work)
    env = {
      'BUNDLE_GEMFILE' => File.join(REPO_ROOT, 'Gemfile'),
      'GIT_CONFIG_GLOBAL' => File::NULL,
      'GIT_CONFIG_NOSYSTEM' => '1',
      'HOME' => home,
      'RULY_HOME' => work,
      'XDG_CONFIG_HOME' => File.join(home, '.config')
    }
    argv = [RbConfig.ruby, '-rbundler/setup', File.join(REPO_ROOT, 'bin/ruly'), 'squash', *args]
    output, status = Open3.capture2e(env, *argv, chdir: work)
    return output if status.success?

    tail = output.lines.last(OUTPUT_TAIL_LINES).join
    raise Failure, "ruly squash #{args.join(' ')} failed (exit #{status.exitstatus}):\n#{tail}"
  end

  # Maps every rule file body to its place in CLAUDE.local.md. Fails unless the bodies cover the whole file
  # with only whitespace between them, so each section's source label is exact.
  def sections_for(content, corpus, name)
    matches = corpus.select { |file| file[:kind] == 'rule' }
                    .filter_map { |file| match_for(content, file[:path], name) }
                    .sort_by(&:first)
    raise Failure, "#{name}: no rule file found in CLAUDE.local.md" if matches.empty?

    check_coverage!(content, matches, name)
    to_sections(content, matches)
  end

  def match_for(content, path, name)
    body = body_of(path)
    start = content.index(body)
    return unless start
    raise Failure, "#{name}: body of #{path} occurs more than once" if content.index(body, start + 1)

    [start, start + body.length, path]
  end

  def body_of(path)
    File.read(File.join(CORPUS_DIR, path)).sub(FRONTMATTER, '').strip
  end

  def check_coverage!(content, matches, name)
    cursor = 0
    matches.each do |start, finish, path|
      raise Failure, "#{name}: #{path} overlaps the previous section" if start < cursor
      raise Failure, "#{name}: text outside any rule file before #{path}" unless content[cursor...start].strip.empty?

      cursor = finish
    end
    raise Failure, "#{name}: text outside any rule file at the end" unless content[cursor..].strip.empty?
  end

  def to_sections(content, matches)
    total = content.delete_suffix("\n").split("\n", -1).length
    starts = matches.map { |start, _, _| content[0...start].count("\n") + 1 }
    starts[0] = 1
    matches.each_with_index.map do |(_, _, path), index|
      last = index + 1 < matches.size ? starts[index + 1] - 1 : total
      {endLine: last, source: path, startLine: starts[index]}
    end
  end

  def extra_outputs(work, created, listed, name)
    outputs = created.filter_map do |rel|
      source = output_source(rel)
      next unless source
      raise Failure, "#{name}: #{rel} maps to #{source}, which the recipe does not list" unless listed.include?(source)

      {content: File.read(File.join(work, rel)), path: rel, source:}
    end
    expected = listed.reject { |path| kind_of(path) == 'rule' }
    missing = expected - outputs.map { |output| output[:source] }
    raise Failure, "#{name}: listed skills or commands with no output: #{missing.join(', ')}" if missing.any?

    outputs.sort_by { |output| [output[:path].start_with?('.claude/skills/') ? 0 : 1, output[:path]] }
  end

  def output_source(rel)
    if (skill = rel[SKILL_OUTPUT, 1])
      "skills/#{skill}.md"
    elsif (command = rel[COMMAND_OUTPUT, 1])
      "commands/#{command}"
    end
  end

  def required_entries(sections, listed, corpus, name)
    by_path = corpus.to_h { |file| [file[:path], file] }
    sources = sections.map { |section| section[:source] }
    (sources - listed).map do |path|
      by = sources.find { |source| by_path.fetch(source)[:requires].include?(path) }
      raise Failure, "#{name}: #{path} is in the output but nothing listed requires it" unless by

      {by:, path:}
    end
  end

  def recipe_tokens(name)
    entry = @tokens.fetch('recipes').find { |recipe| recipe['name'] == name }
    raise Failure, "tokens.json has no entry for recipe #{name}" unless entry

    {
      loadAll: entry.fetch('load_all'),
      nativeFloor: entry.fetch('native_floor'),
      reductionVsLoadAllPct: entry.fetch('reduction_vs_load_all_pct'),
      rulyTotal: entry.fetch('ruly_total')
    }
  end

  def benchmark
    excluding = @tokens.fetch('excluding_unreferenced').fetch('summary')
    {
      baselines: {
        loadAll: @tokens.fetch('baselines').fetch('load_all'),
        nativeFloor: @tokens.fetch('baselines').fetch('native_floor')
      },
      encoding: @tokens.fetch('encoding'),
      label: @tokens.fetch('label'),
      medians: medians(@tokens.fetch('summary')),
      mediansExcludingUnreferenced: medians(excluding)
    }
  end

  def medians(summary)
    {
      vsLoadAll: summary.fetch('reduction_vs_load_all_pct').fetch('median'),
      vsNativeFloor: summary.fetch('reduction_vs_native_floor_pct').fetch('median')
    }
  end

  def unreferenced(recipes)
    files = @tokens.fetch('excluding_unreferenced').fetch('files')
    included = recipes.flat_map { |recipe| recipe[:listed] + recipe[:required].map { |entry| entry[:path] } }
    overlap = files & included
    raise Failure, "unreferenced files included by a recipe: #{overlap.join(', ')}" if overlap.any?

    files
  end

  def readme
    lines = File.readlines(README_PATH, chomp: true)
    {
      installCommand: install_command(lines),
      overridesYaml: yaml_after(lines, '**Per-machine tweaks with `overrides:`**'),
      remotesYaml: yaml_after(lines, '**2. Declare it as a remote**')
    }
  end

  def install_command(lines)
    heading = lines.index('### One-Line Installation')
    command = heading && lines[heading..].find { |line| line.start_with?('curl -fsSL ') }
    raise Failure, 'README.md: install command under "### One-Line Installation" not found' unless command

    command
  end

  def yaml_after(lines, marker)
    start = lines.index { |line| line.start_with?(marker) }
    open = start && lines[start..].index('```yaml')
    raise Failure, "README.md: yaml block after #{marker.inspect} not found" unless open

    body = lines[(start + open + 1)..]
    close = body.index('```')
    raise Failure, "README.md: yaml block after #{marker.inspect} is not closed" unless close

    "#{body.first(close).join("\n")}\n"
  end

  def scan!(json)
    lowered = json.downcase
    failures = forbidden_patterns.filter_map { |label, pattern| label if json.match?(pattern) }
    failures += forbidden_strings.filter_map { |label, value| label if lowered.include?(value.downcase) }
    raise Failure, "output not written, it contains: #{failures.join(', ')}" if failures.any?
  end

  def forbidden_patterns
    [['the forbidden client name', CLIENT_NAME], ['U+2014', EM_DASH], ['emoji', EMOJI]]
  end

  def forbidden_strings
    pairs = [['the home directory', Dir.home], ['the temp dir prefix', File.join(Dir.tmpdir, TMP_PREFIX)]]
    pairs += @tmp_dirs.uniq.map { |dir| ['a temp dir path', dir] }
    pairs += [['git user.name', @git_identity[0]], ['git user.email', @git_identity[1]]]
    pairs.reject { |_, value| value.to_s.empty? }
  end
end

SquashDataGenerator.new.run if $PROGRAM_NAME == __FILE__
# rubocop:enable Naming/FileName
