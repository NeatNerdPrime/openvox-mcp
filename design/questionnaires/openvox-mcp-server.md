# openvox-mcp-server — Design Questionnaire

**Status**: PENDING — awaiting design session
**Plugin Type**: Depth plugin for OpenVox/Puppet Server infrastructure
**Inherits From**: openvox-mcp (core governance always loaded)

---

## Overview

This questionnaire guides the design of the `openvox-mcp-server` depth plugin.
The plugin provides tools for AI assistants working with OpenVox/Puppet Server
infrastructure, including PuppetDB, Code Manager, and containerized deployments.

---

## S1: Tool Scope

**Question**: Which server infrastructure tools should this plugin provide?

### Proposed Tool Categories

| Category | Description | Priority |
|----------|-------------|----------|
| Puppetfile Validation | Module declaration syntax and dependencies | High |
| Environment Structure | Directory layout validation | High |
| Hiera Configuration | Hierarchy and data validation | High |
| Server Configuration | Safe config key reference | Medium |
| Certificate Management | CA and cert guidance | Medium |
| PuppetDB Queries | PQL syntax validation | Medium |
| Code Manager | Deployment workflow | Low |
| Orchestrator | Task/plan deployment | Low |

### Sub-questions

- **S1a**: Should PuppetDB query tools execute queries or only validate syntax?
- **S1b**: How should certificate-related tools handle security (read-only, no secrets)?
- **S1c**: Should Code Manager tools support both open-source and PE workflows?

---

## S2: Resource Types

**Question**: What resources should the plugin expose?

### Proposed Resources

| URI Pattern | Description |
|-------------|-------------|
| `openvox://server/config-reference` | Server configuration keys reference |
| `openvox://server/hiera-schema` | Hiera 5 configuration schema |
| `openvox://server/environment-layout` | Standard environment structure |
| `openvox://server/puppetfile-format` | Puppetfile syntax reference |
| `openvox://server/pql-reference` | PuppetDB Query Language reference |
| `openvox://server/api-endpoints` | Server API documentation |

### Sub-questions

- **S2a**: Should config reference include PE-only settings (documented as such)?
- **S2b**: Should API endpoint docs include authentication requirements?
- **S2c**: How should version-specific config options be handled?

---

## S3: Environment Management

**Question**: How should the plugin handle Puppet environments?

### Environment Patterns

| Pattern | Description | Support |
|---------|-------------|---------|
| Directory environments | Standard layout | Full |
| r10k managed | Puppetfile-based | Full |
| Code Manager | PE deployment | Limited |
| Dynamic environments | Branch-based | Documentation |

### Sub-questions

- **S3a**: Should the plugin validate r10k.yaml configuration?
- **S3b**: How should environment caching be handled in validation?
- **S3c**: Should branch-to-environment mapping be configurable?

---

## S4: Hiera Integration

**Question**: How deep should Hiera support go?

### Hiera Validation Levels

| Level | Description | Complexity |
|-------|-------------|------------|
| 1. Syntax | YAML/JSON validity | Low |
| 2. Structure | hiera.yaml schema compliance | Medium |
| 3. Hierarchy | Layer resolution validation | Medium |
| 4. Data | Value type checking | High |
| 5. Lookups | Key existence verification | High |

### Sub-questions

- **S4a**: Should eyaml encrypted values be validated (structure, not decrypted)?
- **S4b**: How should custom Hiera backends be handled?
- **S4c**: Should lookup simulation be available (without actual data access)?

---

## S5: PuppetDB Integration

**Question**: What PuppetDB functionality should be exposed?

### PuppetDB Features

| Feature | Use Case | Security Consideration |
|---------|----------|------------------------|
| PQL validation | Query syntax checking | None |
| Schema reference | Field documentation | None |
| Query examples | Common query patterns | None |
| Live queries | Data retrieval | Sensitive data exposure |
| Fact retrieval | Node fact access | PII in facts |

### Sub-questions

- **S5a**: Should live PuppetDB queries be supported or only validation?
- **S5b**: How should fact data be handled (PII stripping, deny-list)?
- **S5c**: Should query results be cached or always live?

---

## S6: Container Support

**Question**: How should containerized deployments be supported?

### Container Platforms

| Platform | Description | Priority |
|----------|-------------|----------|
| Voxbox | Development container | High |
| OpenVox containers | Official images | High |
| Custom containers | User-built images | Medium |
| Kubernetes | Helm chart validation | Low |

### Sub-questions

- **S6a**: Should the plugin provide container-specific configuration guidance?
- **S6b**: How should the plugin detect containerized vs bare-metal deployments?
- **S6c**: Should Helm chart validation be included or separate plugin?

---

## S7: Security Boundaries

**Question**: What security restrictions apply to server tools?

### Sensitive Areas

| Area | Access Level | Rationale |
|------|--------------|-----------|
| CA private keys | Forbidden | Cryptographic material |
| Node certificates | Forbidden | Identity material |
| autosign.conf | Read-only | Security policy |
| auth.conf | Read-only | Authorization rules |
| PuppetDB SSL | Forbidden | Connection secrets |
| Bolt inventory | Forbidden | Contains credentials |

### Sub-questions

- **S7a**: Should the plugin have a server-specific deny-list extension?
- **S7b**: How should API token handling be documented (never in code)?
- **S7c**: Should the plugin warn about insecure configurations?

---

## S8: Documentation

**Question**: What documentation should the plugin provide?

### Documentation Deliverables

| Document | Purpose |
|----------|---------|
| `README.md` | Plugin overview, installation, quick start |
| `docs/tools.md` | Complete tool reference |
| `docs/resources.md` | Resource URI reference |
| `docs/puppetdb.md` | PuppetDB integration guide |
| `docs/hiera.md` | Hiera configuration guide |
| `docs/containers.md` | Container deployment guide |
| `docs/security.md` | Security considerations |

### Sub-questions

- **S8a**: Should documentation include architecture diagrams?
- **S8b**: Should troubleshooting guides be included?
- **S8c**: What level of detail for PuppetDB schema documentation?

---

## Decision Summary Template

After completing the questionnaire, record decisions here:

| Question | Decision | Rationale |
|----------|----------|-----------|
| S1 | | |
| S1a | | |
| S1b | | |
| S1c | | |
| S2 | | |
| S2a | | |
| S2b | | |
| S2c | | |
| S3 | | |
| S3a | | |
| S3b | | |
| S3c | | |
| S4 | | |
| S4a | | |
| S4b | | |
| S4c | | |
| S5 | | |
| S5a | | |
| S5b | | |
| S5c | | |
| S6 | | |
| S6a | | |
| S6b | | |
| S6c | | |
| S7 | | |
| S7a | | |
| S7b | | |
| S7c | | |
| S8 | | |
| S8a | | |
| S8b | | |
| S8c | | |

---

*Created: 2026-02-26*
*Template version: 1.0*
