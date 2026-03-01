# Vox Development Kit (VDK) Integration

**Labels**: feature, integration, discussion-needed
**Priority**: Medium
**Area**: Plugin Architecture / Developer Experience
**Status**: Open — identified during depth plugin design session (P3b)

## Summary

During the openvox-mcp-puppet design session, the concept of a Vox Development Kit (VDK) was identified as a future integration point. VDK would provide a standardized development environment for Puppet module authors, similar to PDK but aligned with the OpenVox ecosystem.

## Context

The P3b decision (Puppet presence: binary OR container) established that the MCP plugin requires a Puppet installation to function. Currently, this means either:

1. A locally installed Puppet binary
2. A container (e.g., voxbox)

VDK would provide a third, more streamlined option — a purpose-built development kit that bundles the Puppet runtime, testing tools, and MCP integration in a single installable package.

## Questions for community discussion

1. Should VDK be a separate project or part of the OpenVox distribution?
2. What should VDK bundle? (Puppet runtime, puppet-lint, rspec-puppet, beaker, MCP plugin)
3. How does VDK relate to the existing PDK? Fork, clean-room, or wrapper?
4. Should the MCP plugin auto-detect VDK presence and configure itself accordingly?
5. What platforms should VDK target? (Linux, macOS, Windows, containers)

## Current decision

VDK is deferred to post-v1. The current approach (binary OR container) is sufficient for v1. VDK integration is a roadmap item.

## Related

- P1b: Puppet installation required
- P3b: Binary OR container flexibility
- Voxbox container setup (`docs/voxbox-setup.md`)
