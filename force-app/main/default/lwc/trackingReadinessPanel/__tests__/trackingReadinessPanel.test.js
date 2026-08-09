import { createElement } from 'lwc';
import TrackingReadinessPanel from 'c/trackingReadinessPanel';
import getPanel from '@salesforce/apex/TrackingReadinessPanelController.getPanel';
import { refreshApex } from '@salesforce/apex';

jest.mock('@salesforce/apex/TrackingReadinessPanelController.getPanel', () => {
    const { createApexTestWireAdapter } = require('@salesforce/wire-service-jest-util');
    return { default: createApexTestWireAdapter(jest.fn()) };
}, { virtual: true });

jest.mock('@salesforce/apex', () => ({
    refreshApex: jest.fn(() => Promise.resolve())
}), { virtual: true });

const getPanelAdapter = getPanel;
const flushPromises = () => Promise.resolve();

const passingPanel = {
    state: 'SUCCESS',
    readinessScore: 100,
    validationStatus: 'Pass',
    validationEvidenceAt: '2027-01-15T11:50:00.000Z',
    validationCompletedAt: '2027-01-15T12:00:00.000Z',
    evidenceAgeMinutes: 10,
    criticalCount: 0,
    highCount: 0,
    sourceMode: 'Stored source value',
    affectedPlatforms: 'Web',
    validationRunId: 'test-validation-run',
    executionId: 'validation-001',
    uncertainty: 'Stored deterministic result.',
    nextAction: 'Review the result before go-live.',
    findings: []
};

describe('c-tracking-readiness-panel', () => {
    afterEach(() => {
        while (document.body.firstChild) document.body.removeChild(document.body.firstChild);
        jest.clearAllMocks();
    });

    function createPanel() {
        const element = createElement('c-tracking-readiness-panel', { is: TrackingReadinessPanel });
        element.recordId = 'test-implementation';
        document.body.appendChild(element);
        return element;
    }

    it('renders an accessible loading state before readiness evidence arrives', () => {
        const element = createPanel();

        expect(element.shadowRoot.querySelector('lightning-spinner')).not.toBeNull();
        expect(element.shadowRoot.textContent).toContain('Loading readiness evidence.');
    });

    it('renders stored success evidence from the authoritative latest run', async () => {
        const element = createPanel();
        getPanelAdapter.emit(passingPanel);
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('Validation passed');
        expect(element.shadowRoot.textContent).toContain('Evidence age');
        expect(element.shadowRoot.textContent).toContain('Stored source value');
        expect(element.shadowRoot.querySelector('lightning-button')).toBeNull();
        expect(element.shadowRoot.querySelector('[aria-live="polite"]')).not.toBeNull();
    });

    it.each([
        ['EMPTY', 'No persisted validation evidence'],
        ['STALE', 'Stale evidence'],
        ['BLOCKED', 'Blocked']
    ])('renders the %s state', async (state, expectedText) => {
        const element = createPanel();
        getPanelAdapter.emit({ ...passingPanel, state, validationStatus: state === 'STALE' ? 'Insufficient Evidence' : passingPanel.validationStatus });
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain(expectedText);
    });

    it('renders a wire transport error without treating it as telemetry evidence', async () => {
        const element = createPanel();
        getPanelAdapter.error({ body: { message: 'The read-only controller is unavailable.' } });
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('The read-only controller is unavailable.');
        expect(element.shadowRoot.querySelector('[role="alert"]')).not.toBeNull();
    });

    it('launches the guarded Screen Flow with the implementation and actionable finding IDs', async () => {
        const element = createPanel();
        getPanelAdapter.emit({
            ...passingPanel,
            state: 'BLOCKED',
            findings: [{ id: 'test-finding', severity: 'High', type: 'Duplicate Spike', evidence: 'Duplicate rate is 50%.' }]
        });
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('Duplicate rate is 50%.');
        const reviewButton = element.shadowRoot.querySelector('lightning-button');
        expect(reviewButton.label).toBe('Review remediation');
        reviewButton.click();
        await flushPromises();

        const flow = element.shadowRoot.querySelector('lightning-flow');
        expect(flow.flowApiName).toBe('Review_And_Execute_Remediation');
        expect(flow.flowInputVariables).toEqual([
            { name: 'implementationId', type: 'String', value: 'test-implementation' },
            { name: 'findingId', type: 'String', value: 'test-finding' }
        ]);
    });

    it('does not offer remediation review when there is no actionable current finding', async () => {
        const element = createPanel();
        getPanelAdapter.emit({ ...passingPanel, findings: [] });
        await flushPromises();

        expect(element.shadowRoot.querySelector('lightning-button')).toBeNull();
        expect(element.shadowRoot.querySelector('lightning-flow')).toBeNull();
    });

    it.each([
        ['Rejected', 'The remediation was rejected. No Case or Task was created.'],
        ['Failed', 'The remediation Flow ended without a successful execution. No success is being reported.']
    ])('never reports success for a %s Flow outcome', async (outcome, expectedMessage) => {
        const element = createPanel();
        getPanelAdapter.emit({
            ...passingPanel,
            state: 'BLOCKED',
            findings: [{ id: 'test-finding', severity: 'Critical', type: 'Missing Property' }]
        });
        await flushPromises();
        element.shadowRoot.querySelector('lightning-button').click();
        await flushPromises();

        element.shadowRoot.querySelector('lightning-flow').dispatchEvent(new CustomEvent('statuschange', {
            detail: { status: 'FINISHED', outputVariables: [{ name: 'outcome', value: outcome }] }
        }));
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain(expectedMessage);
        expect(element.shadowRoot.textContent).not.toContain('Remediation work was committed by the Flow.');
    });

    it('reports a Flow error without claiming remediation success', async () => {
        const element = createPanel();
        getPanelAdapter.emit({
            ...passingPanel,
            state: 'BLOCKED',
            findings: [{ id: 'test-finding', severity: 'Critical', type: 'Missing Property' }]
        });
        await flushPromises();
        element.shadowRoot.querySelector('lightning-button').click();
        await flushPromises();

        element.shadowRoot.querySelector('lightning-flow').dispatchEvent(new CustomEvent('statuschange', {
            detail: { status: 'ERROR', outputVariables: [] }
        }));
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('The remediation review Flow encountered an error. No success is being reported.');
        expect(element.shadowRoot.textContent).not.toContain('Remediation work was committed by the Flow.');
        expect(refreshApex).not.toHaveBeenCalled();
    });

    it('requests an evidence refresh only after a successful terminal Flow outcome', async () => {
        const element = createPanel();
        getPanelAdapter.emit({
            ...passingPanel,
            state: 'BLOCKED',
            findings: [{ id: 'test-finding', severity: 'High', type: 'Duplicate Spike' }]
        });
        await flushPromises();
        element.shadowRoot.querySelector('lightning-button').click();
        await flushPromises();

        expect(refreshApex).not.toHaveBeenCalled();
        element.shadowRoot.querySelector('lightning-flow').dispatchEvent(new CustomEvent('statuschange', {
            detail: { status: 'FINISHED', outputVariables: [{ name: 'outcome', value: 'Succeeded' }] }
        }));
        await flushPromises();

        expect(element.shadowRoot.textContent).toContain('Remediation work was committed by the Flow.');
        expect(refreshApex).toHaveBeenCalledTimes(1);
    });
});
