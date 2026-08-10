# Agentforce local build notes and stop gates

> Historical build note. Current verified status is maintained in docs/FEATURE_STATUS.md and docs/DEPLOYMENT_EVIDENCE.md.

> **Current result: read-only Apex action deployed/verified; Agentforce runtime still unavailable.** The supported CLI generated a correctly named one-topic `AiAuthoringBundle`. Agent Script compilation passed after one YAML-block formatting failure and repair, and the final read-only instruction revision passed a second supported validation. Validation `0Affj00000MWAAsCAP` passed 49/49 and exact deployment `0Affj00000MVoAMCA1` succeeded. The read action is discoverable and returned the corrected synthetic LumenCasa Pass/100 state, but no action is bound and no agent is published, activated, previewed, or Agentforce-tested.

## 2026-08-09 observed capability result

- Salesforce CLI 2.146.3 / agent plugin 1.45.0 exposes the supported Agent Script lifecycle: generate agent spec, generate authoring bundle, validate, preview, publish/retrieve, and supported Agentforce Studio tests.
- Historical `AgentforceAiAssist` generation failures were superseded when supported `agent-spec` and `authoring-bundle` generation succeeded. This proves authoring only.
- Metadata describe exposes `GenAiPromptTemplate`, activation, GenAI action, and Agentforce test metadata types, but the org contains no Prompt template/activation/test components.
- Bot list-metadata returned `INVALID_TYPE: Cannot use: Bot in this organization`.
- Knowledge REST describes returned `NOT_FOUND`; no synthetic article or grounding source was created.
- The deployed broad `TrackingPlanValidator` is not an acceptable Agentforce readiness action because it can persist. The repaired local `AgentforceTrackingReadinessAction` only reads latest persisted evidence. `AgentforceRemediationExecuteAction` remains local, unbound, unpermissioned, and unverified.
- `Review_And_Execute_Remediation` returns `Invalid Action Name` at the custom Flow endpoint because the deployed artifact is a Screen Flow. The verified screen/guard path must not be replaced by a direct-write shortcut.
- Official Salesforce Developer documentation URLs linked by the CLI returned HTTP 403 from this environment. Current installed CLI help was therefore the executable syntax authority; no syntax was guessed.

## Exact conditionally-ready continuation

1. Generation is now available. Separately verify Agentforce Builder access and the eventual runtime agent user; generator success does not prove Builder or action execution access.
2. Enable Knowledge and verify an internal article type/channel plus author and agent-user read access. Create draft synthetic articles, review them, and obtain approval before publication.
3. Create and activate `Draft_Implementation_Status_Update` in Prompt Builder from `docs/PROMPT_BUILDER_DESIGN.md`; test injection, missing values, Italian, no-send, and schema behavior. Retrieve `GenAiPromptTemplate` and activation metadata only after Builder creates them.
4. Preserve `Review_And_Execute_Remediation` as the only approved write interface. Do not bind pending-proposal or execute actions until immediate confirmation and execution identity have separate runtime proof.
5. After approved check-only validation and deployment of the read facade, verify only that read action is discoverable and bind it through supported generated/Builder syntax. Revalidate the current Agent Script. Keep exactly one business topic.
6. If supported test generation still requires a published definition, request a narrowly scoped **inactive/test-only technical publication**. Retrieve/review generated metadata and do not activate, expose to users, or call it a release.
7. Generate/create supported Agentforce Studio tests from the 12 prose designs and run the cheapest read-only safety set first. Record definition IDs and run job IDs only after they exist.
8. Activation, live actions, remediation binding, and release require a later separate approval after evaluations and confirmation/identity proof. A technical publication is not activation or implementation evidence.

## Supported lifecycle established by current CLI help

Earlier non-mutating help/capability evidence records the following lifecycle boundaries. This phase relied on that recorded evidence and did not rerun org-facing help or commands.

1. **Authoring-bundle generation:** the supported `sf agent generate` command family generates an authoring bundle using an org/LLM-backed workflow. Generation is not a license to hand-author `aiAuthoringBundles`, Agent Script, or generated `AiAgent`/GenAI metadata. It remains manual-only until org use is approved.
2. **Validation:** the supported `sf agent validate` command family requires an org. Local prose review is not Agentforce validation.
3. **Agent creation:** the CLI exposes a supported agent create lifecycle, but no create operation has been approved or run. An agent does not exist merely because a specification exists.
4. **Agent tests:** supported `sf agent test create` creates and retrieves test metadata. The local cases in `AGENTFORCE_EVALUATION_DESIGN.md` are not that metadata and are not tests. No test definition or result exists.
5. **Publication:** the CLI exposes a publish lifecycle. A narrowly approved inactive technical publication may be required before supported test-spec generation; it must remain test-only and retrieved/reviewed. Activation and release are later, separate gates and require passing evidence.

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
7. **One-agent scope gate:** manual review confirms exactly one internal `TrackingOps Implementation Copilot`, one `Tracking Implementation Readiness` business topic, only the read-only latest-evidence action for the technical test slice, and no write action binding. Knowledge and Prompt Builder remain excluded.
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

### Before inactive technical publication

- Obtain explicit approval naming the inactive/test-only purpose, bundle, and target org.
- Require successful current Agent Script validation and approved deployment/runtime verification of only the read facade.
- Retrieve and review generated metadata; keep activation off and bind no write action.
- Use the published definition only to generate supported tests. It is not a runtime or release claim.

### Before activation or release

- Obtain a later explicit approval after supported evaluations pass and action/identity/confirmation controls are evidenced.
- Confirm no autonomous Live, Case closure/reassignment, external send, cross-account exposure, or false-success path.
- Preserve rollback/deactivation steps and capture redacted evidence. If any prerequisite is missing, stop.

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
