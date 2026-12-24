# frozen_string_literal: true

require 'bundler/setup'
require 'ruly'
require 'tmpdir'

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = '.rspec_status'

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  # Never read or write the real ~/.config/ruly from specs: a synced mirror on the developer
  # machine would otherwise win the recipe lookup chain, and MCP specs write mcp.json there.
  config.around do |example|
    original_env = ENV.to_h.slice('HOME', 'RULY_HOME')
    Dir.mktmpdir('ruly-spec-home') do |dir|
      ENV['HOME'] = dir
      ENV.delete('RULY_HOME')
      @ruly_spec_remotes_dir = File.join(dir, '.config', 'ruly', 'remotes')
      example.run
    ensure
      ENV.delete('RULY_HOME')
      ENV.update(original_env)
    end
  end

  config.before do
    allow(Ruly::Services::RemoteSync).to receive(:remotes_dir).and_return(@ruly_spec_remotes_dir)
  end
end
