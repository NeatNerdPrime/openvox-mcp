# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'
require 'json'

RSpec.describe OpenvoxMCP::Plugins::Modules::Tools::CheckModuleStructure do
  describe '.call' do
    context 'when path is not a directory' do
      it 'returns an error response' do
        result = described_class.call({ 'path' => '/nonexistent/path/does/not/exist' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/Not a directory/)
      end
    end

    context 'with a fully compliant module directory' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        # Required files
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'author-mymod',
                                                                       'version' => '1.0.0'
                                                                     }))
        File.write(File.join(tmpdir, 'README.md'), '# mymod')

        # Recommended files
        File.write(File.join(tmpdir, 'CHANGELOG.md'), '## Changelog')
        File.write(File.join(tmpdir, 'LICENSE'), 'Apache-2.0')
        File.write(File.join(tmpdir, 'CONTRIBUTING.md'), '# Contributing')
        File.write(File.join(tmpdir, 'Gemfile'), "source 'https://rubygems.org'")
        File.write(File.join(tmpdir, 'Rakefile'), 'require "puppetlabs_spec_helper/rake_tasks"')
        File.write(File.join(tmpdir, '.rubocop.yml'), "---\nAllCops:\n  NewCops: enable")

        # Required dirs
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        File.write(File.join(tmpdir, 'manifests', 'init.pp'), 'class mymod {}')

        FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        File.write(File.join(tmpdir, 'spec', 'spec_helper.rb'), "require 'puppetlabs_spec_helper/module_spec_helper'")
        File.write(File.join(tmpdir, 'spec', 'classes', 'mymod_spec.rb'), "describe 'mymod' do; end")

        # CI config
        FileUtils.mkdir_p(File.join(tmpdir, '.github', 'workflows'))
        File.write(File.join(tmpdir, '.github', 'workflows', 'ci.yml'), '---')
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'is valid with no issues' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
        expect(data['issues']).to be_empty
      end

      it 'returns the path and standard' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['path']).to eq(tmpdir)
        expect(data['standard']).to eq('voxpupuli')
      end

      it 'extracts module name from metadata.json' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to eq('author-mymod')
      end

      it 'includes structure data for required and recommended files' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        structure = data['structure']

        expect(structure['files']['metadata.json']['present']).to be true
        expect(structure['files']['metadata.json']['required']).to be true
        expect(structure['files']['README.md']['present']).to be true
        expect(structure['files']['CHANGELOG.md']['present']).to be true
        expect(structure['files']['CHANGELOG.md']['required']).to be false
      end

      it 'includes directory structure data' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        dirs = data['structure']['directories']

        expect(dirs['manifests']['present']).to be true
        expect(dirs['manifests']['required']).to be true
        expect(dirs['manifests']['file_count']).to be >= 1
        expect(dirs['spec']['present']).to be true
        expect(dirs['spec']['required']).to be true
      end

      it 'reports optional dirs as not required' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        dirs = data['structure']['directories']

        expect(dirs['files']['required']).to be false
        expect(dirs['templates']['required']).to be false
      end
    end

    context 'when standard: minimal' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
        # No recommended files
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'passes with only required files present' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'minimal' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
        expect(data['issues']).to be_empty
      end

      it 'does not add recommended-file warnings' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'minimal' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['warnings']).to be_empty
      end

      it 'does not include recommended files in structure' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'minimal' })
        data = JSON.parse(result[:content].first[:text])
        # CHANGELOG.md is recommended, should not appear in structure for minimal
        expect(data['structure']['files']).not_to have_key('CHANGELOG.md')
      end
    end

    context 'when standard: voxpupuli' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
        # No recommended files
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reports missing recommended files as warnings (not issues)' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])

        warning_files = data['warnings'].map { |w| w['file'] }
        expect(warning_files).to include('CHANGELOG.md', 'Gemfile', 'Rakefile')
        expect(data['issues']).to be_empty
      end

      it 'is still valid (issues empty) when only warnings' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
      end
    end

    context 'when standard: strict' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
        # No recommended files, no CI, no spec_helper, no spec/classes
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reports missing recommended files as issues' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
        data = JSON.parse(result[:content].first[:text])

        issue_files = data['issues'].map { |i| i['file'] }.compact
        expect(issue_files).to include('CHANGELOG.md', 'Gemfile', 'Rakefile')
      end

      it 'reports missing spec_helper.rb as an issue' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
        data = JSON.parse(result[:content].first[:text])

        spec_issue = data['issues'].find { |i| i['file'] == 'spec/spec_helper.rb' }
        expect(spec_issue).not_to be_nil
        expect(spec_issue['message']).to match(/spec_helper/)
      end

      it 'warns about missing spec/classes directory' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
        data = JSON.parse(result[:content].first[:text])

        classes_warning = data['warnings'].find { |w| w['dir'] == 'spec/classes' }
        expect(classes_warning).not_to be_nil
      end

      it 'warns about missing CI configuration' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
        data = JSON.parse(result[:content].first[:text])

        ci_warning = data['warnings'].find { |w| w['type'] == 'missing_ci' }
        expect(ci_warning).not_to be_nil
        expect(ci_warning['message']).to match(/CI configuration/)
      end

      it 'is invalid (has issues) when recommended files are missing' do
        result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
      end

      context 'when spec_helper.rb is present and spec/classes exists' do
        before do
          File.write(File.join(tmpdir, 'spec', 'spec_helper.rb'), 'require "puppetlabs_spec_helper"')
          FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        end

        it 'does not report spec_helper issue' do
          result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
          data = JSON.parse(result[:content].first[:text])

          spec_issues = data['issues'].select { |i| i['file'] == 'spec/spec_helper.rb' }
          expect(spec_issues).to be_empty
        end

        it 'does not warn about missing spec/classes' do
          result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
          data = JSON.parse(result[:content].first[:text])

          classes_warnings = data['warnings'].select { |w| w['dir'] == 'spec/classes' }
          expect(classes_warnings).to be_empty
        end
      end

      context 'when GitHub Actions workflows are present' do
        before do
          FileUtils.mkdir_p(File.join(tmpdir, '.github', 'workflows'))
          File.write(File.join(tmpdir, '.github', 'workflows', 'ci.yml'), '---')
          # Add all recommended files to avoid noise
          %w[CHANGELOG.md LICENSE CONTRIBUTING.md Gemfile Rakefile .rubocop.yml].each do |f|
            File.write(File.join(tmpdir, f), '---')
          end
          File.write(File.join(tmpdir, 'spec', 'spec_helper.rb'), '---')
          FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        end

        it 'does not warn about missing CI' do
          result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
          data = JSON.parse(result[:content].first[:text])

          ci_warnings = data['warnings'].select { |w| w['type'] == 'missing_ci' }
          expect(ci_warnings).to be_empty
        end
      end

      context 'when GitLab CI is present' do
        before do
          File.write(File.join(tmpdir, '.gitlab-ci.yml'), '---')
          %w[CHANGELOG.md LICENSE CONTRIBUTING.md Gemfile Rakefile .rubocop.yml].each do |f|
            File.write(File.join(tmpdir, f), '---')
          end
          File.write(File.join(tmpdir, 'spec', 'spec_helper.rb'), '---')
          FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        end

        it 'does not warn about missing CI' do
          result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
          data = JSON.parse(result[:content].first[:text])

          ci_warnings = data['warnings'].select { |w| w['type'] == 'missing_ci' }
          expect(ci_warnings).to be_empty
        end
      end

      context 'when Travis CI is present' do
        before do
          File.write(File.join(tmpdir, '.travis.yml'), '---')
          %w[CHANGELOG.md LICENSE CONTRIBUTING.md Gemfile Rakefile .rubocop.yml].each do |f|
            File.write(File.join(tmpdir, f), '---')
          end
          File.write(File.join(tmpdir, 'spec', 'spec_helper.rb'), '---')
          FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        end

        it 'does not warn about missing CI' do
          result = described_class.call({ 'path' => tmpdir, 'standard' => 'strict' })
          data = JSON.parse(result[:content].first[:text])

          ci_warnings = data['warnings'].select { |w| w['type'] == 'missing_ci' }
          expect(ci_warnings).to be_empty
        end
      end

      context 'when spec directory does not exist' do
        let(:tmpdir2) { Dir.mktmpdir }

        before do
          File.write(File.join(tmpdir2, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
          File.write(File.join(tmpdir2, 'README.md'), '# b')
          FileUtils.mkdir_p(File.join(tmpdir2, 'manifests'))
          # No spec dir at all
        end

        after { FileUtils.remove_entry(tmpdir2) }

        it 'does not run spec structure check when spec dir is absent' do
          # check_spec_structure returns early if spec dir not present
          result = described_class.call({ 'path' => tmpdir2, 'standard' => 'strict' })
          data = JSON.parse(result[:content].first[:text])

          spec_issues = data['issues'].select { |i| i['file'] == 'spec/spec_helper.rb' }
          expect(spec_issues).to be_empty
        end
      end
    end

    context 'with missing required files' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
        # No metadata.json, no README.md
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reports missing metadata.json as an issue' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        meta_issue = data['issues'].find { |i| i['file'] == 'metadata.json' }
        expect(meta_issue).not_to be_nil
        expect(meta_issue['type']).to eq('missing_file')
      end

      it 'reports missing README.md as an issue' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        readme_issue = data['issues'].find { |i| i['file'] == 'README.md' }
        expect(readme_issue).not_to be_nil
      end

      it 'marks the result as invalid' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
      end
    end

    context 'with missing required directories' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        # No manifests or spec
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reports missing manifests dir as an issue' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        dir_issue = data['issues'].find { |i| i['dir'] == 'manifests' }
        expect(dir_issue).not_to be_nil
        expect(dir_issue['type']).to eq('missing_dir')
      end

      it 'reports missing spec dir as an issue' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        dir_issue = data['issues'].find { |i| i['dir'] == 'spec' }
        expect(dir_issue).not_to be_nil
      end

      it 'reports file_count as 0 for missing dirs' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        dirs = data['structure']['directories']

        expect(dirs['manifests']['file_count']).to eq(0)
        expect(dirs['spec']['file_count']).to eq(0)
      end
    end

    context 'when optional directories present' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
        FileUtils.mkdir_p(File.join(tmpdir, 'templates'))
        FileUtils.mkdir_p(File.join(tmpdir, 'files'))
        File.write(File.join(tmpdir, 'templates', 'ntp.conf.epp'), 'server 0.pool.ntp.org')
        File.write(File.join(tmpdir, 'files', 'ntp.conf'), 'server 0.pool.ntp.org')
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reports optional dirs as present with correct file_count' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        dirs = data['structure']['directories']

        expect(dirs['templates']['present']).to be true
        expect(dirs['templates']['file_count']).to eq(1)
        expect(dirs['files']['present']).to be true
        expect(dirs['files']['file_count']).to eq(1)
      end

      it 'does not generate issues for optional dirs' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        optional_issues = data['issues'].select { |i| %w[templates files].include?(i['dir']) }
        expect(optional_issues).to be_empty
      end
    end

    context 'when extract_module_name' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'falls back to directory basename when metadata.json is absent' do
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
        # No metadata.json written — required file check will add it as issue
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to eq(File.basename(tmpdir))
      end

      it 'falls back to directory basename when metadata.json has invalid JSON' do
        File.write(File.join(tmpdir, 'metadata.json'), '{ invalid }')
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))

        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to eq(File.basename(tmpdir))
      end

      it 'falls back to directory basename when name key is absent' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'version' => '1.0.0' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))

        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to eq(File.basename(tmpdir))
      end
    end

    context 'when count_files utility' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
        # Put multiple files in manifests
        File.write(File.join(tmpdir, 'manifests', 'init.pp'), 'class a {}')
        File.write(File.join(tmpdir, 'manifests', 'install.pp'), 'class a::install {}')
        File.write(File.join(tmpdir, 'manifests', 'config.pp'), 'class a::config {}')
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'counts all files recursively in a directory' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        expect(data['structure']['directories']['manifests']['file_count']).to eq(3)
      end
    end

    context 'when response format' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns a hash with :content key' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result).to have_key(:content)
      end

      it 'content has type text' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:content].first[:type]).to eq('text')
      end

      it 'text is valid JSON' do
        result = described_class.call({ 'path' => tmpdir })
        expect { JSON.parse(result[:content].first[:text]) }.not_to raise_error
      end

      it 'does not set isError on success' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:isError]).to be_falsey
      end
    end

    context 'when default standard is voxpupuli' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({ 'name' => 'a-b' }))
        File.write(File.join(tmpdir, 'README.md'), '# b')
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'uses voxpupuli when standard not specified' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['standard']).to eq('voxpupuli')
      end
    end
  end
end
