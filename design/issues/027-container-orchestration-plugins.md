# Design Issue #027: Container Orchestration Plugins

**Status**: Brainstorm — Community vote required
**Origin**: S6c decision (openvox-mcp-server design session, 2026-03-02)
**Type**: Kickoff brainfart idea

---

## Context

During the server plugin design (S6c), the question arose whether Helm chart
validation should be included in `openvox-mcp-server`. The decision was to
**defer container orchestration to dedicated plugins** and let the community
vote on priority and scope.

## Idea

Create dedicated MCP plugins for container orchestration platforms used in
Puppet/OpenVox infrastructure deployments:

| Potential Plugin | Platform | Scope |
|-----------------|----------|-------|
| `openvox-mcp-kubernetes` | Kubernetes + Helm | Chart validation, values.yaml schemas, deployment status, pod health |
| `openvox-mcp-openshift` | OpenShift | OKD/OpenShift-specific operators, routes, build configs |
| `openvox-mcp-docker` | Docker / Docker Compose | Compose file validation, container health, volume mounts |
| `openvox-mcp-podman` | Podman / Quadlet | Quadlet unit files, pod definitions, rootless configuration |
| `openvox-mcp-talos` | Talos Linux | Machine config validation, cluster management |

## Questions for Community

1. **Priority**: Which platforms should be built first?
2. **Scope**: Should each platform be its own plugin, or group related ones (e.g., Docker + Podman)?
3. **Overlap**: How much Puppet-specific vs platform-generic tooling? (e.g., validating Puppet in k8s vs general k8s tooling)
4. **Maintainership**: Who would maintain platform-specific plugins? Domain expertise required.
5. **Value**: Is MCP the right interface for container orchestration, or are existing CLI tools sufficient?

## Relationship to Server Plugin

The `openvox-mcp-server` plugin handles basic container **detection** (S6a/S6b):
- Detects if Puppet Server runs in a container vs bare-metal
- Adapts config validation paths for containerized deployments
- Does NOT validate the container orchestration layer itself

---

*Created: 2026-03-02*
*Decision: Community vote required before any implementation*
