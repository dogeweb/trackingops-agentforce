/** Single fail-closed authority policy for validation windows and Evidence_At__c. */
public without sharing class ValidationEvidenceTimePolicy {
    public class Assessment { public Boolean valid = false; public String code; public String message; }
    public static Assessment assess(Datetime windowStart, Datetime windowEnd, Datetime evidenceAt) {
        TrackingOps_Config__mdt config = TrackingOps_Config__mdt.getInstance('Default');
        Assessment result = new Assessment();
        if (config == null || config.Validation_Freshness_Hours__c == null || config.Validation_Freshness_Hours__c < 0 || config.Future_Evidence_Skew_Minutes__c == null || config.Future_Evidence_Skew_Minutes__c < 0) {
            result.code = 'CONFIGURATION_UNAVAILABLE'; result.message = 'Validation timestamp configuration is unavailable or invalid.'; return result;
        }
        if (windowStart == null || windowEnd == null || windowStart > windowEnd) { result.code = 'WINDOW_INVALID'; result.message = 'Validation evidence window is missing or unordered.'; return result; }
        Datetime nowAt = System.now(); Datetime futureLimit = nowAt.addMinutes(Integer.valueOf(config.Future_Evidence_Skew_Minutes__c));
        if (windowEnd > futureLimit) { result.code = 'WINDOW_FUTURE'; result.message = 'Validation evidence window ends beyond the permitted future skew.'; return result; }
        if (evidenceAt == null) { result.code = 'EVIDENCE_MISSING'; result.message = 'Validation evidence timestamp is missing.'; return result; }
        if (evidenceAt > futureLimit) { result.code = 'EVIDENCE_FUTURE'; result.message = 'Validation evidence timestamp exceeds the permitted future skew.'; return result; }
        if (evidenceAt < nowAt.addHours(-Integer.valueOf(config.Validation_Freshness_Hours__c))) { result.code = 'EVIDENCE_STALE'; result.message = 'Validation evidence timestamp is outside the configured freshness window.'; return result; }
        result.valid = true; result.code = 'OK'; return result;
    }
}
