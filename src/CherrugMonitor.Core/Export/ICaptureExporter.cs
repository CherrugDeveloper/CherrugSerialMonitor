using CherrugMonitor.Core.Models;

namespace CherrugMonitor.Core.Export;

public interface ICaptureExporter
{
    Task ExportAsync(
        Stream destination,
        IReadOnlyList<CaptureEvent> events,
        CancellationToken cancellationToken = default);
}
