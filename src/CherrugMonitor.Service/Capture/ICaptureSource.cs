using CherrugMonitor.Core.Models;

namespace CherrugMonitor.Service.Capture;

public interface ICaptureSource : IAsyncDisposable
{
    ValueTask ConfigureAsync(
        CaptureState state,
        IReadOnlySet<ulong> deviceIds,
        CancellationToken cancellationToken);

    IAsyncEnumerable<CaptureEvent> ReadAllAsync(CancellationToken cancellationToken);
}
