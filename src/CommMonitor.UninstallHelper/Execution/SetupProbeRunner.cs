using System.Text.Json;
using CommMonitor.UninstallHelper.Security;

namespace CommMonitor.UninstallHelper.Execution;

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
