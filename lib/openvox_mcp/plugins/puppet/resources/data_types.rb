# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Resources
        # Puppet type system reference.
        module DataTypes
          CORE_TYPES = {
            'String' => {
              description: 'A text string',
              parameters: 'String[min_length, max_length]',
              examples: ["String", "String[1]", "String[1, 255]"]
            },
            'Integer' => {
              description: 'An integer number',
              parameters: 'Integer[min, max]',
              examples: ["Integer", "Integer[0]", "Integer[0, 100]"]
            },
            'Float' => {
              description: 'A floating-point number',
              parameters: 'Float[min, max]',
              examples: ["Float", "Float[0.0, 1.0]"]
            },
            'Numeric' => {
              description: 'Integer or Float',
              parameters: 'Numeric[min, max]',
              examples: ["Numeric"]
            },
            'Boolean' => {
              description: 'True or false',
              parameters: 'Boolean',
              examples: ["Boolean"]
            },
            'Array' => {
              description: 'An ordered list',
              parameters: 'Array[element_type, min_size, max_size]',
              examples: ["Array", "Array[String]", "Array[String, 1]"]
            },
            'Hash' => {
              description: 'A key-value mapping',
              parameters: 'Hash[key_type, value_type, min_size, max_size]',
              examples: ["Hash", "Hash[String, Integer]"]
            },
            'Regexp' => {
              description: 'A regular expression',
              parameters: 'Regexp[pattern]',
              examples: ["Regexp", "Regexp[/^\\w+$/]"]
            },
            'Undef' => {
              description: 'The undefined/null value',
              parameters: 'Undef',
              examples: ["Undef"]
            },
            'Optional' => {
              description: 'A value that can be undef',
              parameters: 'Optional[type]',
              examples: ["Optional[String]", "Optional[Integer]"]
            },
            'Variant' => {
              description: 'One of several types',
              parameters: 'Variant[type1, type2, ...]',
              examples: ["Variant[String, Integer]", "Variant[Boolean, Enum['auto']]"]
            },
            'Enum' => {
              description: 'One of specific string values',
              parameters: "Enum['value1', 'value2', ...]",
              examples: ["Enum['present', 'absent']", "Enum['running', 'stopped']"]
            },
            'Pattern' => {
              description: 'String matching one of several patterns',
              parameters: 'Pattern[/regex1/, /regex2/, ...]',
              examples: ["Pattern[/^\\d+$/]"]
            },
            'Tuple' => {
              description: 'Fixed-length typed array',
              parameters: 'Tuple[type1, type2, ...]',
              examples: ["Tuple[String, Integer]"]
            },
            'Struct' => {
              description: 'Hash with specific key-value type constraints',
              parameters: "Struct[{'key' => type, ...}]",
              examples: ["Struct[{'name' => String, 'age' => Integer}]"]
            },
            'Sensitive' => {
              description: 'Wraps a value to prevent it from being logged',
              parameters: 'Sensitive[type]',
              examples: ["Sensitive[String]"]
            },
            'Type' => {
              description: 'A reference to a type',
              parameters: 'Type[type]',
              examples: ["Type[String]", "Type[Resource['file']]"]
            },
            'Callable' => {
              description: 'A callable (lambda/block)',
              parameters: 'Callable[param_types, return_type]',
              examples: ["Callable", "Callable[[String], Integer]"]
            },
            'Stdlib::Absolutepath' => {
              description: 'An absolute file path (stdlib)',
              parameters: 'Stdlib::Absolutepath',
              examples: ["Stdlib::Absolutepath"]
            },
            'Stdlib::Port' => {
              description: 'A valid port number 0-65535 (stdlib)',
              parameters: 'Stdlib::Port',
              examples: ["Stdlib::Port"]
            },
            'Stdlib::IP::Address' => {
              description: 'An IP address (stdlib)',
              parameters: 'Stdlib::IP::Address',
              examples: ["Stdlib::IP::Address", "Stdlib::IP::Address::V4", "Stdlib::IP::Address::V6"]
            }
          }.freeze

          class << self
            def register(server)
              server.register_resource(
                uri: 'openvox://puppet/data-types',
                name: 'Puppet Data Types',
                description: 'Puppet type system reference (core + common stdlib types)',
                mime_type: 'application/json'
              ) do
                { contents: generate }
              end
            end

            def generate
              JSON.pretty_generate({
                data_types: CORE_TYPES.map { |name, info| { name: name, **info } },
                count: CORE_TYPES.size,
                reference: 'https://www.puppet.com/docs/puppet/latest/lang_data_type.html'
              })
            end
          end
        end
      end
    end
  end
end
