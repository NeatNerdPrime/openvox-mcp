# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

require 'spec_helper'

RSpec.describe OpenvoxMCP::Plugins::Puppet::PuppetPresence do
  before { described_class.reset! }

  after { described_class.reset! }

  describe '.available?' do
    it 'returns boolean' do
      expect(described_class.available?).to be(true).or be(false)
    end
  end

  describe '.binary_available?' do
    it 'returns boolean' do
      expect(described_class.binary_available?).to be(true).or be(false)
    end
  end

  describe '.container_available?' do
    it 'returns boolean' do
      expect(described_class.container_available?).to be(true).or be(false)
    end
  end

  describe '.ensure!' do
    context 'when puppet is not available' do
      before do
        allow(described_class).to receive(:available?).and_return(false)
      end

      it 'raises PuppetNotFoundError' do
        expect { described_class.ensure! }.to raise_error(
          OpenvoxMCP::Plugins::Puppet::PuppetPresence::PuppetNotFoundError
        )
      end
    end

    context 'when puppet is available' do
      before do
        allow(described_class).to receive(:available?).and_return(true)
      end

      it 'does not raise' do
        expect { described_class.ensure! }.not_to raise_error
      end
    end
  end

  describe '.status' do
    it 'returns a status hash' do
      status = described_class.status
      expect(status).to include(:available, :mode, :puppet_command)
      expect(status[:mode]).to be_a(Symbol)
    end
  end

  describe '.reset!' do
    it 'clears cached state' do
      described_class.available?
      described_class.reset!
      # After reset, the next call should re-detect
      expect { described_class.available? }.not_to raise_error
    end
  end
end
