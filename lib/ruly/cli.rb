# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'shellwords'
require 'thor'
require 'yaml'
require_relative 'version'
require_relative 'operations'
require_relative 'services'

module Ruly
  # Command Line Interface for Ruly gem
  class CLI < Thor
    MERGE_SKIP_KEYS = %w[files sources skills commands scripts].freeze
    # Agent names whose dedicated output ruly 0.2.0 dropped; they now get plain markdown.
    REMOVED_AGENTS = %w[sgpt shell_gpt].freeze
    # Per-command help flags rewritten to `help <command>` by CLI.start.
    HELP_FLAGS = %w[-h --help].freeze

    check_unknown_options!

    def self.exit_on_failure?
      true
    end

    # Thor maps only a leading -h/--help to `help`, so under check_unknown_options!
    # `ruly squash --help` would fail with "Unknown switches". Rewrite it to `ruly help squash`.
    def self.start(given_args = ARGV, config = {})
      args = given_args.dup
      flags = args.take_while { |arg| arg != '--' }
      args = ['help', args.first] if flags.size >= 2 && !args.first.start_with?('-') && flags.intersect?(HELP_FLAGS)
      super(args, config)
    end

    desc 'squash [RECIPE]', 'Combine all markdown files into one CLAUDE.local.md (recipe optional)'
    option :output_file, aliases: '-o', default: 'CLAUDE.local.md',
                         desc: 'Output file path (AGENTS.md when -a agents; plugin dir when -a claude-plugin)',
                         type: :string
    option :agent, aliases: '-a', default: 'claude', desc: 'Target agent (claude, cursor, agents, claude-plugin)',
                   type: :string
    option :clean, aliases: '-c', default: false, desc: 'Clean existing files before squashing', type: :boolean
    option :deepclean, default: false, desc: 'Deep clean all Claude artifacts before squashing', type: :boolean
    option :dry_run, aliases: '-d', default: false, type: :boolean
    option :git_ignore, aliases: '-i', default: false, desc: 'Add generated files to .gitignore', type: :boolean
    option :git_exclude, aliases: '-I', default: false, type: :boolean
    option :toc, aliases: '-t', default: false, type: :boolean
    option :essential, aliases: '-e', default: false, type: :boolean
    option :front_matter, default: false, type: :boolean
    option :home_override, default: false, type: :boolean
    option :verbose, aliases: '-v', default: false, type: :boolean
    option :strict, default: false,
                    desc: 'Also fail if a transitive (requires:) source is missing', type: :boolean
    option :sync, default: false,
                  desc: 'Mirror remote recipes and their rule files into ~/.config/ruly/remotes/ first', type: :boolean
    def squash(recipe_name = nil) # rubocop:disable Metrics/MethodLength
      guard_home_directory!
      Services::SourceProcessor.reset_failed_sources!
      agent = normalize_agent(options[:agent])

      sources, recipe_config = load_sources(recipe_name)
      requested = Services::AgentsMd.output_file(options[:output_file], agent)
      output_file = if recipe_name
                      Services::SquashHelpers.determine_output_file(recipe_name, recipe_config,
                                                                    {output_file: requested})
                    else
                      requested
                    end
      output_file = guard_output!(output_file, agent, recipe_name, recipe_config)
      # Clean only after the guard, so a refused squash deletes nothing.
      invoke_clean_if_requested(recipe_name)
      script_files = Services::ScriptManager.collect_scripts_from_sources(sources,
                                                                          find_rule_file: method(:find_rule_file))
      script_mappings = Services::ScriptManager.build_script_mappings(script_files)
      Services::ShellCommandChecker.check_and_warn(sources, find_rule_file: method(:find_rule_file))

      prepare_output(output_file, agent) unless options[:dry_run]
      sources = filter_essential(sources) if options[:essential] && !options[:dry_run]
      plugin = agent == Services::ClaudePlugin::AGENT
      local_sources, command_files, bin_files, skill_files = process_squash_sources(sources, agent)
      validate_squash_dispatches(local_sources, recipe_config, recipe_name)
      announce_agents_md_skips(recipe_config, command_files, local_sources) if agent == Services::AgentsMd::AGENT
      Services::ClaudePlugin.notices(recipe_name, recipe_config).each { |line| puts line } if plugin

      if options[:dry_run]
        Services::Display.squash_dry_run(local_sources, command_files, bin_files, skill_files, script_files,
                                         output_file, agent, recipe_name, recipe_config, options)
        report_source_failures!
        return
      end

      if agent == Services::AgentsMd::AGENT
        write_agents_md(output_file, local_sources:, recipe_config:, recipe_name:, script_files:, script_mappings:,
                                     skill_files:)
      elsif plugin
        write_claude_plugin(output_file, bin_files:, command_files:, local_sources:, recipe_config:, recipe_name:,
                                         script_files:, script_mappings:, skill_files:)
      else
        write_markdown_output(output_file, agent, local_sources, command_files, script_mappings)
        post_squash(output_file, agent, recipe_name, recipe_config, local_sources, command_files, skill_files,
                    script_files)
        Services::Display.squash_summary(agent, recipe_name, recipe_config, output_file, local_sources,
                                         command_files, skill_files)
      end
      report_source_failures!
    end

    desc 'clean [RECIPE]', 'Remove generated files (recipe optional, overrides metadata)'
    option :output_file, aliases: '-o', type: :string
    option :dry_run, aliases: '-d', default: false, type: :boolean
    option :agent, aliases: '-a', default: 'claude', type: :string
    option :deepclean, default: false, type: :boolean
    def clean(recipe_name = nil)
      agent = normalize_agent(options[:agent] || 'claude')
      files = collect_files_to_clean(agent, recipe_name)

      if files.empty? then puts '✨ Already clean - no files to remove'
      elsif options[:dry_run]
        puts "\n🔍 Dry run mode - no files will be deleted\n\nWould remove:"
        files.each { |f| puts "   - #{f}" }
      else
        files.each { |f| f.end_with?('/') ? FileUtils.rm_rf(f.chomp('/')) : FileUtils.rm_f(f) }
        puts '🧹 Cleaned up files:'
        files.each { |f| puts "   - #{f}" }
      end
    end

    desc 'list-recipes', 'List all available recipes'
    option :sync, default: false,
                  desc: 'Mirror remote recipes and their rule files into ~/.config/ruly/remotes/ first', type: :boolean
    def list_recipes
      recipes = load_all_recipes
      puts "\n📚 Available Recipes (source: #{Services::RecipeLoader.source_origin}):\n\n#{'=' * 80}"
      recipes.each do |name, config|
        Services::Display.recipe_listing(name, config, origin: Services::RecipeLoader.recipe_origins[name])
      end
      puts
    end

    desc 'introspect RECIPE SOURCE...', 'Scan directories or GitHub repos for markdown files and create/update recipe'
    option :description, aliases: '-d', type: :string
    option :output, aliases: '-o', default: nil, type: :string
    option :dry_run, default: false, type: :boolean
    option :relative, default: false, type: :boolean
    def introspect(recipe_name, *sources)
      abort('❌ At least one source directory or GitHub URL is required') if sources.empty?

      output_file = options[:output] || Services::RecipeLoader.user_recipes_file
      puts "\n🔍 Introspecting #{sources.length} source#{'s' if sources.length > 1}..."

      all_local_files, all_github_sources = [], []
      sources.each do |source|
        if source.start_with?('http') && source.include?('github.com')
          Services::RecipeIntrospector.introspect_github_source(source, all_github_sources)
        else
          Services::RecipeIntrospector.introspect_local_source(source, all_local_files, options[:relative])
        end
      end

      introspected = Services::RecipeIntrospector.build_introspected_recipe(
        all_local_files, all_github_sources, sources, options[:description]
      )
      recipe_data = merge_with_existing_recipe(recipe_name, introspected, output_file)

      if options[:dry_run]
        puts "\n🔍 Dry run mode - no files will be modified\n\n📝 Would update recipe '#{recipe_name}' in #{output_file}:"
        puts recipe_data.to_yaml
      else
        Services::RecipeIntrospector.save_introspected_recipe(recipe_name, recipe_data, output_file)
        Services::Display.introspect_summary(recipe_name, output_file, all_local_files, all_github_sources)
      end
    end

    no_commands do
      def build_recipe_file_tree(files) = Services::RecipeIntrospector.build_recipe_file_tree(files)
      def display_recipe_tree(tree, prefix = '') = Services::RecipeIntrospector.display_recipe_tree(tree, prefix)
    end

    desc 'init', 'Initialize Ruly with a basic configuration'
    def init
      config_dir = File.expand_path('~/.config/ruly')
      config_file = File.join(config_dir, 'recipes.yml')

      if File.exist?(config_file)
        puts "✅ Configuration already exists at #{config_file}"
        puts '   Edit this file to customize your recipes and rule sources.'
        return
      end

      FileUtils.mkdir_p(config_dir)
      File.write(config_file, Services::Display.starter_config_yaml)
      Services::Display.init_success(config_file)
    end

    desc 'version', 'Show version'
    def version = puts("Ruly v#{Ruly::VERSION}")

    desc 'stats [RECIPE]', 'Generate stats.md with file token counts sorted by size'
    option :output, aliases: '-o', default: 'stats.md', type: :string
    def stats(recipe_name = nil)
      sources = recipe_name ? load_sources(recipe_name).first : collect_local_sources
      resolved = sources.filter_map { |s| s[:type] == 'local' ? (p = find_rule_file(s[:path])) && s.merge(path: p) : s }
      puts "📊 Analyzing #{resolved.size} files..."
      out = options[:output]
      out = File.join(rules_dir, out) if out == 'stats.md' && rules_dir?
      Operations::Stats.display_result(Operations::Stats.call(output_file: out, recipes: recipes_for_stats,
                                                              rules_dir: (rules_dir if rules_dir?),
                                                              sources: resolved))
    end

    private

    # --- Squash pipeline ---

    def guard_home_directory!
      return unless Dir.pwd == Dir.home && !options[:home_override]

      say_error "ERROR: Running 'ruly squash' in $HOME is dangerous and may delete ~/.claude/"
      say_error 'Use --home-override if you really want to do this.'
      exit 1
    end

    # Report any sources that could not be read/fetched during this squash.
    #
    # A source listed explicitly in a recipe is an assertion that it must
    # exist, so a missing one is an error: without this, squash exits 0 while
    # silently producing an incomplete artifact. Transitive (`requires:`)
    # sources remain warnings unless --strict is passed.
    #
    # @return [void]
    # @raise [SystemExit] exits 1 when a fatal source failure occurred
    def report_source_failures!
      failures = Services::SourceProcessor.failed_sources
      return if failures.empty?

      fatal = options[:strict] ? failures : Services::SourceProcessor.explicit_failed_sources

      warn "\n\u{26A0}\u{FE0F}  #{failures.length} source(s) could not be read:"
      failures.each do |f|
        origin = f[:from_requires] ? 'via requires:' : 'explicitly listed'
        warn "     \u{2717} #{f[:path]} (#{origin} - #{f[:reason]})"
      end

      if fatal.empty?
        warn "   All failures were transitive (requires:); continuing. Use --strict to fail on these.\n"
        return
      end

      warn "\n\u{274C} squash failed: #{fatal.length} required source(s) missing - output is INCOMPLETE."
      warn "   Fix the recipe paths (or remove the entries) and re-run.\n"
      exit 1
    end

    def invoke_clean_if_requested(recipe_name)
      return if options[:dry_run]

      if options[:deepclean]
        invoke :clean, [], {deepclean: true}
      elsif options[:clean]
        invoke :clean, [recipe_name], options.slice(:output_file, :agent)
      end
    end

    def normalize_agent(agent)
      if REMOVED_AGENTS.include?(agent&.downcase)
        warn "\u26A0\uFE0F  Agent '#{agent}': shell_gpt JSON output was removed in ruly 0.2.0; writing markdown instead"
      end
      letters = agent&.downcase&.gsub(/[^a-z]/, '')
      return 'claude' if letters == 'claudecode'
      return Services::AgentsMd::AGENT if %w[agents agentsmd].include?(letters)
      return Services::ClaudePlugin::AGENT if letters == 'claudeplugin'

      agent
    end

    def load_sources(recipe_name)
      return [collect_local_sources, {}] unless recipe_name

      sources, recipe = Services::RecipeLoader.load_recipe_sources(
        recipe_name, gem_root:, recipes: load_all_recipes,
                     scan_files_for_recipe_tags: ->(name) { Services::SquashHelpers.scan_files_for_recipe_tags(name, rules_dir:) }
      )
      warn_recipe_keys(recipe_name, recipe)
      [sources, recipe]
    end

    # Warn on stderr about removed or unknown recipe keys, once per recipe per run.
    # Subagent recipes reuse load_sources, so the Set stops a shared recipe warning twice.
    def warn_recipe_keys(recipe_name, recipe)
      @warned_recipes ||= Set.new
      return unless @warned_recipes.add?(recipe_name)

      Services::RecipeLoader.recipe_key_warnings(recipe_name, recipe).each { |message| warn message }
    end

    # Warn on stderr about removed top-level config keys (e.g. a global `tier:`), once per run.
    def warn_config_keys
      @warned_config_keys ||= Set.new
      Services::RecipeLoader.config_warnings.each { |message| warn message if @warned_config_keys.add?(message) }
    end

    # Validate before anything is written (dry run included): subagent names (they become agent file
    # names), the agents output, and for -a claude-plugin the recipe and plugin dir.
    # @return [String] the output path (the plugin dir for -a claude-plugin)
    def guard_output!(output_file, agent, recipe_name, recipe_config)
      Services::SubagentProcessor.validate_agent_names!(recipe_config) unless agent == Services::AgentsMd::AGENT
      guard_agents_md_output!(output_file, agent)
      return output_file unless agent == Services::ClaudePlugin::AGENT

      Services::ClaudePlugin.prepare!(options[:output_file], recipe_name, recipe_config)
    rescue Ruly::Error => e
      raise Thor::Error, "\u274C #{e.message}"
    end

    # Refuse to overwrite an existing agents output that ruly did not generate (dry run included).
    def guard_agents_md_output!(output_file, agent)
      return unless agent == Services::AgentsMd::AGENT
      return unless File.exist?(output_file) && !Services::AgentsMd.generated?(output_file)

      raise Thor::Error, "\u274C #{output_file} exists and was not generated by ruly (no ruly header on line 1). " \
                         'Move it aside or pass -o PATH.'
    end

    # --- Core helpers ---

    def gem_root = @gem_root ||= ENV['RULY_HOME'] || File.expand_path('../..', __dir__)

    def load_all_recipes
      load_recipes_and_warn
    rescue Ruly::Error => e
      raise Thor::Error, "\u274C #{e.message}"
    end

    # Loads recipes through the config chain and warns about removed config keys.
    # @raise [Ruly::Error] when no recipe source exists or the config is invalid
    def load_recipes_and_warn
      recipes = Services::RecipeLoader.load_all_recipes(sync: sync_requested?,
                                                        user_recipes_file: recipes_file)
      warn_config_keys
      recipes
    end

    def sync_requested? = options[:sync] ? true : false

    def recipes_file = @recipes_file ||= Services::RecipeLoader.user_recipes_file

    def rules_dir = @rules_dir ||= File.join(gem_root, 'rules')

    # An installed gem ships without rules/, and an uninitialized submodule leaves it empty.
    def rules_dir? = Dir.exist?(rules_dir) && !Dir.empty?(rules_dir)

    # Every rule file: from rules/ when present, otherwise from the mirrored remotes.
    # @raise [Thor::Error] when there is neither
    def collect_local_sources
      return Services::SquashHelpers.collect_local_sources(rules_dir) if rules_dir?

      load_all_recipes
      mirrors = Services::RecipeLoader.recipe_base_dirs.values.uniq
      if mirrors.empty?
        raise Thor::Error, "\u274C No rule files found: #{rules_dir} is missing or empty and no remote is mirrored. " \
                           'Add `remotes:` to ~/.config/ruly/recipes.yml, then run `ruly squash --sync`.'
      end

      mirrors.flat_map { |dir| Services::SquashHelpers.collect_local_sources(dir, prefix: "#{dir}/") }
    end

    # The plugin dir is replaced by ClaudePlugin.write, after its checks pass.
    def prepare_output(output_file, agent)
      return if agent == Services::ClaudePlugin::AGENT

      Services::ScriptManager.ensure_parent_directory(output_file)
      FileUtils.rm_f(output_file)
    end

    def filter_essential(sources)
      filtered = Services::SquashHelpers.filter_essential_sources(sources, find_rule_file: method(:find_rule_file))
      puts "📌 Essential mode: filtered to #{filtered.length} essential files"
      filtered
    end

    # Plugin bin files are not copied here: ClaudePlugin.write copies them once the plugin dir is replaced.
    def process_squash_sources(sources, agent, scripts_dir: nil)
      Services::SourceProcessor.process_for_squash(
        sources, agent, dry_run: options[:dry_run] || agent == Services::ClaudePlugin::AGENT,
                        find_rule_file: method(:find_rule_file),
                        gem_root:, keep_frontmatter: options[:front_matter], scripts_dir:, verbose: verbose?
      )
    end

    def verbose? = options[:verbose] || ENV.fetch('DEBUG', nil)

    def validate_squash_dispatches(local_sources, recipe_config, recipe_name)
      return unless recipe_name && recipe_config.is_a?(Hash)

      dispatches = Services::SquashHelpers.collect_dispatches_from_sources(local_sources)
      Services::SquashHelpers.validate_dispatches_registered!(dispatches, recipe_config, recipe_name)
    end

    def announce_agents_md_skips(recipe_config, command_files, local_sources)
      parts = Services::AgentsMd.skipped_parts(recipe_config, command_files:, local_sources:)
      notice = Services::AgentsMd.skipped_notice(parts)
      puts notice if notice
    end

    def write_markdown_output(output_file, agent, local_sources, command_files, script_mappings)
      File.open(output_file, 'w') do |output|
        if options[:toc]
          output.puts Services::TOCGenerator.generate_toc_content(local_sources, command_files, agent)
          output.puts
        end
        Services::SquashHelpers.write_sources(output, local_sources, script_mappings, toc: options[:toc])
      end
    end

    # Write the AGENTS.md target: squashed rules only, no Claude-only artifacts (commands,
    # subagents, hooks, MCP config, settings). Scripts are still copied to .claude/scripts/ for
    # rewritten references, and -i/-I ignore each copied script.
    def write_agents_md(output_file, local_sources:, recipe_config:, recipe_name:, script_files:, script_mappings:,
                        skill_files:)
      Services::AgentsMd.write(output_file, keep_frontmatter: options[:front_matter], local_sources:, recipe_name:,
                                            script_mappings:, skill_files:, toc: options[:toc])
      update_git_ignores(output_file, Services::AgentsMd::AGENT, [],
                         extra_patterns: Services::AgentsMd.script_ignore_patterns(script_files))
      Services::ScriptManager.copy_scripts(script_files) if script_files[:local].any? || script_files[:remote].any?
      run_checks(local_sources + skill_files, [], build_recipe_paths(local_sources), skill_files)
      Services::Display.squash_summary(Services::AgentsMd::AGENT, recipe_name, recipe_config, output_file,
                                       local_sources, [], skill_files)
    end

    def post_squash(output_file, agent, recipe_name, recipe_config, # rubocop:disable Metrics/ParameterLists
                    local_sources, command_files, skill_files, script_files)
      recipe_paths = build_recipe_paths(local_sources)
      update_git_ignores(output_file, agent, command_files)
      if agent == 'claude' && !command_files.empty?
        Services::ScriptManager.save_command_files(command_files, recipe_config,
                                                   gem_root:)
      end
      save_skill_files(skill_files, recipe_paths:) if agent == 'claude' && !skill_files.empty?
      recipe_config = merge_mcp_servers(recipe_config, local_sources)
      Services::MCPManager.update_mcp_settings(recipe_config, agent)
      Services::SettingsManager.write_settings(recipe_config)
      all_skill_files = skill_files.dup
      if recipe_config.is_a?(Hash) && recipe_config['subagents']
        subagent_skill_files = process_subagents(recipe_config, recipe_name, recipe_paths:)
        all_skill_files.concat(subagent_skill_files) if subagent_skill_files&.any?
      end
      Services::ScriptManager.copy_scripts(script_files) if script_files[:local].any? || script_files[:remote].any?
      # Propagate hooks + scripts to subagent cwd directories
      if recipe_config.is_a?(Hash) && recipe_config['hooks']&.any?
        script_paths = Dir.glob('.claude/scripts/*').select { |f| File.file?(f) }
        Services::SettingsManager.propagate_hooks_to_subdirs(recipe_config, script_files: script_paths)
      end
      Ruly::Checks.run_all(local_sources, command_files,
                           find_rule_file: method(:find_rule_file),
                           parse_frontmatter: Services::FrontmatterParser.method(:parse),
                           recipe_paths:,
                           skill_files: all_skill_files)
    end

    def build_recipe_paths(local_sources)
      paths = Set.new
      local_sources.each do |source|
        full_path = find_rule_file(source[:path])
        next unless full_path

        canonical = begin
          File.realpath(full_path)
        rescue StandardError
          full_path
        end
        paths.add(canonical)
      end
      paths
    end

    def find_rule_file(file) = Services::RecipeLoader.find_rule_file(file, gem_root:)

    def update_git_ignores(output_file, agent, command_files, extra_patterns: [])
      return unless options[:git_ignore] || options[:git_exclude]

      patterns = Services::GitIgnoreManager.generate_ignore_patterns(output_file, agent, command_files) +
                 extra_patterns
      Services::GitIgnoreManager.update_gitignore(patterns) if options[:git_ignore]
      Services::GitIgnoreManager.update_git_exclude(patterns) if options[:git_exclude]
    end

    def save_skill_files(skill_files, recipe_paths: Set.new, skills_dir: nil)
      Services::ScriptManager.save_skill_files(skill_files, find_rule_file: method(:find_rule_file),
                                                            parse_frontmatter: Services::FrontmatterParser.method(:parse),
                                                            recipe_paths:, skills_dir:,
                                                            strip_metadata: Services::FrontmatterParser.method(:strip_metadata))
    end

    def merge_mcp_servers(recipe_config, local_sources)
      Services::MCPManager.merge_recipe_servers(recipe_config, local_sources, load_all_recipes: load_recipes_proc)
    end

    def load_recipes_proc = -> { load_all_recipes }

    def process_subagents(recipe_config, recipe_name, plugin_dir: nil, plugin_skills: [], recipe_paths: Set.new)
      Services::SubagentProcessor.process_subagents(
        recipe_config, recipe_name,
        find_rule_file: method(:find_rule_file),
        load_all_recipes: load_recipes_proc,
        load_recipe_sources: ->(name) { load_sources(name) },
        parse_frontmatter: Services::FrontmatterParser.method(:parse),
        plugin_dir:, plugin_skills:,
        process_sources_for_squash: method(:process_sources_for_squash),
        recipe_paths:,
        save_skill_files: method(:save_skill_files),
        verbose: verbose?
      )
    end

    # Write the Claude Code plugin dir; never writes into the project (.claude/, CLAUDE.local.md, .mcp.json).
    # A failed build keeps the previous plugin (see ClaudePlugin.write).
    def write_claude_plugin(dir, bin_files:, command_files:, local_sources:, recipe_config:, recipe_name:,
                            script_files:, script_mappings:, skill_files:)
      recipe_paths = build_recipe_paths(local_sources)
      recipe_config = merge_mcp_servers(recipe_config, local_sources)
      subagent_skills = Services::ClaudePlugin.write(dir, bin_files:, command_files:, gem_root:, local_sources:,
                                                          recipe_config:, recipe_name:, script_files:, script_mappings:,
                                                          skill_files:, toc: options[:toc]) do
        save_skill_files(skill_files, recipe_paths:, skills_dir: File.join(dir, 'skills'))
        process_subagents(recipe_config, recipe_name, plugin_dir: dir, plugin_skills: skill_files, recipe_paths:)
      end
      update_git_ignores("#{dir}/", Services::ClaudePlugin::AGENT, [])
      run_checks(local_sources, command_files, recipe_paths, skill_files + Array(subagent_skills))
      puts "\u2705 Wrote Claude Code plugin to #{dir}", "   Load it with: claude --plugin-dir #{dir}"
    rescue Ruly::Error => e
      raise Thor::Error, "\u274C #{e.message}"
    end

    # --- Clean helpers ---

    def collect_files_to_clean(agent, recipe_name = nil)
      plugin = agent == Services::ClaudePlugin::AGENT && !options[:deepclean]
      return Services::ClaudePlugin.files_to_clean(options[:output_file], recipe_name) if plugin
      return agents_md_files_to_clean if agent == Services::AgentsMd::AGENT && !options[:deepclean]

      files = []
      files << '.claude/' if Dir.exist?('.claude')
      if options[:deepclean]
        files << '.claude/scripts/' if Dir.exist?('.claude/scripts')
        %w[CLAUDE.local.md CLAUDE.md .mcp.json .mcp.yml].each { |f| files << f if File.exist?(f) }
      else
        out = options[:output_file] || "#{agent.upcase}.local.md"
        files << out if File.exist?(out)
        if File.exist?(agent == 'claude' ? '.mcp.json' : '.mcp.yml')
          files << (agent == 'claude' ? '.mcp.json' : '.mcp.yml')
        end
      end
      files.uniq
    end

    # The agents target owns only its output file, and only when ruly generated it.
    def agents_md_files_to_clean
      path = Services::AgentsMd.output_file(options[:output_file], Services::AgentsMd::AGENT)
      return [path] if Services::AgentsMd.generated?(path)

      warn "\u26A0\uFE0F  Skipping #{path}: not generated by ruly (line 1 is not the ruly header)" if File.exist?(path)
      []
    end

    # --- Introspect helpers ---

    def merge_with_existing_recipe(recipe_name, recipe_data, output_file)
      return recipe_data unless File.exist?(output_file)

      existing = (YAML.safe_load_file(output_file, aliases: true) || {}).dig('recipes', recipe_name)
      return recipe_data unless existing

      existing.each do |k, v|
        recipe_data[k] = v unless MERGE_SKIP_KEYS.include?(k) || (k == 'description' && recipe_data['description'])
      end
      recipe_data['description'] ||= existing['description']
      recipe_data
    end

    # Recipes for stats orphan detection; nil when none can be loaded (e.g. no recipe source
    # is configured), so stats.md is still written for the local rule files.
    def recipes_for_stats
      load_recipes_and_warn
    rescue Ruly::Error => e
      reason = e.message.lines.first.strip.delete_suffix(' Looked for:')
      warn "\u26A0\uFE0F  Recipes not loaded, so recipe totals are skipped: #{reason}"
      nil
    end

    def process_sources_for_squash(sources, agent, _recipe_config, opts)
      process_squash_sources(sources, agent, scripts_dir: opts&.[](:scripts_dir))
    end

    # --- Backward-compatible delegators for specs ---
    # rubocop:disable Layout/LineLength
    def load_recipe_sources(name) = load_sources(name)
    def run_checks(sources, command_files, recipe_paths, skill_files) = Ruly::Checks.run_all(sources, command_files, find_rule_file: method(:find_rule_file), parse_frontmatter: Services::FrontmatterParser.method(:parse), recipe_paths:, skill_files:)
    def parse_frontmatter(content) = Services::FrontmatterParser.parse(content)
    def strip_metadata_from_frontmatter(content, keep_frontmatter: false) = Services::FrontmatterParser.strip_metadata(content, keep_frontmatter:)
    def convert_to_raw_url(url) = Services::GitHubClient.convert_to_raw_url(url)
    def fetch_remote_content(url) = Services::GitHubClient.fetch_remote_content(url)
    def normalize_github_url(url) = Services::GitHubClient.normalize_github_url(url)
    def normalize_path(path) = Services::DependencyResolver.normalize_path(path)
    def get_command_relative_path(path, omit_prefix = nil) = Services::ScriptManager.get_command_relative_path(path, omit_prefix)
    def save_command_files(files, config = nil) = Services::ScriptManager.save_command_files(files, config, gem_root:)
    def get_source_key(source) = Services::SourceProcessor.get_source_key(source, find_rule_file: method(:find_rule_file))
    def determine_output_file(name, val, opts) = Services::SquashHelpers.determine_output_file(name, val, opts)
    def scan_files_for_recipe_tags(name) = Services::SquashHelpers.scan_files_for_recipe_tags(name, rules_dir:)
    def filter_essential_sources(sources) = Services::SquashHelpers.filter_essential_sources(sources, find_rule_file: method(:find_rule_file))
    def collect_scripts_from_sources(sources) = Services::ScriptManager.collect_scripts_from_sources(sources, find_rule_file: method(:find_rule_file))
    def build_script_mappings(files) = Services::ScriptManager.build_script_mappings(files)
    def extract_scripts_from_frontmatter(content, path) = Services::ScriptManager.extract_scripts_from_frontmatter(content, path)
    def fetch_remote_scripts(scripts) = Services::ScriptManager.fetch_remote_scripts(scripts)
    def copy_scripts(files, dest = nil) = Services::ScriptManager.copy_scripts(files, dest)
    def rewrite_script_references(content, mappings) = Services::TOCGenerator.rewrite_script_references(content, mappings)
    def collect_required_shell_commands(sources) = Services::ShellCommandChecker.collect_required_commands(sources, find_rule_file: method(:find_rule_file))
    def check_required_shell_commands(cmds) = Services::ShellCommandChecker.check_commands(cmds)
    def check_shell_command_available(cmd) = system("which #{cmd.shellescape} > /dev/null 2>&1")
    def extract_require_shell_commands_from_frontmatter(content) = Services::FrontmatterParser.extract_require_shell_commands(content)
    def update_mcp_settings(config = nil, agent = 'claude') = Services::MCPManager.update_mcp_settings(config, agent)
    def collect_all_mcp_servers(config, visited = Set.new) = Services::MCPManager.collect_all_mcp_servers(config, load_all_recipes: load_recipes_proc, visited:)
    def resolve_requires_for_source(source, content, processed, all) = Services::DependencyResolver.resolve_requires_for_source(source, content, processed, all, find_rule_file: method(:find_rule_file), gem_root:)
    def resolve_local_require(source_path, required_path) = Services::DependencyResolver.resolve_local_require(source_path, required_path, find_rule_file: method(:find_rule_file), gem_root:)
    def resolve_remote_require(source_url, required_path) = Services::DependencyResolver.resolve_remote_require(source_url, required_path)
    def validate_recipe!(name, recipes) = Services::RecipeLoader.validate_recipe!(name, recipes)
    # rubocop:enable Layout/LineLength

    def recipe_type(val)
      return :agent if val.is_a?(Array)
      return :standard if val.is_a?(Hash)

      :invalid
    end

    def add_agent_files_to_remove(agent, files_to_remove)
      agent_dir = ".#{agent.downcase}"
      if Dir.exist?(agent_dir)
        pattern = agent.downcase == 'cursor' ? "#{agent_dir}/**/*.mdc" : "#{agent_dir}/**/*.md"
        Dir.glob(pattern).each { |f| files_to_remove << f }
        files_to_remove << "#{agent_dir}/"
      end
      local_file = "#{agent.upcase}.local.md" unless agent.downcase == 'cursor'
      files_to_remove << local_file if local_file && File.exist?(local_file)
    end
  end
end
