using CherrugMonitor.SerialMonitor.AI.Application;
using CherrugMonitor.SerialMonitor.AI.Cli;
using CherrugMonitor.SerialMonitor.AI.Mcp;
using CherrugMonitor.SerialMonitor.AI.Security;
using CherrugMonitor.SerialMonitor.AI.Transport;

if (!OperatingSystem.IsWindows())
{
    Console.Error.WriteLine("Cherrug serial monitoring AI interface requires Windows.");
    return 4;
}

if (args.Length == 0 ||
    (args.Length == 1 && string.Equals(args[0], "mcp", StringComparison.Ordinal)))
{
    return await McpApplication.RunAsync();
}

await using var client = new AiServiceClient();
using var vault = new DpapiLeaseVault();
var commands = new AiCommands(client, vault);
var cli = new CliApplication(commands);
return await cli.RunAsync(args);
