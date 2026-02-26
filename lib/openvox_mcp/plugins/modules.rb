# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require_relative 'modules/tools/validate_metadata'
require_relative 'modules/tools/check_module_structure'
require_relative 'modules/tools/get_module_info'
require_relative 'modules/tools/migration_guide'

module OpenvoxMCP
  module Plugins
    # Voxpupuli module development depth plugin
    #
    # Provides tools for working with Puppet modules, following Voxpupuli
    # standards and best practices.
    module Modules
      PLUGIN_NAME = 'modules'
      PLUGIN_VERSION = '0.1.0'

      class << self
        def register(server)
          register_tools(server)
          register_resources(server)
        end

        def available?
          # Always available for module development
          true
        end

        private

        def register_tools(server)
          Tools::ValidateMetadata.register(server)
          Tools::CheckModuleStructure.register(server)
          Tools::GetModuleInfo.register(server)
          Tools::MigrationGuide.register(server)
        end

        def register_resources(server)
          server.register_resource(
            uri: 'openvox://modules/voxpupuli-standards',
            name: 'Voxpupuli Module Standards',
            description: 'Standards and conventions for Voxpupuli modules',
            mime_type: 'text/markdown'
          ) do
            { contents: voxpupuli_standards_content }
          end

          server.register_resource(
            uri: 'openvox://modules/metadata-schema',
            name: 'Module Metadata Schema',
            description: 'JSON schema for metadata.json',
            mime_type: 'application/json'
          ) do
            { contents: JSON.pretty_generate(metadata_schema) }
          end

          server.register_resource(
            uri: 'openvox://modules/migration-checklist',
            name: 'Module Migration Checklist',
            description: 'Checklist for migrating modules to Voxpupuli',
            mime_type: 'text/markdown'
          ) do
            { contents: migration_checklist_content }
          end
        end

        def voxpupuli_standards_content
          <<~MARKDOWN
            # Voxpupuli Module Standards

            ## Module Naming

            - Format: `puppet-<name>` (repository) / `<namespace>-<name>` (Forge)
            - Lowercase with hyphens for repo, underscores for class names
            - No `puppet` prefix in class names

            ## Required Files

            | File | Purpose |
            |------|---------|
            | `metadata.json` | Module metadata (name, version, dependencies) |
            | `README.md` | Documentation |
            | `CHANGELOG.md` | Version history |
            | `LICENSE` | License file (Apache-2.0 for Voxpupuli) |
            | `CONTRIBUTING.md` | Contribution guidelines |
            | `Gemfile` | Ruby dependencies |
            | `Rakefile` | Rake tasks |
            | `.rubocop.yml` | RuboCop configuration |
            | `.puppet-lint.rc` | puppet-lint configuration |

            ## Directory Structure

            ```
            puppet-mymodule/
            ├── manifests/
            │   └── init.pp
            ├── files/
            ├── templates/
            ├── lib/
            │   ├── puppet/
            │   │   ├── functions/
            │   │   └── provider/
            │   └── facter/
            ├── types/
            ├── spec/
            │   ├── classes/
            │   ├── defines/
            │   └── spec_helper.rb
            ├── data/
            └── examples/
            ```

            ## Testing Requirements

            - Unit tests with rspec-puppet
            - Acceptance tests with Litmus (preferred) or Beaker
            - Minimum 80% coverage
            - All tests must pass on supported platforms

            ## CI/CD

            Voxpupuli uses GitHub Actions with standard workflows:
            - `spec.yml` - Unit tests
            - `acceptance.yml` - Acceptance tests
            - `release.yml` - Forge publication

            ## Version Support

            - Support current Puppet versions (check puppet_metadata)
            - Follow semantic versioning
            - Document breaking changes

            See: https://voxpupuli.org/docs/
          MARKDOWN
        end

        def metadata_schema
          {
            '$schema' => 'http://json-schema.org/draft-07/schema#',
            type: 'object',
            required: %w[name version author license summary source],
            properties: {
              name: {
                type: 'string',
                pattern: '^[a-z][a-z0-9_]*-[a-z][a-z0-9_]*$'
              },
              version: {
                type: 'string',
                pattern: '^\d+\.\d+\.\d+$'
              },
              author: { type: 'string' },
              license: { type: 'string' },
              summary: { type: 'string', maxLength: 144 },
              source: { type: 'string', format: 'uri' },
              project_page: { type: 'string', format: 'uri' },
              issues_url: { type: 'string', format: 'uri' },
              dependencies: {
                type: 'array',
                items: {
                  type: 'object',
                  required: ['name'],
                  properties: {
                    name: { type: 'string' },
                    version_requirement: { type: 'string' }
                  }
                }
              },
              operatingsystem_support: {
                type: 'array',
                items: {
                  type: 'object',
                  properties: {
                    operatingsystem: { type: 'string' },
                    operatingsystemrelease: {
                      type: 'array',
                      items: { type: 'string' }
                    }
                  }
                }
              },
              requirements: {
                type: 'array',
                items: {
                  type: 'object',
                  properties: {
                    name: { type: 'string' },
                    version_requirement: { type: 'string' }
                  }
                }
              }
            }
          }
        end

        def migration_checklist_content
          <<~MARKDOWN
            # Module Migration Checklist

            ## Pre-Migration

            - [ ] Module is open source with compatible license
            - [ ] Original author consents to transfer
            - [ ] No conflicts with existing Voxpupuli modules
            - [ ] Module has active maintenance need

            ## Technical Requirements

            - [ ] `metadata.json` follows Voxpupuli format
            - [ ] Dependencies are on Forge or Voxpupuli
            - [ ] Tests exist and pass
            - [ ] No proprietary or closed-source dependencies
            - [ ] Documentation is up to date

            ## Migration Steps

            1. Fork repository to voxpupuli organization
            2. Update `metadata.json` (author, source, issues_url)
            3. Add Voxpupuli standard files (CONTRIBUTING.md, etc.)
            4. Update CI configuration to Voxpupuli standards
            5. Add to Forge under voxpupuli namespace
            6. Update README with new location

            ## Post-Migration

            - [ ] Original repository archived with redirect
            - [ ] Forge module points to new repository
            - [ ] CI pipelines working
            - [ ] Maintainer access configured

            ## AI-Assisted Migration

            When using AI tools for migration:

            1. All changes must have AI disclosure trailers
            2. Human review required for all PRs
            3. No modifications to LICENSE without human approval
            4. AI tools cannot create Forge releases

            See: AI_POLICY.md Section E (Scope Limitations)
          MARKDOWN
        end
      end
    end
  end
end
