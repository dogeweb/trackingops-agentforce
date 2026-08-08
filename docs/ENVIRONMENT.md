# Environment evidence

Phase 0 was completed on 2026-08-07 using read-only CLI and SOQL/Tooling API calls. Identifiers, usernames, instance URLs, and credentials are intentionally omitted.

| Item | Value/status | Evidence |
|---|---|---|
| Repository / Git | **unavailable**: Git is installed, but this directory is not a Git work tree | `git --version` returned 2.50.1; `git status` returned “not a git repository” |
| Salesforce DX project | **verified** local scaffold | Root `sfdx-project.json` uses API 67.0 and default `force-app`; `sf project list ignored --json` succeeded |
| Node / npm / npx | **verified** | Node 23.6.0, npm/npx 10.9.2 |
| Java / Python | **verified** | OpenJDK 21.0.1; Python 3.14.6 |
| Salesforce CLI | **verified** | `sf` 2.146.3, with core `agent`, `apex`, `deploy-retrieve`, `org`, and `lightning-dev` topics |
| OpenCode | **verified** | `opencode --version` returned 1.18.14 |
| Default Salesforce org | **verified** and connected; alias redacted | `sf org list --all`, `sf config get target-org`, and `sf org display --verbose --json` succeeded |
| Org type / API version | **verified** | Developer Edition, API 67.0 from `sf org display --verbose --json` and `Organization` query |
| Salesforce DX MCP configuration | **verified** runtime connectivity | Local dev dependency `@salesforce/mcp` 0.30.15 is installed; `opencode mcp list` reports both `salesforce_core` and `salesforce_lwc` connected. |

## Constraints and blockers

1. This directory is not under Git. Git initialization remains optional and was not attempted.
2. Node 23 is available but is not an LTS release. MCP installation completed with engine/deprecation warnings from transitive packages; confirm a supported Node LTS before production-grade tooling/CI use.
3. The connected Developer Edition exposes relevant licenses/metadata, but UI provisioning, permissions, and write paths were deliberately not exercised. License/metadata visibility is not deployment evidence.
4. No deploy, retrieve, publish, data mutation, login, installation, or browser-based setup occurred. Local scaffold creation was explicitly requested and does not mutate the org.

## Safest next action

The architect review is accepted, the local DX scaffold exists, and MCP connectivity is verified. Obtain explicit approval before installing any additional packages, initializing Git if desired, assigning permissions, using Setup/Builder, retrieving/deploying metadata, or making any org data change.
