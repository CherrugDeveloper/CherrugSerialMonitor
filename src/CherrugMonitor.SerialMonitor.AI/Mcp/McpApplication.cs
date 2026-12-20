using CherrugMonitor.SerialMonitor.AI.Application;
using CherrugMonitor.SerialMonitor.AI.Security;
using CherrugMonitor.SerialMonitor.AI.Transport;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace CherrugMonitor.SerialMonitor.AI.Mcp;

public static class McpApplication
{
    public static async Task<int> RunAsync(
        CancellationToken cancellationToken = default)
    {
        HostApplicationBuilder builder = Host.CreateApplicationBuilder([]);
        builder.Logging.ClearProviders();
        builder.Logging.AddConsole(options =>
            options.LogToStandardErrorThreshold = LogLevel.Trace);
        builder.Services.AddSingleton<IAiServiceClient, AiServiceClient>();
        builder.Services.AddSingleton<DpapiLeaseVault>();
        builder.Services.AddSingleton<ILeaseVault>(
            services => services.GetRequiredService<DpapiLeaseVault>());
        builder.Services.AddSingleton<AiCommands>();
        builder.Services
            .AddMcpServer()
            .WithStdioServerTransport()
            .WithTools<McpTools>()
            .WithResources<McpResources>();

        await builder.Build().RunAsync(cancellationToken).ConfigureAwait(false);
        return 0;
    }
}
