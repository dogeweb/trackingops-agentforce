import { api, LightningElement, wire } from 'lwc';
import getPanel from '@salesforce/apex/TrackingReadinessPanelController.getPanel';

export default class TrackingReadinessPanel extends LightningElement {
    @api recordId;

    // Keep template bindings safe before the wire emits or when transport fails.
    panel = { findings: [] };
    error;
    isLoading = true;

    @wire(getPanel, { recordId: '$recordId' })
    wiredPanel({ data, error }) {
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
        const minutes = this.panel?.validationAgeMinutes;
        if (minutes === null || minutes === undefined) return 'Not recorded';
        if (minutes < 60) return `${minutes} minutes ago`;
        if (minutes < 1440) return `${Math.floor(minutes / 60)} hours ago`;
        return `${Math.floor(minutes / 1440)} days ago`;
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
