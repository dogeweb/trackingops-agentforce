/**
 * Selects the configured provider. Data 360 remains deliberately manual-only.
 */
public inherited sharing class TelemetryEvidenceProviderFactory {
    @TestVisible private static TelemetryEvidenceProvider testProvider;

    public class ProviderUnavailableException extends Exception {}

    public static TelemetryEvidenceProvider getProvider() {
        if (Test.isRunningTest() && testProvider != null) {
            return testProvider;
        }
        Telemetry_Provider_Config__mdt providerConfig = Telemetry_Provider_Config__mdt.getInstance('Active');
        if (providerConfig != null && providerConfig.Provider__c == 'CoreFallback') {
            return new CoreTelemetryProvider();
        }
        throw new ProviderUnavailableException(
            'DATA360_PROVIDER_MANUAL_ONLY: Native Data 360 evidence consumption is not configured or verified. ' +
            'Validation cannot claim a result until the supported provider is implemented.'
        );
    }

    /** Test seam only. Production callers cannot inject a provider. */
    @TestVisible
    static void setTestProvider(TelemetryEvidenceProvider provider) {
        if (!Test.isRunningTest()) {
            throw new ProviderUnavailableException('TEST_PROVIDER_FORBIDDEN: Test provider injection is unavailable outside tests.');
        }
        testProvider = provider;
    }

    @TestVisible
    static void clearTestProvider() {
        testProvider = null;
    }
}
