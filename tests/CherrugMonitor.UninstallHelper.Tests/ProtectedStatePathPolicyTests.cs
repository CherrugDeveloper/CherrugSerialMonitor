using CherrugMonitor.UninstallHelper.CommandLine;
using CherrugMonitor.UninstallHelper.Execution;
using System.Runtime.Versioning;

namespace CherrugMonitor.UninstallHelper.Tests;

[SupportedOSPlatform("windows")]
public sealed class ProtectedStatePathPolicyTests
{
    private const string InstallerRoot =
        @"C:\ProgramData\CherrugSerialMonitor\Installer";
    private static readonly Guid InstallId =
        Guid.Parse("11111111-1111-1111-1111-111111111111");

    [Fact]
    public void Accepts_only_the_fixed_manifest_and_install_bound_result_paths()
    {
        if (!OperatingSystem.IsWindows()) return;
        HelperCommand command = Command(
            InstallerRoot + @"\state\uninstall-work.v1.json",
            InstallerRoot + @"\state\results\11111111-1111-1111-1111-111111111111.completion.v1.json");

        ProtectedStatePathPolicy.Validate(command, InstallerRoot);
    }

    [Theory]
    [InlineData(@"C:\ProgramData\CherrugSerialMonitor\Installer\state\other.json", @"C:\ProgramData\CherrugSerialMonitor\Installer\state\results\11111111-1111-1111-1111-111111111111.completion.v1.json")]
    [InlineData(@"C:\ProgramData\CherrugSerialMonitor\Installer\state\uninstall-work.v1.json:stream", @"C:\ProgramData\CherrugSerialMonitor\Installer\state\results\11111111-1111-1111-1111-111111111111.completion.v1.json")]
    [InlineData(@"C:\ProgramData\CherrugSerialMonitor\Installer\state\uninstall-work.v1.json", @"C:\ProgramData\CherrugSerialMonitor\Installer\state\results\22222222-2222-2222-2222-222222222222.completion.v1.json")]
    [InlineData(@"C:\ProgramData\CherrugSerialMonitor\Installer\state\uninstall-work.v1.json", @"C:\Temp\11111111-1111-1111-1111-111111111111.completion.v1.json")]
    public void Rejects_siblings_streams_another_install_and_external_results(
        string manifest,
        string result)
    {
        if (!OperatingSystem.IsWindows()) return;
        Assert.Throws<UnauthorizedAccessException>(() =>
            ProtectedStatePathPolicy.Validate(Command(manifest, result), InstallerRoot));
    }

    private static HelperCommand Command(string manifest, string result) =>
        new(Path.GetFullPath(manifest), InstallId, Path.GetFullPath(result));
}
