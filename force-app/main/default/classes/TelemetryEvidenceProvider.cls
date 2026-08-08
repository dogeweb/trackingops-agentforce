/** Provider boundary for a verified telemetry source. */
public interface TelemetryEvidenceProvider {
    List<TelemetryEvidence> getEvidence(List<TrackingPlanValidator.ValidationRequest> requests);
}
