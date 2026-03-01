# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'json'

module OpenvoxMCP
  module Plugins
    module Puppet
      module Resources
        # Built-in + custom function reference.
        module Functions
          # Core Puppet functions (stable across 7.x-8.x per P8b research)
          CORE_FUNCTIONS = {
            'alert' => { signature: 'alert(String $message)', description: 'Logs a message at alert level' },
            'assert_type' => { signature: 'assert_type(Type $type, Any $value)', description: 'Asserts value matches type' },
            'contain' => { signature: 'contain(String *$classnames)', description: 'Contains classes within current class' },
            'create_resources' => { signature: 'create_resources(String $type, Hash $resources)', description: 'Creates resources from a hash' },
            'debug' => { signature: 'debug(String $message)', description: 'Logs a message at debug level' },
            'defined' => { signature: 'defined(Type $type_or_name)', description: 'Checks if a resource or class is defined' },
            'each' => { signature: 'each(Iterable $collection) |$item| { }', description: 'Iterates over a collection' },
            'emerg' => { signature: 'emerg(String $message)', description: 'Logs a message at emergency level' },
            'epp' => { signature: 'epp(String $template, Hash $params)', description: 'Evaluates an EPP template' },
            'err' => { signature: 'err(String $message)', description: 'Logs a message at error level' },
            'fail' => { signature: 'fail(String $message)', description: 'Fails catalog compilation with message' },
            'file' => { signature: 'file(String *$paths)', description: 'Loads file content from modules' },
            'filter' => { signature: 'filter(Iterable $collection) |$item| { }', description: 'Filters a collection' },
            'fqdn_rand' => { signature: 'fqdn_rand(Integer $max)', description: 'Generates FQDN-based random number' },
            'hiera_include' => { signature: 'hiera_include(String $key)', description: 'DEPRECATED: Use lookup() instead' },
            'include' => { signature: 'include(String *$classnames)', description: 'Includes classes in catalog' },
            'info' => { signature: 'info(String $message)', description: 'Logs a message at info level' },
            'inline_epp' => { signature: 'inline_epp(String $template, Hash $params)', description: 'Evaluates inline EPP string' },
            'inline_template' => { signature: 'inline_template(String $template)', description: 'Evaluates inline ERB template' },
            'lookup' => { signature: 'lookup(String $key, Optional[Type] $type, Optional[String] $merge)', description: 'Looks up data via Hiera' },
            'map' => { signature: 'map(Iterable $collection) |$item| { }', description: 'Transforms collection elements' },
            'match' => { signature: 'match(String $string, Pattern $pattern)', description: 'Matches string against pattern' },
            'new' => { signature: 'new(Type $type, Any *$args)', description: 'Creates new instance of type' },
            'notice' => { signature: 'notice(String $message)', description: 'Logs a message at notice level' },
            'realize' => { signature: 'realize(Resource *$resources)', description: 'Realizes virtual resources' },
            'reduce' => { signature: 'reduce(Iterable $collection, Any $memo) |$memo, $item| { }', description: 'Reduces collection to single value' },
            'regsubst' => { signature: 'regsubst(String $target, String $pattern, String $replacement)', description: 'Regex substitution' },
            'require' => { signature: 'require(String *$classnames)', description: 'Requires classes (include + ordering)' },
            'slice' => { signature: 'slice(Array $array, Integer $size) |$slice| { }', description: 'Iterates array in slices' },
            'split' => { signature: 'split(String $string, String $pattern)', description: 'Splits string by pattern' },
            'sprintf' => { signature: 'sprintf(String $format, Any *$args)', description: 'Formats string with arguments' },
            'tag' => { signature: 'tag(String *$tags)', description: 'Adds tags to current scope' },
            'tagged' => { signature: 'tagged(String $tag)', description: 'Checks if current scope has tag' },
            'template' => { signature: 'template(String *$paths)', description: 'Evaluates ERB template from module' },
            'type_of' => { signature: 'type_of(Any $value)', description: 'Returns the type of a value' },
            'versioncmp' => { signature: 'versioncmp(String $a, String $b)', description: 'Compares version strings' },
            'warning' => { signature: 'warning(String $message)', description: 'Logs a message at warning level' },
            'with' => { signature: 'with(Any *$args) |*$params| { }', description: 'Calls lambda with arguments' }
          }.freeze

          class << self
            def register(server)
              server.register_resource(
                uri: 'openvox://puppet/functions',
                name: 'Puppet Functions',
                description: 'Built-in and core Puppet function reference',
                mime_type: 'application/json'
              ) do
                { contents: generate }
              end
            end

            def generate
              JSON.pretty_generate({
                functions: CORE_FUNCTIONS.map { |name, info| { name: name, **info } },
                count: CORE_FUNCTIONS.size,
                note: 'Core built-in functions. Module functions are discoverable at runtime.',
                reference: 'https://www.puppet.com/docs/puppet/latest/function.html'
              })
            end
          end
        end
      end
    end
  end
end
