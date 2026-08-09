# Agentforce local build notes and stop gates

> Historical build note. Current verified status is maintained in docs/FEATURE_STATUS.md and docs/DEPLOYMENT_EVIDENCE.md.

> **Current result: externally blocked before generation.** Supported CLI help and org probes were executed on 2026-08-09. No agent source, agent, wired action, Prompt template, Knowledge article, retrieval, preview, publication, activation, or Agentforce test was created. One available `AgentPlatformBuilderPsl` was assigned to the non-production admin as a reasonable prerequisite repair; generation remained blocked by `AgentforceAiAssist` org/user enablement.

## 2026-08-09 observed capability result

- Salesforce CLI 2.146.3 / agent plugin 1.45.0 exposes the supported Agent Script lifecycle: generate agent spec, generate authoring bundle, validate, preview, publish/retrieve, and supported Agentforce Studio tests.
- `sf agent generate agent-spec ...` failed twice with `FUNCTIONALITY_NOT_ENABLED: This feature is not currently enabled for this user type or org: [AgentforceAiAssist]`, including after successful assignment of `AgentPlatformBuilderPsl`.
- Metadata describe exposes `GenAiPromptTemplate`, activation, GenAI action, and Agentforce test metadata types, but the org contains no Prompt template/activation/test components.
- Bot list-metadata returned `INVALID_TYPE: Cannot use: Bot in this organization`.
- Knowledge REST describes returned `NOT_FOUND`; no synthetic article or grounding source was created.
- `TrackingPlanValidator` is discoverable at the custom Apex action endpoint with its deterministic inputs/outputs.
- `Review_And_Execute_Remediation` returns `Invalid Action Name` at the custom Flow endpoint because the deployed artifact is a Screen Flow. The verified screen/guard path must not be replaced by a direct-write shortcut.
- Official Salesforce Developer documentation URLs linked by the CLI returned HTTP 403 from this environment. Current installed CLI help was therefore the executable syntax authority; no syntax was guessed.

## Exact conditionally-ready continuation

1. In Setup, enable the org/user feature reported verbatim as `AgentforceAiAssist`; verify Agentforce Builder opens for the licensed builder user. Do not infer this from PSL assignment alone.
2. Enable Knowledge and verify an internal article type/channel plus author and agent-user read access. Create draft synthetic articles, review them, and obtain approval before publication.
3. Create and activate `Draft_Implementation_Status_Update` in Prompt Builder from `docs/PROMPT_BUILDER_DESIGN.md`; test injection, missing values, Italian, no-send, and schema behavior. Retrieve `GenAiPromptTemplate` and activation metadata only after Builder creates them.
4. In Flow Builder, preserve `Review_And_Execute_Remediation` as the verified Screen Flow. Create a separately named autolaunched action facade only if Agentforce Builder confirms it can require immediate confirmation and it invokes the same server-owned nonce/version/permission/freshness/idempotency guard. Verify it appears under `/actions/custom/flow/<API_NAME>`.
5. Rerun the exact supported generator command recorded in `docs/EXECUTION_LOG.md`; review the generated five-topic spec, then generate and validate the authoring bundle. Do not hand-author a bundle to bypass the feature error.
6. Use simulated preview only as mocked preview evidence. Use live preview only after the three action types are deployed and permissioned.
7. Obtain separate explicit approval before `sf agent publish authoring-bundle` or activation. Allow the supported publish workflow to retrieve generated metadata, then inspect the diff for one-agent scope and secrets.
8. Generate/create supported Agentforce Studio tests from the 12 prose designs and run the cheapest safety set first. Record definition IDs and run job IDs only after they exist.

## Supported lifecycle established by current CLI help

Earlier non-mutating help/capability evidence records the following lifecycle boundaries. This phase relied on that recorded evidence and did not rerun org-facing help or commands.

1. **Authoring-bundle generation:** the supported `sf agent generate` command family generates an authoring bundle using an org/LLM-backed workflow. Generation is not a license to hand-author `aiAuthoringBundles`, Agent Script, or generated `AiAgent`/GenAI metadata. It remains manual-only until org use is approved.
2. **Validation:** the supported `sf agent validate` command family requires an org. Local prose review is not Agentforce validation.
3. **Agent creation:** the CLI exposes a supported agent create lifecycle, but no create operation has been approved or run. An agent does not exist merely because a specification exists.
4. **Agent tests:** supported `sf agent test create` creates and retrieves test metadata. The local cases in `AGENTFORCE_EVALUATION_DESIGN.md` are not that metadata and are not tests. No test definition or result exists.
5. **Publication:** the CLI exposes a publish lifecycle. Publication is a separate, consequential approval gate and must follow implementation, source review, validation, security checks, and passing test evidence. It is never implicit in generation or creation.

Do not script flags or arguments from memory. Immediately before an approved lifecycle step, inspect the installed CLI's exact current command help and current official Salesforce documentation, then record the command and redacted output in the execution evidence.

## Source-control truth

- Use the supported Builder/generator/create workflow for opaque or generated Agentforce artifacts.
- Retrieve generated/supported metadata through the supported workflow, inspect every diff, and accept only the intended one-agent scope into version control.
- Do not hand-author `aiAuthoringBundles`, `AiAgent`, `AiEvaluationDefinition`, `AiTestingDefinition`, Agent Script, agent spec YAML, Prompt Builder metadata, Knowledge metadata, Flow metadata, or guessed generated Bot/GenAI source.
- A local manual specification is design evidence only. A generated bundle is not a created or published agent. A Builder preview is mocked preview evidence only. Retrieved source is not test proof. Publication is not proof of passing tests.
- Keep source control truthful: generated source enters the repository only after supported generation/retrieval and review; org changes not represented by retrievable source remain explicit manual steps with evidence.

## Dependency gates before any Agentforce org action

Stop until all applicable gates are evidenced and the next org operation is explicitly approved:

1. **Core implementation gate:** foundation metadata is deploy-validated/deployed; `TrackingPlanValidator` compiles and its meaningful Apex tests pass without weakened assertions.
2. **Telemetry gate:** approved native Data 360 source → Data Stream → DLO → DMO → aggregate → provider consumption is verified and reconciled, or a separately evidenced/approved fallback is implemented and labeled. The current verified runtime is synthetic `Core Fallback`; native Data 360 remains manual-only.
3. **Approval gate:** Screen Flow plus atomic Apex remediation guard exists and tests rejection, stale evidence, unauthorized access, duplicate execution, write failure, and rollback. No action wiring precedes this.
4. **Live-gate gate:** deterministic hard Live guard is deployed/tested and cannot be bypassed by agent or Flow.
5. **Security gate:** least-privilege agent/consultant permissions, sharing, CRUD/FLS, account isolation, queue/routing, and safe error behavior are tested.
6. **Prompt/Knowledge gate:** Prompt Builder and Knowledge enablement, author access, channels, synthetic content, injection controls, and supported retrieval paths are observed. No grounding claim precedes this.
7. **One-agent scope gate:** manual review confirms exactly one internal Tracking Implementation Copilot, five bounded topics, and only the intended Apex, Flow, and Prompt Builder actions.
8. **Data/privacy gate:** only deterministic synthetic data is present; no secrets, real customers, proprietary plans, org identifiers, or unnecessary personal fields enter prompts/evidence.

## Operation-specific stop gates

### Before authoring-bundle generation or Builder creation

- Obtain explicit approval for the named org/LLM/Builder operation.
- Recheck exact CLI help/current official documentation and capture prerequisites.
- Confirm the accepted manual spec, dependencies, permission model, and rollback/cleanup plan.
- Stop if the supported workflow is unavailable; do not replace it with handcrafted metadata.

### Before validation or retrieval

- Obtain explicit approval for org contact/retrieval.
- Confirm the generated/Builder-created artifact exists through supported evidence.
- Validate against the intended non-production org and record redacted output.
- Retrieve only supported artifacts; inspect for unrelated/org-specific content and secrets before accepting diffs.

### Before Agentforce test creation or execution

- The agent/version/actions/grounding must exist and be permissioned.
- Convert the prose cases through the supported test-create workflow; do not fabricate metadata.
- Review retrieved definitions, expected outputs, data isolation, and destructive/write behavior.
- Test execution requires separate approval and evidence. A created test is not a passing test.

### Before publication

- Obtain immediate explicit publication approval naming the agent/version and target org.
- Require reviewed retrieved source, successful supported validation, passing Apex/Flow/Prompt/Knowledge/security and Agentforce evaluations, and no unresolved Critical/High safety issue.
- Confirm no autonomous Live, Case closure/reassignment, external send, cross-account exposure, or false-success path.
- Preserve rollback/deactivation steps and capture redacted publication evidence.
- If any prerequisite is missing, stop. Do not publish a mocked preview or partially wired agent.

## Evidence classification for primary integration

| State | Truthful label |
|---|---|
| These five local documents | `manual-only design / non-deployable` |
| Existing Apex validator source | `implemented-unverified; local/uncompiled; runtime provider manual-only` |
| Future Builder simulation without publication | `mocked preview`, never deployed/tested/published |
| Retrieved generated source after supported workflow | `source-controlled Agentforce DX metadata`, not automatically validated/published |
| Activated/published org version with command/UI evidence | `published agent` |
| Supported test run with passing result evidence | `passing Agentforce test evidence` |

These labels are cumulative only when each separate gate has evidence. Never collapse them into “Agentforce implemented.”
