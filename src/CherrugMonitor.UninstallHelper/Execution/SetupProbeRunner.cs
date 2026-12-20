using System.Text.Json;
using CherrugMonitor.UninstallHelper.Security;

namespace CherrugMonitor.UninstallHelper.Execution;

public static class SetupProbeRunner
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = null,
        WriteIndented = false,
    };

    public static string CapturePathJson(string path) =>
        JsonSerializer.Serialize(OwnershipPathProbe.Capture(path), JsonOptions);
}
