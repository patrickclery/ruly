# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'

RSpec.describe Ruly::CLI, '#stats' do
  let(:test_dir) { Dir.mktmpdir }
  let(:cli) { described_class.new }

  around do |example|
    original_dir = Dir.pwd
    begin
      Dir.chdir(test_dir)
      example.run
    ensure
      # CRITICAL: Always return to original directory before ANY cleanup
      Dir.chdir(original_dir)
      FileUtils.rm_rf(test_dir) if test_dir && Dir.exist?(test_dir)
    end
  end

  context 'when no recipe source is configured' do
    before do
      FileUtils.mkdir_p('rules')
      File.write('rules/demo.md', "# Demo Rule\n\nBody text.\n")
      allow(cli).to receive_messages(gem_root: test_dir, recipes_file: File.join(test_dir, 'missing.yml'))
      allow(Ruly::Services::RemoteSync).to receive(:remotes_dir).and_return(File.join(test_dir, 'remotes'))
      cli.options = {output: 'stats.md'}
    end

    it 'still writes stats.md for the local rule files' do
      expect do
        expect { cli.stats }.to output(/Generated .*stats\.md/).to_stdout
      end.to output(/Recipes not loaded, so recipe totals are skipped: No recipes found/).to_stderr

      expect(File.read(File.join(test_dir, 'rules', 'stats.md'))).to include('demo.md')
    end
  end

  context 'when the gem has no rules directory' do
    let(:remotes_dir) { File.join(test_dir, 'remotes') }
    let(:mirror) { File.join(remotes_dir, 'acme', 'rules') }

    before do
      allow(cli).to receive_messages(gem_root: File.join(test_dir, 'gem'),
                                     recipes_file: File.join(test_dir, 'missing.yml'))
      allow(Ruly::Services::RemoteSync).to receive(:remotes_dir).and_return(remotes_dir)
      cli.options = {output: 'stats.md'}
    end

    context 'with a mirrored remote' do
      before do
        FileUtils.mkdir_p(mirror)
        File.write(File.join(mirror, 'recipes.yml'), {'recipes' => {'demo' => {'files' => ['used.md']}}}.to_yaml)
        File.write(File.join(mirror, 'used.md'), "# Used Rule\n")
        File.write(File.join(mirror, 'orphan.md'), "# Orphan Rule\n")
      end

      it 'reports the mirrored rule files in ./stats.md' do
        expect { cli.stats }.to output(/2 files.*1 orphaned files/m).to_stdout

        report = File.read(File.join(test_dir, 'stats.md'))
        expect(report).to include('## Recipe: demo', File.join(mirror, 'used.md'))
        expect(Dir.children(mirror)).not_to include('stats.md')
      end

      it 'squashes every mirrored rule file when no recipe is given' do
        cli.options = {agent: 'claude', output_file: 'CLAUDE.local.md'}

        expect { cli.squash }.to output(/Combined 2 files/).to_stdout
        expect(File.read('CLAUDE.local.md')).to include('# Used Rule', '# Orphan Rule')
      end
    end

    it 'explains how to get rule files when no remote is mirrored' do
      File.write('.recipes.yml', {'recipes' => {}}.to_yaml)

      expect { cli.stats }.to raise_error(Thor::Error, /No rule files found.*ruly squash --sync/m)
    end
  end
end
