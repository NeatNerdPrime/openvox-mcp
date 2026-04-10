# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'
require 'json'

RSpec.describe OpenvoxMCP::Plugins::Modules::Tools::ValidateMetadata do
  # Minimal valid metadata that satisfies all REQUIRED_FIELDS
  let(:valid_metadata) do
    {
      'name' => 'author-mymodule',
      'version' => '1.0.0',
      'author' => 'author',
      'license' => 'Apache-2.0',
      'summary' => 'A test module',
      'source' => 'https://github.com/author/mymodule'
    }
  end

  describe '.call' do
    # ── path: directory with metadata.json ────────────────────────────────────

    context 'when path is a directory containing metadata.json' do
      let(:tmpdir) { Dir.mktmpdir }

      before do
        File.write(File.join(tmpdir, 'metadata.json'), JSON.generate(valid_metadata))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reads metadata.json from the directory' do
        result = described_class.call({ 'path' => tmpdir })
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to eq('author-mymodule')
      end

      it 'does not set isError' do
        result = described_class.call({ 'path' => tmpdir })
        expect(result[:isError]).to be_falsey
      end
    end

    # ── path: direct file path ─────────────────────────────────────────────────

    context 'when path is a file path directly to metadata.json' do
      let(:tmpdir) { Dir.mktmpdir }
      let(:metadata_path) { File.join(tmpdir, 'metadata.json') }

      before do
        File.write(metadata_path, JSON.generate(valid_metadata))
      end

      after { FileUtils.remove_entry(tmpdir) }

      it 'reads the file directly' do
        result = described_class.call({ 'path' => metadata_path })
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to eq('author-mymodule')
      end
    end

    # ── path: non-existent file ────────────────────────────────────────────────

    context 'when path is a non-existent file' do
      it 'returns an error response' do
        result = described_class.call({ 'path' => '/nonexistent/metadata.json' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/File not found/)
      end
    end

    # ── content string ─────────────────────────────────────────────────────────

    context 'when content string provided without path' do
      it 'validates directly from the content string' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        expect(result[:isError]).to be_falsey
        data = JSON.parse(result[:content].first[:text])
        expect(data['module_name']).to eq('author-mymodule')
      end
    end

    # ── neither path nor content ───────────────────────────────────────────────

    context 'when neither path nor content provided' do
      it 'returns an error response' do
        result = described_class.call({})
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/Either path or content is required/)
      end
    end

    # ── invalid JSON ───────────────────────────────────────────────────────────

    context 'when content is invalid JSON' do
      it 'returns an error response' do
        result = described_class.call({ 'content' => '{ invalid json }' })
        expect(result[:isError]).to be true
        data = JSON.parse(result[:content].first[:text])
        expect(data['error']).to match(/Invalid JSON/)
      end
    end

    # ── required fields ────────────────────────────────────────────────────────

    context 'when all required fields present' do
      it 'produces no issues for required fields' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        required_issues = data['issues'].select { |i| described_class::REQUIRED_FIELDS.include?(i['field']) }
        expect(required_issues).to be_empty
      end
    end

    context 'with missing required fields' do
      described_class::REQUIRED_FIELDS.each do |field|
        it "reports an issue for missing field '#{field}'" do
          metadata = valid_metadata.reject { |k, _| k == field }
          result = described_class.call({ 'content' => JSON.generate(metadata) })
          data = JSON.parse(result[:content].first[:text])
          issue_fields = data['issues'].map { |i| i['field'] }
          expect(issue_fields).to include(field)
        end
      end

      it 'marks valid: false when required fields are missing' do
        result = described_class.call({ 'content' => JSON.generate({}) })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
      end
    end

    # ── recommended fields ─────────────────────────────────────────────────────

    context 'when recommended fields missing with strict=false (default)' do
      it 'adds warnings (not issues) for missing recommended fields' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        warning_fields = data['warnings'].map { |w| w['field'] }
        described_class::RECOMMENDED_FIELDS.each do |field|
          expect(warning_fields).to include(field)
        end
      end

      it 'does not add issues for missing recommended fields' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        issue_fields = data['issues'].map { |i| i['field'] }
        described_class::RECOMMENDED_FIELDS.each do |field|
          expect(issue_fields).not_to include(field)
        end
      end

      it 'is still valid when only recommended fields are missing' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be true
      end
    end

    context 'when recommended fields missing with strict=true' do
      it 'adds issues (not just warnings) for missing recommended fields' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata), 'strict' => true })
        data = JSON.parse(result[:content].first[:text])
        issue_fields = data['issues'].map { |i| i['field'] }
        described_class::RECOMMENDED_FIELDS.each do |field|
          expect(issue_fields).to include(field)
        end
      end

      it 'marks valid: false when recommended fields are missing in strict mode' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata), 'strict' => true })
        data = JSON.parse(result[:content].first[:text])
        expect(data['valid']).to be false
      end

      it 'includes "(strict mode)" in the issue message' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata), 'strict' => true })
        data = JSON.parse(result[:content].first[:text])
        strict_issues = data['issues'].select { |i| described_class::RECOMMENDED_FIELDS.include?(i['field']) }
        expect(strict_issues.first['message']).to match(/strict mode/)
      end
    end

    # ── validate_name ──────────────────────────────────────────────────────────

    context 'with validate_name' do
      it 'accepts a valid "author-module" name' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        name_issues = data['issues'].select { |i| i['field'] == 'name' }
        expect(name_issues).to be_empty
      end

      it 'accepts names with numbers and underscores' do
        metadata = valid_metadata.merge('name' => 'author42-my_module2')
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        name_issues = data['issues'].select { |i| i['field'] == 'name' }
        expect(name_issues).to be_empty
      end

      it 'reports an issue for an invalid name format' do
        metadata = valid_metadata.merge('name' => 'InvalidName')
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        name_issues = data['issues'].select { |i| i['field'] == 'name' }
        expect(name_issues).not_to be_empty
        expect(name_issues.first['message']).to match(/Invalid name format/)
      end

      it 'reports an issue for a name without a hyphen' do
        metadata = valid_metadata.merge('name' => 'nohyphen')
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        name_issues = data['issues'].select { |i| i['field'] == 'name' }
        expect(name_issues).not_to be_empty
      end

      it 'skips name validation when name is nil' do
        # Remove name key entirely; REQUIRED_FIELDS check will add an issue,
        # but validate_name should not add an additional one
        metadata = valid_metadata.except('name')
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        name_issues = data['issues'].select { |i| i['field'] == 'name' }
        # Only the required-field issue, not a format issue
        expect(name_issues.map { |i| i['message'] }).to all(match(/Required field/))
      end
    end

    # ── validate_version ───────────────────────────────────────────────────────

    context 'with validate_version' do
      it 'accepts a valid semver "1.2.3"' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        version_issues = data['issues'].select { |i| i['field'] == 'version' }
        expect(version_issues).to be_empty
      end

      it 'accepts a pre-release version "1.0.0-rc1"' do
        metadata = valid_metadata.merge('version' => '1.0.0-rc1')
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        version_issues = data['issues'].select { |i| i['field'] == 'version' }
        expect(version_issues).to be_empty
      end

      it 'reports an issue for an invalid version format' do
        metadata = valid_metadata.merge('version' => 'v1.0')
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        version_issues = data['issues'].select { |i| i['field'] == 'version' }
        expect(version_issues).not_to be_empty
        expect(version_issues.first['message']).to match(/Invalid version format/)
      end

      it 'skips version validation when version key is absent' do
        metadata = valid_metadata.except('version')
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        version_issues = data['issues'].select { |i| i['field'] == 'version' }
        expect(version_issues.map { |i| i['message'] }).to all(match(/Required field/))
      end
    end

    # ── validate_dependencies ──────────────────────────────────────────────────

    context 'with validate_dependencies: nil dependencies' do
      it 'performs no dependency check when dependencies key is absent' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        dep_issues = data['issues'].select { |i| i['field'].to_s.start_with?('depend') }
        expect(dep_issues).to be_empty
      end
    end

    context 'with validate_dependencies: not an array' do
      it 'reports an issue' do
        metadata = valid_metadata.merge('dependencies' => 'not-an-array')
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        dep_issue = data['issues'].find { |i| i['field'] == 'dependencies' }
        expect(dep_issue).not_to be_nil
        expect(dep_issue['message']).to match(/must be an array/)
      end
    end

    context 'with validate_dependencies: dependency without name' do
      it 'reports an issue for the nameless dependency' do
        metadata = valid_metadata.merge('dependencies' => [{ 'version_requirement' => '>= 1.0.0' }])
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        dep_issue = data['issues'].find { |i| i['field'] == 'dependencies[0]' }
        expect(dep_issue).not_to be_nil
        expect(dep_issue['message']).to match(/must have a name/)
      end
    end

    context 'with validate_dependencies: dependency without version_requirement' do
      it 'adds a warning for the unconstrained dependency' do
        metadata = valid_metadata.merge('dependencies' => [{ 'name' => 'puppetlabs-stdlib' }])
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        dep_warning = data['warnings'].find { |w| w['field'] == 'dependencies[0]' }
        expect(dep_warning).not_to be_nil
        expect(dep_warning['message']).to match(/no version constraint/)
      end
    end

    context 'with validate_dependencies: valid dependencies' do
      it 'produces no issues or dependency warnings for valid deps' do
        metadata = valid_metadata.merge('dependencies' => [
                                          { 'name' => 'puppetlabs-stdlib', 'version_requirement' => '>= 4.0.0 < 9.0.0' }
                                        ])
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        dep_issues = data['issues'].select { |i| i['field'].to_s.start_with?('depend') }
        dep_warnings = data['warnings'].select { |w| w['field'].to_s.start_with?('depend') }
        expect(dep_issues).to be_empty
        expect(dep_warnings).to be_empty
      end
    end

    # ── validate_os_support ────────────────────────────────────────────────────

    context 'with validate_os_support: nil (operatingsystem_support absent)' do
      it 'does not add the empty-array warning when operatingsystem_support is absent' do
        # validate_os_support returns early for nil, so the only warning about
        # this field comes from the recommended-fields check (different message).
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        os_warnings = data['warnings'].select { |w| w['field'] == 'operatingsystem_support' }
        content_warning = os_warnings.find { |w| w['message'].include?('No operating systems listed') }
        expect(content_warning).to be_nil
      end
    end

    context 'with validate_os_support: empty array' do
      it 'warns about no operating systems listed' do
        metadata = valid_metadata.merge('operatingsystem_support' => [])
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        os_warnings = data['warnings'].select { |w| w['field'] == 'operatingsystem_support' }
        expect(os_warnings).not_to be_empty
        expect(os_warnings.first['message']).to match(/No operating systems listed/)
      end
    end

    context 'with validate_os_support: non-empty array' do
      it 'does not warn when os_support has entries' do
        metadata = valid_metadata.merge('operatingsystem_support' => [
                                          { 'operatingsystem' => 'Debian', 'operatingsystemrelease' => ['12'] }
                                        ])
        result = described_class.call({ 'content' => JSON.generate(metadata) })
        data = JSON.parse(result[:content].first[:text])
        os_warnings = data['warnings'].select { |w| w['field'] == 'operatingsystem_support' }
        expect(os_warnings).to be_empty
      end
    end

    # ── response format ────────────────────────────────────────────────────────

    context 'when response format' do
      it 'returns a hash with a :content key' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        expect(result).to have_key(:content)
      end

      it 'content is an array with a text entry of type text' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        expect(result[:content]).to be_an(Array)
        expect(result[:content].first[:type]).to eq('text')
        expect(result[:content].first[:text]).to be_a(String)
      end

      it 'text is valid JSON' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        expect { JSON.parse(result[:content].first[:text]) }.not_to raise_error
      end

      it 'includes valid, module_name, version, issues, warnings, field_count' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        %w[valid module_name version issues warnings field_count].each do |key|
          expect(data).to have_key(key)
        end
      end

      it 'returns the correct field_count' do
        result = described_class.call({ 'content' => JSON.generate(valid_metadata) })
        data = JSON.parse(result[:content].first[:text])
        expect(data['field_count']).to eq(valid_metadata.keys.size)
      end
    end
  end
end
