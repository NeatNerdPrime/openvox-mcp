# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins do
  # Preserve and restore the registry around every example to prevent pollution.
  before { @original_registry = described_class.registry.dup }
  after  { described_class.instance_variable_set(:@registry, @original_registry) }

  # ---------------------------------------------------------------------------
  # Helpers
  # ---------------------------------------------------------------------------

  # A plain double (not instance_double) because the plugin code calls
  # register_tool / register_resource which are not declared on MCP::Server's
  # class definition (they are handled via method_missing in the server wrapper).
  # verify_partial_doubles is ON, but plain doubles are not verified.
  def build_server_double
    dbl = double('MCP::Server') # rubocop:disable RSpec/VerifiedDoubles
    allow(dbl).to receive(:register_tool)
    allow(dbl).to receive(:register_resource)
    allow(dbl).to receive(:define_tool)
    allow(dbl).to receive(:define_prompt)
    allow(dbl).to receive(:tools).and_return([])
    allow(dbl).to receive(:resources).and_return([])
    dbl
  end

  # A minimal plugin class that records whether .register was called.
  def build_plugin_class
    Class.new(described_class::Base) do
      @registered = false
      class << self
        attr_reader :registered

        def register(_server)
          @registered = true
        end
      end
    end
  end

  # ---------------------------------------------------------------------------
  # .register / .registry
  # ---------------------------------------------------------------------------

  describe '.register' do
    it 'adds the plugin class to the registry under the given name' do
      plugin_class = build_plugin_class
      described_class.register(:test_plugin, plugin_class)
      expect(described_class.registry[:test_plugin]).to eq(plugin_class)
    end

    it 'converts a string name to a symbol key' do
      plugin_class = build_plugin_class
      described_class.register('string_name', plugin_class)
      expect(described_class.registry[:string_name]).to eq(plugin_class)
    end

    it 'overwrites an existing registration for the same name' do
      first_class  = build_plugin_class
      second_class = build_plugin_class
      described_class.register(:overwrite_me, first_class)
      described_class.register(:overwrite_me, second_class)
      expect(described_class.registry[:overwrite_me]).to eq(second_class)
    end
  end

  # ---------------------------------------------------------------------------
  # .available?
  # ---------------------------------------------------------------------------

  describe '.available?' do
    context 'when the plugin is in the registry' do
      it 'returns true without checking gem availability' do
        plugin_class = build_plugin_class
        described_class.register(:my_registered, plugin_class)
        expect(described_class.available?(:my_registered)).to be(true)
      end
    end

    context 'when the plugin is NOT in the registry but the gem is installed' do
      it 'returns true' do
        allow(Gem::Specification).to receive(:find_by_name)
          .with('openvox-mcp-gem_only')
          .and_return(double('spec')) # rubocop:disable RSpec/VerifiedDoubles
        expect(described_class.available?(:gem_only)).to be(true)
      end
    end

    context 'when neither the registry nor the gem is available' do
      it 'returns false' do
        allow(Gem::Specification).to receive(:find_by_name)
          .with('openvox-mcp-totally_absent')
          .and_raise(Gem::MissingSpecError.new('openvox-mcp-totally_absent', Gem::Requirement.default))
        expect(described_class.available?(:totally_absent)).to be(false)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # .load_plugin
  # ---------------------------------------------------------------------------

  describe '.load_plugin' do
    let(:server) { build_server_double }

    context 'when the plugin is in the registry' do
      it 'calls .register on the plugin class and returns true' do
        plugin_class = build_plugin_class
        described_class.register(:from_registry, plugin_class)
        result = described_class.load_plugin(server, :from_registry)
        expect(result).to be(true)
        expect(plugin_class.registered).to be(true)
      end

      it 'does not attempt to require a gem' do
        plugin_class = build_plugin_class
        described_class.register(:no_require, plugin_class)
        # We should never hit the require path when plugin is registered
        expect(described_class).not_to receive(:require)
        described_class.load_plugin(server, :no_require)
      end
    end

    context 'when the plugin is NOT in the registry' do
      it 'returns false on LoadError' do
        allow(described_class).to receive(:require).and_raise(LoadError, 'no such file')
        result = described_class.load_plugin(server, :missing_gem)
        expect(result).to be(false)
      end

      it 'returns false on NameError' do
        allow(described_class).to receive(:require).and_return(true)
        allow(OpenvoxMCP::Plugins).to receive(:const_get).and_raise(NameError, 'uninitialized')
        result = described_class.load_plugin(server, :bad_constant)
        expect(result).to be(false)
      end

      it 'builds the gem name from the plugin name (tr hyphens to underscores)' do
        required_name = nil
        allow(described_class).to receive(:require) do |gem_name|
          required_name = gem_name
          raise LoadError
        end
        described_class.load_plugin(server, :myplugin)
        expect(required_name).to eq('openvox_mcp_myplugin')
      end
    end

    context 'with DEBUG env var set' do
      around do |example|
        old = ENV.fetch('DEBUG', nil)
        ENV['DEBUG'] = '1'
        example.run
        ENV['DEBUG'] = old
      end

      it 'emits a warning to stderr on successful registry load' do
        plugin_class = build_plugin_class
        described_class.register(:debug_plugin, plugin_class)
        expect { described_class.load_plugin(server, :debug_plugin) }.to output(/Plugin loaded/).to_stderr
      end

      it 'emits a warning to stderr on LoadError' do
        allow(described_class).to receive(:require).and_raise(LoadError, 'no such file')
        expect { described_class.load_plugin(server, :debug_missing) }.to output(/Plugin not found/).to_stderr
      end

      it 'emits a warning to stderr on NameError' do
        allow(described_class).to receive(:require).and_return(true)
        allow(OpenvoxMCP::Plugins).to receive(:const_get).and_raise(NameError, 'no constant')
        expect { described_class.load_plugin(server, :debug_name_error) }.to output(/Plugin load error/).to_stderr
      end
    end
  end

  # ---------------------------------------------------------------------------
  # .load_all
  # ---------------------------------------------------------------------------

  describe '.load_all' do
    let(:server) { build_server_double }

    it 'loads each explicitly requested plugin by name' do
      plugin_a = build_plugin_class
      plugin_b = build_plugin_class
      described_class.register(:alpha, plugin_a)
      described_class.register(:beta,  plugin_b)

      allow(described_class).to receive(:discover_plugin_gems).and_return([])

      described_class.load_all(server, [:alpha, :beta])

      expect(plugin_a.registered).to be(true)
      expect(plugin_b.registered).to be(true)
    end

    it 'also loads discovered plugins not in the explicit list' do
      discovered_plugin = build_plugin_class
      described_class.register(:discovered, discovered_plugin)

      allow(described_class).to receive(:discover_plugin_gems).and_return([:discovered])

      described_class.load_all(server, [])

      expect(discovered_plugin.registered).to be(true)
    end

    it 'deduplicates plugins that appear in both explicit and discovered lists' do
      plugin = build_plugin_class
      described_class.register(:duplicate, plugin)

      allow(described_class).to receive(:discover_plugin_gems).and_return([:duplicate])

      expect(described_class).to receive(:load_plugin).with(server, :duplicate).once.and_call_original

      described_class.load_all(server, [:duplicate])
    end

    it 'accepts plugin names as strings and converts them to symbols' do
      plugin = build_plugin_class
      described_class.register(:stringname, plugin)
      allow(described_class).to receive(:discover_plugin_gems).and_return([])

      described_class.load_all(server, ['stringname'])
      expect(plugin.registered).to be(true)
    end

    it 'handles empty plugin list gracefully' do
      allow(described_class).to receive(:discover_plugin_gems).and_return([])
      expect { described_class.load_all(server, []) }.not_to raise_error
    end
  end

  # ---------------------------------------------------------------------------
  # .discover_plugin_gems
  # ---------------------------------------------------------------------------

  describe '.discover_plugin_gems' do
    it 'returns plugin names for gems matching openvox-mcp-*' do
      fake_spec = instance_double(Gem::Specification, name: 'openvox-mcp-puppet')
      allow(Gem::Specification).to receive(:each).and_yield(fake_spec)

      result = described_class.discover_plugin_gems
      expect(result).to include(:puppet)
    end

    it 'ignores the openvox-mcp gem itself' do
      self_spec = instance_double(Gem::Specification, name: 'openvox-mcp')
      allow(Gem::Specification).to receive(:each).and_yield(self_spec)

      result = described_class.discover_plugin_gems
      expect(result).to be_empty
    end

    it 'returns an empty array and does not raise on StandardError' do
      allow(Gem::Specification).to receive(:each).and_raise(StandardError, 'rubygems broken')
      expect { described_class.discover_plugin_gems }.not_to raise_error
      expect(described_class.discover_plugin_gems).to eq([])
    end

    it 'discovers multiple plugin gems in one pass' do
      specs = [
        instance_double(Gem::Specification, name: 'openvox-mcp-puppet'),
        instance_double(Gem::Specification, name: 'openvox-mcp-bolt'),
        instance_double(Gem::Specification, name: 'unrelated-gem')
      ]
      allow(Gem::Specification).to receive(:each) do |&block|
        specs.each(&block)
      end

      result = described_class.discover_plugin_gems
      expect(result).to contain_exactly(:puppet, :bolt)
    end

    it 'emits a warning in DEBUG mode when StandardError occurs' do
      allow(Gem::Specification).to receive(:each).and_raise(StandardError, 'failure')
      old = ENV.fetch('DEBUG', nil)
      ENV['DEBUG'] = '1'
      expect { described_class.discover_plugin_gems }.to output(/Plugin discovery failed/).to_stderr
      ENV['DEBUG'] = old
    end
  end

  # ---------------------------------------------------------------------------
  # gem_available? (private)
  # ---------------------------------------------------------------------------

  describe '#gem_available?' do
    it 'returns true when the gem is found' do
      allow(Gem::Specification).to receive(:find_by_name)
        .with('openvox-mcp-existing')
        .and_return(double('spec')) # rubocop:disable RSpec/VerifiedDoubles
      expect(described_class.send(:gem_available?, :existing)).to be(true)
    end

    it 'returns false when the gem raises MissingSpecError' do
      allow(Gem::Specification).to receive(:find_by_name)
        .with('openvox-mcp-nonexistent')
        .and_raise(Gem::MissingSpecError.new('openvox-mcp-nonexistent', Gem::Requirement.default))
      expect(described_class.send(:gem_available?, :nonexistent)).to be(false)
    end
  end

  # ---------------------------------------------------------------------------
  # Built-in plugin registrations
  # ---------------------------------------------------------------------------

  describe 'built-in registrations' do
    it 'has :server registered as Plugins::Server' do
      expect(described_class.registry[:server]).to eq(OpenvoxMCP::Plugins::Server)
    end

    it 'has :modules registered as Plugins::Modules' do
      expect(described_class.registry[:modules]).to eq(OpenvoxMCP::Plugins::Modules)
    end
  end
end

# ---------------------------------------------------------------------------
# Plugins::Base — separate top-level describe to avoid inheriting the
# registry before/after hooks from the OpenvoxMCP::Plugins context above.
# ---------------------------------------------------------------------------
RSpec.describe OpenvoxMCP::Plugins::Base do
  describe '.register' do
    it 'raises NotImplementedError' do
      expect { described_class.register(double('server')) } # rubocop:disable RSpec/VerifiedDoubles
        .to raise_error(NotImplementedError, /Plugins must implement/)
    end
  end

  describe '.plugin_name' do
    it 'returns the snake_case version of the class name' do
      # Base class: last segment is "Base" → "base"
      expect(described_class.plugin_name).to eq('base')
    end

    it 'converts multi-word CamelCase names correctly' do
      klass = Class.new(described_class)
      stub_const('OpenvoxMCP::Plugins::MyPlugin', klass)
      expect(klass.plugin_name).to eq('my_plugin')
    end
  end

  describe '.version' do
    it "returns '0.1.0'" do
      expect(described_class.version).to eq('0.1.0')
    end
  end

  describe '.description' do
    it 'returns the default description string' do
      expect(described_class.description).to eq('An OpenVox MCP plugin')
    end
  end
end
