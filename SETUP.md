# Using the TrackingOps OpenCode bundle

Copy the bundle into the root of a new or existing `trackingops-agentforce` repository.

## 1. Connect the model provider

In OpenCode:

1. Run `/connect` and choose the provider you already use.
2. Run `/models` and confirm the exact provider-qualified IDs for GPT-5.6 Sol, Terra, and Luna.
3. The supplied file assumes `openai/gpt-5.6-sol`, `openai/gpt-5.6-terra`, and `openai/gpt-5.6-luna`.
4. For OpenCode Zen, replace `openai/` with `opencode/` throughout `opencode.jsonc`.

No model variant names are assumed.

## 2. Prepare Salesforce

Use a Salesforce Developer Edition or sandbox with Agentforce and Data 360 capabilities when available.

Authorize the org and set it as the project default:

```bash
sf org login web --alias trackingops-dev --set-default
sf org display --target-org trackingops-dev
```

The MCP configuration uses `DEFAULT_TARGET_ORG`, so it follows the default org selected for the repository rather than hard-coding a username or alias.

## 3. Verify the environment

```bash
./scripts/preflight.sh
```

Then launch:

```bash
opencode
```

Run:

```text
/org-check
/kickoff
```

## 4. Approval boundaries

The config allows inspection, SOQL queries, tests, Code Analyzer, and non-destructive validation automatically. It asks before package installation, metadata deployment/retrieval, org data import/upsert, Agentforce publication, Salesforce login, and Git commits. It denies Git push, destructive Git cleanup, org deletion, data deletion, and recursive deletion.

## 5. Salesforce DX MCP

Two focused MCP servers are configured:

- `salesforce_core`: orgs, metadata, data, testing, code analysis, and users.
- `salesforce_lwc`: LWC expert guidance and production-readiness validation.

Non-GA tools are not enabled. MCP tools are disabled globally and exposed only to the agents that require them.

## 6. Build sequence

Use phases for the safest execution:

```text
/build-phase salesforce-foundation
/build-phase deterministic-validation
/build-phase data360
/build-phase agentforce
/build-phase lightning
/build-phase reporting
/qa
/sf-review
/demo-audit
/docs
/release-audit
```

A deployment, metadata retrieval, data seed, or Agentforce publication can trigger an approval request. Review the exact command and target org before approving.
