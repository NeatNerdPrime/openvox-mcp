# r10k Environment Awareness — Plugin Placement

**Labels**: feature, architecture, discussion-needed, puppet-plugin, server-plugin
**Priority**: Medium
**Area**: Cross-plugin / Environment Management
**Status**: Open — conservative decision made (P5b), community input requested

## Summary

The P5b design decision chose a conservative "Puppetfile-only" approach for v1
of the puppet plugin. This issue requests community input on:

1. Whether environment awareness should be added in a future version
2. Which plugin should own environment-related functionality
3. How deep the integration with r10k should go

## Context

r10k manages Puppet environments by deploying modules from a Puppetfile.
This intersects with the MCP ecosystem in several ways:

| Capability | Description | Plugin candidate |
|------------|-------------|------------------|
| Puppetfile validation | Syntax, dependency resolution, version checks | puppet (decided: v1) |
| Environment structure | Understanding deployed modules and versions | puppet or server |
| Environment deployment | Triggering r10k deploys, checking status | server |
| Environment diff | Comparing environments (e.g., dev vs prod) | server |
| Module version drift | Detecting version mismatches across environments | server |

## Current Decision (v1)

- **Puppetfile-only** in the puppet plugin (`puppet/check_dependencies`)
- No environment awareness
- No r10k interaction

## Options for Future Versions

### Option A: Puppetfile + environment awareness in puppet plugin

The puppet plugin understands the deployed environment structure (which modules
are present, their versions) to provide richer context during development.

**Pro**: Developer can ask "is the module I'm writing compatible with what's
deployed?" without switching to the server plugin.

**Con**: Requires access to the environment directory, which may be on a
different host (the Puppet server).

### Option B: Environment awareness in server plugin only

The server plugin owns all environment-related functionality. The puppet plugin
only validates Puppetfiles.

**Pro**: Clean separation — puppet = development, server = deployment.

**Con**: Developer workflow requires two plugins for full picture.

### Option C: Shared concern with clear boundary

Puppetfile validation and local environment structure in puppet plugin.
Remote environment management (deploy, diff, drift) in server plugin.

**Pro**: Best of both — developer gets local awareness, operator gets
remote management.

**Con**: Boundary may be blurry in practice.

## Project Lead's Inclination

Hugo's initial inclination is that deployments belong in `openvox-mcp-server`,
not in the puppet plugin. The puppet plugin should focus on development-time
concerns.

## Community Discussion Points

1. **Where does the boundary lie?** Is a Puppetfile a development concern
   (puppet plugin) or a deployment concern (server plugin)?

2. **Local vs remote environments**: Should the puppet plugin understand
   locally checked-out environments (e.g., a control repo clone), even if
   it doesn't touch remote/deployed environments?

3. **r10k alternatives**: Some sites use Code Manager (Perforce) or custom
   deployment scripts instead of r10k. Should environment awareness be
   r10k-specific or tool-agnostic?

4. **Control repo testing**: onceover tests control repos. Should the MCP
   plugin integrate with onceover, or provide its own control repo
   validation?

## Related

- P5b: r10k handling (Puppetfile-only for v1)
- P5c: Hiera placement (split by concern — precedent for cross-plugin decisions)
- onceover: Control repo testing tool (Voxpupuli)
- Issue #016: VDK Integration (development environment)
