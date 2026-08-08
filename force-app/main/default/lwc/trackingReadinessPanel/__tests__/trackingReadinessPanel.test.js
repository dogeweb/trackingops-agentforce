import { createElement } from 'lwc';
import TrackingReadinessPanel from 'c/trackingReadinessPanel';
import getPanel from '@salesforce/apex/TrackingReadinessPanelController.getPanel';

jest.mock('@salesforce/apex/TrackingReadinessPanelController.getPanel', () => {
    const { createApexTestWireAdapter } = require('@salesforce/wire-service-jest-util');
    return { default: createApexTestWireAdapter(jest.fn()) };
}, { virtual: true });

const getPanelAdapter = getPanel;
const flushPromises = () => Promise.resolve();

const passingPanel = {
    state: 'SUCCESS',
    readinessScore: 100,
    validationStatus: 'Pass',
    validationCompletedAt: '2027-01-15T12:00:00.000Z',
    validationAgeMinutes: 10,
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

    it('shows evidence but offers no write control', async () => {
        const element = createPanel();
        getPanelAdapter.emit({ ...passingPanel, findings: [{ id: 'test-finding', evidence: 'Duplicate rate is 50%.' }] });
        await flushPromises();
        expect(element.shadowRoot.textContent).toContain('Duplicate rate is 50%.');
        expect(element.shadowRoot.querySelector('lightning-button')).toBeNull();
    });
});
