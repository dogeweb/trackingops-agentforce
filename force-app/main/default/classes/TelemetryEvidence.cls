/** Normalized, provider-neutral telemetry evidence. This DTO contains facts only. */
public class TelemetryEvidence {
    public Id implementationId { get; set; }
    public Id assetId { get; set; }
    public String eventName { get; set; }
    public String propertyName { get; set; }
    public Decimal observedCount { get; set; }
    public Datetime lastSeenAt { get; set; }
    public Decimal duplicateRate { get; set; }
    public Decimal validPropertyRate { get; set; }
    public String dataType { get; set; }
    public String sourceType { get; set; }
    public String externalEvidenceId { get; set; }
}
