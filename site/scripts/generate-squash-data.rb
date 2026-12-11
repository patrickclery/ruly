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
  AGENT_OUTPUT = %r{\A\.claude/agents/[^/]+\.md\z}
  LAST_GENERATED = /^\*Last generated: [^*\n]+\*\n/
  PLUGIN_MANIFEST = 'ruly-plugin-bug/.claude-plugin/plugin.json'
  # Headers the post-squash checks print (lib/ruly/checks/).
  CHECK_HEADERS = ['Ambiguous markdown link references detected', 'Skill requires optimization suggestion'].freeze
  TARGET_NOTICES = ['skips Claude-only parts', 'cannot carry always-on instructions'].freeze
  TARGET_RECIPE = 'bug'
  # The fixture recipes have no subagents, so this one exists only in the temp workspace's .recipes.yml.
  LEAD_RECIPE = {
    'lead' => {
      'description' => 'Coordinating a bug fix with an investigator and a reviewer subagent',
      'files' => ['core/principles.md'],
      'model' => 'sonnet',
      'subagents' => [
        [%w[name bug_investigator], %w[recipe bug], %w[model haiku]].to_h,
        [%w[name reviewer], %w[recipe pr-review]].to_h
      ]
    }
  }.freeze

  # Raised for any check that fails; the message names the check.
  class Failure < StandardError; end

  def initialize
    # Squash output and README.md are UTF-8 whatever the shell locale says.
    Encoding.default_external = Encoding::UTF_8
    @tmp_dirs = []
    @runs = {}
    @check_hits = []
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
    subagents = subagents_entry
    targets = targets_entry
    {
      benchmark:,
      checks: {triggered: @check_hits.uniq},
      corpus: {files: corpus, unreferenced: unreferenced(recipes)},
      readme:,
      recipes:,
      subagents:,
      targets:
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
      command = "ruly squash #{args.join(' ')}"
      @check_hits << command if CHECK_HEADERS.any? { |header| log.include?(header) }
      created = (workspace_files(work) - before).sort
      @runs[command] = created
      yield work, created, log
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
    output = output.force_encoding(Encoding::UTF_8)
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

  def subagents_entry
    squash(['lead'], LEAD_RECIPE) do |work, created, _log|
      agents = created.grep(AGENT_OUTPUT).map { |rel| {content: agent_content(work, rel), path: rel} }
      check_model_fallback!(agents)
      {
        agents:,
        command: 'ruly squash lead',
        files: created,
        recipeYaml: YAML.dump({'recipes' => LEAD_RECIPE}).delete_prefix("---\n")
      }
    end
  end

  # Agent files end with a "Last generated" timestamp that changes on every run; that one line is dropped so
  # the JSON stays byte-identical across runs (the page says so). Everything else is stored as written.
  def agent_content(work, rel)
    content = File.read(File.join(work, rel))
    stamps = content.scan(LAST_GENERATED).size
    raise Failure, "lead: #{rel} has #{stamps} Last generated lines, expected 1" unless stamps == 1

    content.sub(LAST_GENERATED, '')
  end

  # The real evidence for the fallback: bug_investigator sets its own model, reviewer inherits the recipe's.
  def check_model_fallback!(agents)
    expected = {'.claude/agents/bug_investigator.md' => 'haiku', '.claude/agents/reviewer.md' => 'sonnet'}
    expected.each do |path, model|
      agent = agents.find { |entry| entry[:path] == path }
      raise Failure, "lead: #{path} not written" unless agent
      raise Failure, "lead: #{path} lacks model: #{model}" unless agent[:content].include?("model: #{model}")
    end
  end

  def targets_entry
    default = "ruly squash #{TARGET_RECIPE}"
    runs = [{command: default, files: @runs.fetch(default), flag: nil, notice: nil}]
    runs << target_run(%w[-a agents])
    runs << target_run(%w[-a claude-plugin])
    {recipe: TARGET_RECIPE, runs:}
  end

  def target_run(flag_args)
    args = [TARGET_RECIPE, *flag_args]
    squash(args) do |work, created, log|
      run = {
        command: "ruly squash #{args.join(' ')}",
        files: created,
        flag: flag_args.join(' '),
        notice: notice(log, args)
      }
      next run unless flag_args.last == 'claude-plugin'

      manifest = File.read(File.join(work, PLUGIN_MANIFEST))
      raise Failure, "#{run[:command]}: plugin.json carries an author key" if manifest.include?('"author"')

      run.merge(manifest:)
    end
  end

  # The notice line with its leading symbol and spaces removed; the rest of the log is never stored.
  def notice(log, args)
    line = log.lines.find { |entry| TARGET_NOTICES.any? { |text| entry.include?(text) } }
    raise Failure, "ruly squash #{args.join(' ')}: no target notice in the output" unless line

    line.sub(/\A[^\x21-\x7E]+/, '').strip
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
