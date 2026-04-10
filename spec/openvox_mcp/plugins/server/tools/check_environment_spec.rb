# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'
require 'json'

RSpec.describe OpenvoxMCP::Plugins::Server::Tools::CheckEnvironment do
  describe '.call' do
    context 'when path is not a directory' do
      it 'returns an error response for a non-existent path' do
        result = described_class.call({ 'path' => '/nonexistent/path/for/testing' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/Not a directory/)
      end

      it 'returns an error response for a file path' do
        Dir.mktmpdir do |dir|
          file_path = File.join(dir, 'not_a_dir.txt')
          File.write(file_path, 'content')
          result = described_class.call({ 'path' => file_path })
          expect(result[:isError]).to be true
          data = JSON.parse(result[:content].first[:text])
          expect(data['error']).to match(/Not a directory/)
        end
      end
    end

    context 'with a valid complete environment directory' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        # Required files
        File.write(File.join(tmpdir, 'environment.conf'),
                   "modulepath = site-modules:modules:$basemodulepath\nmanifest = manifests/site.pp\n")
        File.write(File.join(tmpdir, 'hiera.yaml'),
                   "---\nversion: 5\nhierarchy:\n  - name: Common\n    path: common.yaml\n")
        File.write(File.join(tmpdir, 'Puppetfile'), "forge 'https://forge.puppet.com'\n")
        # Required dirs
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns a success response without isError' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:isError]).to be_falsey
      end

      it 'returns valid: true with no issues' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
        expect(data['issues']).to be_empty
      end

      it 'extracts environment_name from basename of path' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['environment_name']).to eq(File.basename(tmpdir))
      end

      it 'includes path in the response' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['path']).to eq(tmpdir)
      end

      it 'reports required files as present' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['structure']['files']['environment.conf']['present']).to be true
        expect(data['structure']['files']['hiera.yaml']['present']).to be true
        expect(data['structure']['files']['Puppetfile']['present']).to be true
      end

      it 'reports required dirs as present with file_count' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['structure']['directories']['manifests']['present']).to be true
        expect(data['structure']['directories']['data']['present']).to be true
        expect(data['structure']['directories']['manifests']).to have_key('file_count')
      end
    end

    context 'with missing required files' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
        # Only one required file present
        File.write(File.join(tmpdir, 'Puppetfile'), "forge 'https://forge.puppet.com'\n")
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reports missing_file issues for absent required files' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        issue_types = data['issues'].map { |i| i['type'] }
        expect(issue_types).to include('missing_file')
      end

      it 'marks valid: false when required files are missing' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
      end

      it 'reports missing file as not present in structure' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['structure']['files']['environment.conf']['present']).to be false
        expect(data['structure']['files']['hiera.yaml']['present']).to be false
      end

      it 'includes the filename in the issue message' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        missing = data['issues'].select { |i| i['type'] == 'missing_file' }
        files = missing.map { |i| i['file'] }
        expect(files).to include('environment.conf', 'hiera.yaml')
      end
    end

    context 'with missing required directories' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'environment.conf'), "modulepath = site\nmanifest = manifests/site.pp\n")
        File.write(File.join(tmpdir, 'hiera.yaml'),
                   "---\nversion: 5\nhierarchy:\n  - name: Common\n    path: common.yaml\n")
        File.write(File.join(tmpdir, 'Puppetfile'), "forge 'https://forge.puppet.com'\n")
        # No manifests or data directories
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reports missing_dir issues' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        issue_types = data['issues'].map { |i| i['type'] }
        expect(issue_types).to include('missing_dir')
      end

      it 'marks valid: false when required directories are missing' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
      end

      it 'reports missing dirs as not present in structure' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['structure']['directories']['manifests']['present']).to be false
        expect(data['structure']['directories']['data']['present']).to be false
      end
    end

    context 'with optional directories' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'environment.conf'), "modulepath = site\nmanifest = manifests/site.pp\n")
        File.write(File.join(tmpdir, 'hiera.yaml'),
                   "---\nversion: 5\nhierarchy:\n  - name: Common\n    path: common.yaml\n")
        File.write(File.join(tmpdir, 'Puppetfile'), "forge 'https://forge.puppet.com'\n")
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
        FileUtils.mkdir_p(File.join(tmpdir, 'modules'))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reports present optional dirs as present with optional: true' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['structure']['directories']['modules']['present']).to be true
        expect(data['structure']['directories']['modules']['optional']).to be true
      end

      it 'reports absent optional dirs as not present with optional: true' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['structure']['directories']['site-modules']['present']).to be false
        expect(data['structure']['directories']['site-modules']['optional']).to be true
      end
    end

    context 'when strict mode' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        # environment.conf without modulepath or manifest → warnings
        File.write(File.join(tmpdir, 'environment.conf'), "# empty config\n")
        File.write(File.join(tmpdir, 'hiera.yaml'),
                   "---\nversion: 5\nhierarchy:\n  - name: Common\n    path: common.yaml\n")
        File.write(File.join(tmpdir, 'Puppetfile'), "forge 'https://forge.puppet.com'\n")
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'is valid with strict=false even when warnings exist' do
        result = described_class.call({ 'path' => tmpdir, 'strict' => false })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
        expect(data['warnings']).not_to be_empty
      end

      it 'is invalid with strict=true when warnings exist' do
        result = described_class.call({ 'path' => tmpdir, 'strict' => true })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
        expect(data['warnings']).not_to be_empty
      end

      it 'defaults strict to false' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
      end
    end

    context 'with validate_environment_conf' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'hiera.yaml'),
                   "---\nversion: 5\nhierarchy:\n  - name: Common\n    path: common.yaml\n")
        File.write(File.join(tmpdir, 'Puppetfile'), "forge 'https://forge.puppet.com'\n")
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'produces no warnings when both modulepath and manifest are defined' do
        File.write(File.join(tmpdir, 'environment.conf'), "modulepath = site\nmanifest = manifests/site.pp\n")
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['warnings']).to be_empty
      end

      it 'warns when modulepath is missing' do
        File.write(File.join(tmpdir, 'environment.conf'), "manifest = manifests/site.pp\n")
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        warning_msgs = data['warnings'].map { |w| w['message'] }
        expect(warning_msgs).to include(match(/modulepath/))
      end

      it 'warns when manifest is missing' do
        File.write(File.join(tmpdir, 'environment.conf'), "modulepath = site\n")
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        warning_msgs = data['warnings'].map { |w| w['message'] }
        expect(warning_msgs).to include(match(/manifest/))
      end

      it 'produces an issue when environment.conf is unreadable' do
        skip 'chmod 0o000 has no effect when running as root' if Process.uid.zero?
        conf_path = File.join(tmpdir, 'environment.conf')
        File.write(conf_path, "modulepath = site\nmanifest = manifests/site.pp\n")
        # Make unreadable by removing read permission
        FileUtils.chmod(0o000, conf_path)
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        env_issues = data['issues'].select { |i| i['file'] == 'environment.conf' }
        expect(env_issues).not_to be_empty
        expect(env_issues.first['message']).to match(/Could not read/)
      ensure
        FileUtils.chmod(0o644, conf_path)
      end
    end

    context 'with validate_hiera_yaml' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'environment.conf'), "modulepath = site\nmanifest = manifests/site.pp\n")
        File.write(File.join(tmpdir, 'Puppetfile'), "forge 'https://forge.puppet.com'\n")
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'produces no issues or warnings for a valid version 5 hiera.yaml' do
        File.write(File.join(tmpdir, 'hiera.yaml'),
                   "---\nversion: 5\nhierarchy:\n  - name: Common\n    path: common.yaml\n")
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        hiera_issues = data['issues'].select { |i| i['file'] == 'hiera.yaml' }
        hiera_warnings = data['warnings'].select { |w| w['file'] == 'hiera.yaml' }
        expect(hiera_issues).to be_empty
        expect(hiera_warnings).to be_empty
      end

      it 'warns when hiera version is not 5' do
        File.write(File.join(tmpdir, 'hiera.yaml'), "---\nversion: 4\nhierarchy:\n  - name: Common\n")
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        hiera_warnings = data['warnings'].select { |w| w['file'] == 'hiera.yaml' }
        expect(hiera_warnings).not_to be_empty
        expect(hiera_warnings.first['message']).to match(/old Hiera format/)
      end

      it 'produces an issue when hierarchy is missing' do
        File.write(File.join(tmpdir, 'hiera.yaml'), "---\nversion: 5\n")
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        hiera_issues = data['issues'].select { |i| i['file'] == 'hiera.yaml' }
        expect(hiera_issues).not_to be_empty
        expect(hiera_issues.first['message']).to match(/No hierarchy/)
      end

      it 'produces an issue for YAML syntax errors' do
        File.write(File.join(tmpdir, 'hiera.yaml'), "---\nversion: 5\nhierarchy: [\n  bad yaml\n")
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        hiera_issues = data['issues'].select { |i| i['file'] == 'hiera.yaml' }
        expect(hiera_issues).not_to be_empty
        expect(hiera_issues.first['message']).to match(/YAML syntax error|Could not read/)
      end

      it 'produces an issue when hiera.yaml is unreadable' do
        skip 'chmod 0o000 has no effect when running as root' if Process.uid.zero?
        hiera_path = File.join(tmpdir, 'hiera.yaml')
        File.write(hiera_path, "---\nversion: 5\nhierarchy:\n  - name: Common\n    path: common.yaml\n")
        FileUtils.chmod(0o000, hiera_path)
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        hiera_issues = data['issues'].select { |i| i['file'] == 'hiera.yaml' }
        expect(hiera_issues).not_to be_empty
        expect(hiera_issues.first['message']).to match(/Could not read/)
      ensure
        FileUtils.chmod(0o644, hiera_path)
      end
    end

    context 'when response format' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'environment.conf'), "modulepath = site\nmanifest = manifests/site.pp\n")
        File.write(File.join(tmpdir, 'hiera.yaml'),
                   "---\nversion: 5\nhierarchy:\n  - name: Common\n    path: common.yaml\n")
        File.write(File.join(tmpdir, 'Puppetfile'), "forge 'https://forge.puppet.com'\n")
        FileUtils.mkdir_p(File.join(tmpdir, 'manifests'))
        FileUtils.mkdir_p(File.join(tmpdir, 'data'))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns a hash with a :content key' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result).to have_key(:content)
      end

      it 'content is an array with a text entry' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:content]).to be_an(Array)
        expect(result[:content].first[:type]).to eq('text')
        expect(result[:content].first[:text]).to be_a(String)
      end

      it 'text is valid JSON' do
        result = described_class.call({ 'path' => tmpdir })
        expect { JSON.parse(result[:content].first[:text]) }.not_to raise_error
      end

      it 'includes structure with files and directories keys' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['structure']).to have_key('files')
        expect(data['structure']).to have_key('directories')
      end

      it 'includes all OPTIONAL_DIRS in structure' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        described_class::OPTIONAL_DIRS.each do |dir|
          expect(data['structure']['directories']).to have_key(dir)
        end
      end
    end
  end
end
