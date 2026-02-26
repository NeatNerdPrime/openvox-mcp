# SPDX-License-Identifier: GPL-3.0-only
# SPDX-FileCopyrightText: 2026 OpenVox MCP Server Contributors
# frozen_string_literal: true

RSpec.describe OpenvoxMCP do
  it "has a version number" do
    expect(OpenvoxMCP::VERSION).not_to be_nil
  end
end
