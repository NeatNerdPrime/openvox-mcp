# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'
require 'json'

RSpec.describe OpenvoxMCP::Plugins::Modules::Tools::MigrationGuide do
  describe '.call' do
    context 'when path is not a directory' do
      it 'returns an error response' do
        result = described_class.call({ 'path' => '/nonexistent/path/does/not/exist' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/Not a directory/)
      end
    end

    context 'when metadata.json is missing' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'adds a metadata issue' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        meta_issue = data['issues'].find { |i| i['category'] == 'metadata' }
        expect(meta_issue).not_to be_nil
        expect(meta_issue['message']).to match(/No valid metadata\.json/)
      end

      it 'returns can_migrate false' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['can_migrate']).to be false
      end

      it 'returns nil module_name and version' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to be_nil
        expect(data['current_version']).to be_nil
      end

      it 'returns next_steps indicating issues must be resolved' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['next_steps']).to include('Resolve issues first')
      end
    end

    context 'when metadata.json contains invalid JSON' do
      let(:tmpdir) { Dir.mktmpdir }

      before { File.write(File.join(tmpdir, 'metadata.json'), '{ invalid json :::') }

      after { FileUtils.remove_entry(tmpdir) }

      it 'adds a metadata issue' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        meta_issue = data['issues'].find { |i| i['category'] == 'metadata' }
        expect(meta_issue).not_to be_nil
      end

      it 'returns can_migrate false' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['can_migrate']).to be false
      end
    end

    context 'when migrating to voxpupuli with Apache-2.0 license' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-ntp',
                                                                       'version' => '2.0.0',
                                                                       'author' => 'someone',
                                                                       'license' => 'Apache-2.0',
                                                                       'summary' => 'NTP management',
                                                                       'source' => 'https://github.com/someone/puppet-ntp',
                                                                       'project_page' => 'https://github.com/someone/puppet-ntp',
                                                                       'issues_url' => 'https://github.com/someone/puppet-ntp/issues',
                                                                       'dependencies' => []
                                                                     }))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        5.times { |i| File.write(File.join(tmpdir, 'spec', 'classes', "class#{i}_spec.rb"), "describe 'x' do; end") }
        FileUtils.mkdir_p(File.join(tmpdir, '.github', 'workflows'))
        File.write(File.join(tmpdir, '.github', 'workflows', 'ci.yml'), '---')
        File.write(File.join(tmpdir, 'CONTRIBUTING.md'), '# Contributing')
        File.write(File.join(tmpdir, 'CHANGELOG.md'), '## Changelog')
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns can_migrate true' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['can_migrate']).to be true
      end

      it 'returns no license issues' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        license_issues = data['issues'].select { |i| i['category'] == 'license' }
        expect(license_issues).to be_empty
      end

      it 'returns voxpupuli next steps' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['next_steps'].first).to match(/Voxpupuli PMC/)
      end

      it 'includes voxpupuli process contact recommendation' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        process_rec = data['recommendations'].find { |r| r['category'] == 'process' }
        expect(process_rec['link']).to include('voxpupuli.org')
      end

      it 'includes ai_policy recommendations' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        ai_recs = data['recommendations'].select { |r| r['category'] == 'ai_policy' }
        expect(ai_recs.length).to eq(2)
      end

      it 'returns module_name and current_version from metadata' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to eq('puppet-ntp')
        expect(data['current_version']).to eq('2.0.0')
      end
    end

    context 'when migrating to openvox with GPL-3.0-only license' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'openvox-ntp',
                                                                       'version' => '1.0.0',
                                                                       'author' => 'openvox',
                                                                       'license' => 'GPL-3.0-only',
                                                                       'summary' => 'NTP management',
                                                                       'source' => 'https://github.com/OpenVoxProject/openvox-ntp',
                                                                       'project_page' => 'https://github.com/OpenVoxProject/openvox-ntp',
                                                                       'issues_url' => 'https://github.com/OpenVoxProject/openvox-ntp/issues',
                                                                       'dependencies' => []
                                                                     }))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        5.times { |i| File.write(File.join(tmpdir, 'spec', 'classes', "class#{i}_spec.rb"), "describe 'x' do; end") }
        FileUtils.mkdir_p(File.join(tmpdir, '.github', 'workflows'))
        File.write(File.join(tmpdir, '.github', 'workflows', 'ci.yml'), '---')
        File.write(File.join(tmpdir, 'CONTRIBUTING.md'), '# Contributing')
        File.write(File.join(tmpdir, 'CHANGELOG.md'), '## Changelog')
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns can_migrate true' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['can_migrate']).to be true
      end

      it 'returns no license issues for GPL-3.0-only' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])
        license_issues = data['issues'].select { |i| i['category'] == 'license' }
        expect(license_issues).to be_empty
      end

      it 'returns openvox next steps' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['next_steps'].first).to match(/OpenVoxProject/)
      end

      it 'includes openvox process contact recommendation' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])
        process_rec = data['recommendations'].find { |r| r['category'] == 'process' }
        expect(process_rec['link']).to include('OpenVoxProject')
      end
    end

    context 'when default target is voxpupuli' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'defaults to voxpupuli target when not specified' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['target']).to eq('voxpupuli')
      end
    end

    context 'when license checks: voxpupuli' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      def write_metadata(license)
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => license
                                                                     }))
      end

      it 'accepts MIT without warning or issue' do
        write_metadata('MIT')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        license_issues = data['issues'].select { |i| i['category'] == 'license' }
        license_warnings = data['warnings'].select { |w| w['category'] == 'license' }
        expect(license_issues).to be_empty
        expect(license_warnings).to be_empty
      end

      it 'accepts BSD-2-Clause without warning or issue' do
        write_metadata('BSD-2-Clause')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['issues'].select { |i| i['category'] == 'license' }).to be_empty
        expect(data['warnings'].select { |w| w['category'] == 'license' }).to be_empty
      end

      it 'accepts BSD-3-Clause without warning or issue' do
        write_metadata('BSD-3-Clause')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['issues'].select { |i| i['category'] == 'license' }).to be_empty
        expect(data['warnings'].select { |w| w['category'] == 'license' }).to be_empty
      end

      it 'warns on GPL-3.0-only for voxpupuli' do
        write_metadata('GPL-3.0-only')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        license_warning = data['warnings'].find { |w| w['category'] == 'license' }
        expect(license_warning).not_to be_nil
        expect(license_warning['message']).to match(/prefers Apache-2\.0/)
      end

      it 'raises an issue on proprietary license for voxpupuli' do
        write_metadata('Proprietary')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])
        license_issue = data['issues'].find { |i| i['category'] == 'license' }
        expect(license_issue).not_to be_nil
        expect(license_issue['message']).to match(/not be compatible/)
      end
    end

    context 'when license checks: openvox' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      def write_metadata(license)
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'openvox-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => license
                                                                     }))
      end

      it 'accepts ISC without issue' do
        write_metadata('ISC')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['issues'].select { |i| i['category'] == 'license' }).to be_empty
      end

      it 'accepts Apache-2.0 for openvox without issue' do
        write_metadata('Apache-2.0')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['issues'].select { |i| i['category'] == 'license' }).to be_empty
      end

      it 'accepts MIT for openvox without issue' do
        write_metadata('MIT')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])
        expect(data['issues'].select { |i| i['category'] == 'license' }).to be_empty
      end

      it 'raises an issue on incompatible license for openvox' do
        write_metadata('LGPL-2.1-only')
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])
        license_issue = data['issues'].find { |i| i['category'] == 'license' }
        expect(license_issue).not_to be_nil
        expect(license_issue['message']).to match(/not compatible with OpenVox/)
      end
    end

    context 'when check_license is false' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Proprietary'
                                                                     }))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'skips license check when check_license is false' do
        result = described_class.call({ 'path' => tmpdir, 'check_license' => false })
        data = JSON.parse(result[:content].first[:text])
        license_issues = data['issues'].select { |i| i['category'] == 'license' }
        expect(license_issues).to be_empty
      end
    end

    context 'when module namespace recommendations' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'recommends renaming when author does not match target (voxpupuli)' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'someone-ntp',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])

        rename_rec = data['recommendations'].find { |r| r['action'] == 'rename' }
        expect(rename_rec).not_to be_nil
        expect(rename_rec['suggested']).to start_with('puppet-')
      end

      it 'does not recommend renaming when author already matches (voxpupuli)' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-ntp',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])

        rename_recs = data['recommendations'].select { |r| r['action'] == 'rename' }
        expect(rename_recs).to be_empty
      end

      it 'recommends renaming when author does not match target (openvox)' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-ntp',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'GPL-3.0-only'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])

        rename_rec = data['recommendations'].find { |r| r['action'] == 'rename' }
        expect(rename_rec).not_to be_nil
        expect(rename_rec['suggested']).to start_with('openvox-')
      end
    end

    context 'when source URL recommendations' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'recommends updating source when it does not include target org (voxpupuli)' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-ntp',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'source' => 'https://github.com/someone/ntp'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])

        source_rec = data['recommendations'].find { |r| r['field'] == 'source' }
        expect(source_rec).not_to be_nil
        expect(source_rec['message']).to match(/voxpupuli/)
      end

      it 'does not recommend source update when source already contains target org' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-ntp',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'source' => 'https://github.com/voxpupuli/puppet-ntp'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir, 'target' => 'voxpupuli' })
        data = JSON.parse(result[:content].first[:text])

        source_recs = data['recommendations'].select { |r| r['field'] == 'source' }
        expect(source_recs).to be_empty
      end

      it 'recommends source update for openvox when source does not include OpenVoxProject' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'openvox-ntp',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'GPL-3.0-only',
                                                                       'source' => 'https://github.com/someone/ntp'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])

        source_rec = data['recommendations'].find { |r| r['field'] == 'source' }
        expect(source_rec).not_to be_nil
        expect(source_rec['message']).to match(/OpenVoxProject/)
      end
    end

    context 'with missing recommended metadata fields' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns about missing project_page' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        page_warning = data['warnings'].find { |w| w['message']&.include?('project_page') }
        expect(page_warning).not_to be_nil
      end

      it 'warns about missing issues_url' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        issues_warning = data['warnings'].find { |w| w['message']&.include?('issues_url') }
        expect(issues_warning).not_to be_nil
      end

      it 'does not warn when both project_page and issues_url are present' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'project_page' => 'https://example.com',
                                                                       'issues_url' => 'https://example.com/issues'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        meta_warnings = data['warnings'].select { |w| w['category'] == 'metadata' }
        expect(meta_warnings).to be_empty
      end
    end

    context 'when dependency checks' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'does not warn on known-acceptable puppetlabs deps (puppetlabs-stdlib)' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'dependencies' => [
                                                                         { 'name' => 'puppetlabs-stdlib',
                                                                           'version_requirement' => '>= 4.0.0' }
                                                                       ]
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        dep_warnings = data['warnings'].select do |w|
          w['category'] == 'dependencies' && w['message'].include?('puppetlabs-stdlib')
        end
        # Only the version_requirement check should be absent; no maintenance warning
        maintenance_warnings = dep_warnings.select { |w| w['message'].include?("verify it's still maintained") }
        expect(maintenance_warnings).to be_empty
      end

      it 'does not warn on known-acceptable puppetlabs deps (puppetlabs-concat)' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'dependencies' => [
                                                                         { 'name' => 'puppetlabs-concat',
                                                                           'version_requirement' => '>= 4.0.0' }
                                                                       ]
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        maintenance_warnings = data['warnings'].select do |w|
          w['category'] == 'dependencies' && w['message'].include?("verify it's still maintained")
        end
        expect(maintenance_warnings).to be_empty
      end

      it 'warns on unknown puppetlabs deps' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'dependencies' => [
                                                                         { 'name' => 'puppetlabs-firewall',
                                                                           'version_requirement' => '>= 1.0.0' }
                                                                       ]
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        maint_warning = data['warnings'].find { |w| w['message']&.include?("verify it's still maintained") }
        expect(maint_warning).not_to be_nil
      end

      it 'warns on deps without version_requirement' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'dependencies' => [
                                                                         { 'name' => 'author-somemod' }
                                                                       ]
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        version_warning = data['warnings'].find { |w| w['message']&.include?('no version constraint') }
        expect(version_warning).not_to be_nil
      end

      it 'does not warn on deps with version_requirement' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'dependencies' => [
                                                                         { 'name' => 'author-somemod',
                                                                           'version_requirement' => '>= 1.0.0' }
                                                                       ]
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        version_warnings = data['warnings'].select { |w| w['message']&.include?('no version constraint') }
        expect(version_warnings).to be_empty
      end

      it 'handles empty dependencies list' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0',
                                                                       'dependencies' => []
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        dep_warnings = data['warnings'].select { |w| w['category'] == 'dependencies' }
        expect(dep_warnings).to be_empty
      end

      it 'handles missing dependencies key (defaults to empty)' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:isError]).to be_falsey
      end
    end

    context 'when file structure: missing CONTRIBUTING.md and CHANGELOG.md' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
        # No CONTRIBUTING.md or CHANGELOG.md
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'recommends adding CONTRIBUTING.md' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        contributing_rec = data['recommendations'].find do |r|
          r['file'] == 'CONTRIBUTING.md'
        end
        expect(contributing_rec).not_to be_nil
        expect(contributing_rec['action']).to eq('add')
      end

      it 'recommends adding CHANGELOG.md' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        changelog_rec = data['recommendations'].find { |r| r['file'] == 'CHANGELOG.md' }
        expect(changelog_rec).not_to be_nil
      end

      it 'does not recommend CONTRIBUTING.md when it exists' do
        File.write(File.join(tmpdir, 'CONTRIBUTING.md'), '# Contributing')
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        contributing_recs = data['recommendations'].select { |r| r['file'] == 'CONTRIBUTING.md' }
        expect(contributing_recs).to be_empty
      end
    end

    context 'when CI configuration check' do
      let(:tmpdir) { Dir.mktmpdir }

      after { FileUtils.remove_entry(tmpdir) }

      it 'recommends adding GitHub Actions when .github/workflows is absent' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        ci_rec = data['recommendations'].find { |r| r['category'] == 'ci' }
        expect(ci_rec).not_to be_nil
        expect(ci_rec['action']).to eq('add')
      end

      it 'does not recommend CI when .github/workflows directory exists' do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
        FileUtils.mkdir_p(File.join(tmpdir, '.github', 'workflows'))
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        ci_recs = data['recommendations'].select { |r| r['category'] == 'ci' }
        expect(ci_recs).to be_empty
      end
    end

    context 'when test coverage check' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'warns when spec directory is absent' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        testing_warning = data['warnings'].find do |w|
          w['category'] == 'testing' && w['message'].include?('No spec directory')
        end
        expect(testing_warning).not_to be_nil
      end

      it 'warns when fewer than 5 spec files exist' do
        FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        2.times { |i| File.write(File.join(tmpdir, 'spec', 'classes', "class#{i}_spec.rb"), "describe 'x' do; end") }

        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        low_coverage_warning = data['warnings'].find do |w|
          w['category'] == 'testing' && w['message'].include?('Low test coverage')
        end
        expect(low_coverage_warning).not_to be_nil
        expect(low_coverage_warning['message']).to include('2 spec files')
      end

      it 'does not warn when 5 or more spec files exist' do
        FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        5.times { |i| File.write(File.join(tmpdir, 'spec', 'classes', "class#{i}_spec.rb"), "describe 'x' do; end") }

        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        testing_warnings = data['warnings'].select { |w| w['category'] == 'testing' }
        expect(testing_warnings).to be_empty
      end

      it 'warns when 0 spec files exist (spec dir present but empty)' do
        FileUtils.mkdir_p(File.join(tmpdir, 'spec'))

        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        low_coverage_warning = data['warnings'].find do |w|
          w['category'] == 'testing' && w['message'].include?('Low test coverage')
        end
        expect(low_coverage_warning).not_to be_nil
        expect(low_coverage_warning['message']).to include('0 spec files')
      end
    end

    context 'when AI policy recommendations always present' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'Apache-2.0'
                                                                     }))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'always includes disclosure trailer recommendation' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        disclosure_rec = data['recommendations'].find { |r| r['message']&.include?('disclosure trailers') }
        expect(disclosure_rec).not_to be_nil
      end

      it 'always includes human review recommendation' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])

        review_rec = data['recommendations'].find { |r| r['message']&.include?('Human review') }
        expect(review_rec).not_to be_nil
      end
    end

    context 'when generate_next_steps for openvox target' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'openvox-x',
                                                                       'version' => '1.0.0',
                                                                       'license' => 'GPL-3.0-only',
                                                                       'project_page' => 'https://x',
                                                                       'issues_url' => 'https://x/issues',
                                                                       'dependencies' => []
                                                                     }))
        FileUtils.mkdir_p(File.join(tmpdir, 'spec', 'classes'))
        5.times { |i| File.write(File.join(tmpdir, 'spec', 'classes', "c#{i}_spec.rb"), '') }
        FileUtils.mkdir_p(File.join(tmpdir, '.github', 'workflows'))
        File.write(File.join(tmpdir, '.github', 'workflows', 'ci.yml'), '---')
        File.write(File.join(tmpdir, 'CONTRIBUTING.md'), '# c')
        File.write(File.join(tmpdir, 'CHANGELOG.md'), '# c')
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'returns openvox-specific next steps when can_migrate is true' do
        result = described_class.call({ 'path' => tmpdir, 'target' => 'openvox' })
        data = JSON.parse(result[:content].first[:text])

        expect(data['can_migrate']).to be true
        expect(data['next_steps']).to be_an(Array)
        expect(data['next_steps'].any? { |s| s.include?('OpenVoxProject') }).to be true
      end
    end

    context 'when response format' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate({
                                                                       'name' => 'puppet-x',
                                                                       'version' => '1.0.0'
                                                                     }))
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

      it 'includes all expected top-level keys' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        %w[can_migrate path target module_name current_version issues warnings recommendations next_steps].each do |key|
          expect(data).to have_key(key)
        end
      end
    end
  end
end
