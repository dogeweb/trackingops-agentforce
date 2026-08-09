import { api, LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getPanel from '@salesforce/apex/TrackingReadinessPanelController.getPanel';

export default class TrackingReadinessPanel extends LightningElement {
    @api recordId;

    // Keep template bindings safe before the wire emits or when transport fails.
    panel = { findings: [] };
    error;
    isLoading = true;
    flowInputs = [];
    isFlowOpen = false;
    flowMessage;
    flowMessageVariant;
    wiredPanelResult;

    @wire(getPanel, { recordId: '$recordId' })
    wiredPanel(result) {
        this.wiredPanelResult = result;
        const { data, error } = result;
        if (data) {
            this.isLoading = false;
            this.panel = data;
            this.error = undefined;
        } else if (error) {
            this.isLoading = false;
            this.panel = { findings: [] };
            this.error = this.reduceErrors(error);
        }
    }

    get isError() {
        return this.error || this.panel?.state === 'ERROR';
    }

    get errorCode() {
        return this.panel?.errorCode || 'READINESS_DATA_UNAVAILABLE';
    }

    get errorMessage() {
        return this.error || this.panel?.errorMessage || 'Readiness evidence could not be loaded.';
    }

    get isEmpty() {
        return this.panel?.state === 'EMPTY';
    }

    get isStale() {
        return this.panel?.state === 'STALE';
    }

    get isBlocked() {
        return this.panel?.state === 'BLOCKED';
    }

    get isSuccess() {
        return this.panel?.state === 'SUCCESS';
    }

    get hasPanel() {
        return this.panel && !this.isError && !this.isEmpty;
    }

    get stateLabel() {
        if (this.isStale) return 'Stale evidence';
        if (this.isBlocked) return 'Blocked';
        if (this.isSuccess) return 'Validation passed';
        return 'Readiness status unavailable';
    }

    get stateClass() {
        if (this.isSuccess) return 'slds-theme_success';
        if (this.isBlocked || this.isError) return 'slds-theme_error';
        return 'slds-theme_warning';
    }

    get validationAge() {
        const minutes = this.panel?.evidenceAgeMinutes;
        if (minutes === null || minutes === undefined) return 'Not recorded';
        if (minutes < 60) return `${minutes} minutes ago`;
        if (minutes < 1440) return `${Math.floor(minutes / 60)} hours ago`;
        return `${Math.floor(minutes / 1440)} days ago`;
    }

    get actionableFinding() {
        return (this.panel?.findings || []).find((finding) =>
            (finding.severity === 'Critical' || finding.severity === 'High') && finding.id
        );
    }

    get hasActionableFinding() {
        return Boolean(this.actionableFinding);
    }

    get hasFlowMessage() {
        return Boolean(this.flowMessage);
    }

    get flowMessageClass() {
        return this.flowMessageVariant === 'success'
            ? 'slds-notify slds-notify_alert slds-alert_success slds-m-top_small'
            : 'slds-notify slds-notify_alert slds-alert_error slds-m-top_small';
    }

    launchRemediationReview() {
        const finding = this.actionableFinding;
        if (!finding || !this.recordId) {
            this.flowMessage = 'No current open Critical or High finding is available for remediation review.';
            this.flowMessageVariant = 'error';
            return;
        }
        this.flowInputs = [
            { name: 'implementationId', type: 'String', value: this.recordId },
            { name: 'findingId', type: 'String', value: finding.id }
        ];
        this.flowMessage = undefined;
        this.isFlowOpen = true;
    }

    async handleFlowStatusChange(event) {
        const { status, outputVariables = [] } = event.detail;
        if (status === 'ERROR') {
            this.isFlowOpen = false;
            this.flowMessage = 'The remediation review Flow encountered an error. No success is being reported.';
            this.flowMessageVariant = 'error';
            return;
        }
        if (status !== 'FINISHED' && status !== 'FINISHED_SCREEN') return;

        this.isFlowOpen = false;
        const outputByName = outputVariables.reduce((outputs, output) => ({
            ...outputs,
            [output.name]: output.value
        }), {});
        if (outputByName.outcome === 'Succeeded') {
            this.flowMessage = 'Remediation work was committed by the Flow.';
            this.flowMessageVariant = 'success';
        } else if (outputByName.outcome === 'Rejected') {
            this.flowMessage = 'The remediation was rejected. No Case or Task was created.';
            this.flowMessageVariant = 'error';
        } else {
            this.flowMessage = outputByName.errorMessage || 'The remediation Flow ended without a successful execution. No success is being reported.';
            this.flowMessageVariant = 'error';
        }
        if (this.wiredPanelResult) await refreshApex(this.wiredPanelResult);
    }

    reduceErrors(errors) {
        const collectMessages = (value) => {
            if (Array.isArray(value)) return value.flatMap(collectMessages);
            if (!value || typeof value !== 'object') return [];
            if (typeof value.message === 'string') return [value.message];
            return collectMessages(value.body);
        };
        const messages = collectMessages(errors);
        return messages.join(', ') || 'Readiness evidence could not be loaded.';
    }
}
