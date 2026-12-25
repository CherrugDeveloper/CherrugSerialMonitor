using System.Diagnostics;
using System.Reflection;
using System.Reflection.PortableExecutable;
using CherrugMonitor.App.ViewModels;
using System.Runtime.Versioning;

namespace CherrugMonitor.App.Tests.Infrastructure;

[SupportedOSPlatform("windows")]
public sealed class AppArchitectureTests
{
    [Fact]
    public void App_assembly_uses_the_CherrugMonitor_publish_identity_without_renaming_its_namespace()
    {
        Type appType = typeof(global::CherrugMonitor.App.App);
        Assembly assembly = appType.Assembly;

        Assert.Equal("CherrugSerialMonitor", assembly.GetName().Name);
        Assert.Equal("CherrugMonitor.App", appType.Namespace);
        Assert.Equal(
            "Cherrug串口监控",
            assembly.GetCustomAttribute<AssemblyProductAttribute>()?.Product);
        Assert.Equal(
            "Cherrug串口监控",
            assembly.GetCustomAttribute<AssemblyTitleAttribute>()?.Title);
        Assert.Equal(
            "不占用串口的串口通信监控工具",
            assembly.GetCustomAttribute<AssemblyDescriptionAttribute>()?.Description);
        Assert.Equal(
            "0.1.17",
            assembly.GetCustomAttribute<AssemblyInformationalVersionAttribute>()?
                .InformationalVersion);

        FileVersionInfo versionInfo = FileVersionInfo.GetVersionInfo(assembly.Location);
        Assert.Equal("Cherrug串口监控", versionInfo.ProductName);
        Assert.Equal("Cherrug串口监控", versionInfo.FileDescription);
        Assert.Equal("0.1.17.0", versionInfo.FileVersion);
        Assert.Equal("0.1.17", versionInfo.ProductVersion);
    }

    [Fact]
    public void App_assembly_targets_x64()
    {
        using FileStream stream = File.OpenRead(typeof(MainViewModel).Assembly.Location);
        using var reader = new PEReader(stream);

        Assert.Equal(Machine.Amd64, reader.PEHeaders.CoffHeader.Machine);
    }
}