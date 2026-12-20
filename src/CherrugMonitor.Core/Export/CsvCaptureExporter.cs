using System.Text;
using CherrugMonitor.Core.Copying;
using CherrugMonitor.Core.Models;

namespace CherrugMonitor.Core.Export;

public sealed class CsvCaptureExporter : ICaptureExporter
{
    private static readonly CopyOptions Options = new(
        CopyFormat.Csv,
        IncludeSequence: true,
        IncludeTimestamp: true,
        IncludePort: true,
        IncludeDirection: true,
        IncludeProcess: true);

    public async Task ExportAsync(
        Stream destination,
        IReadOnlyList<CaptureEvent> events,
        CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(destination);
        ArgumentNullException.ThrowIfNull(events);

        string csv = CopyFormatter.Format(events, Options, Encoding.UTF8);
        await using var writer = new StreamWriter(destination, Encoding.UTF8, leaveOpen: true);
        await writer.WriteAsync(csv);
        await writer.FlushAsync();
    }
}
