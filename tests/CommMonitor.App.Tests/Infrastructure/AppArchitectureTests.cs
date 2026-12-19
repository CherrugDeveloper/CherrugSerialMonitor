using System.Diagnostics;
using System.Reflection;
using System.Reflection.PortableExecutable;
using CommMonitor.App.ViewModels;

namespace CommMonitor.App.Tests.Infrastructure;

public sealed class AppArchitectureTests
{
    [Fact]
    public void App_assembly_uses_the_CommMonitor_publish_identity_without_renaming_its_namespace()
    {
        Type appType = typeof(global::CommMonitor.App.App);
        Assembly assembly = appType.Assembly;

        Assert.Equal("CommMonitor", assembly.GetName().Name);
        Assert.Equal("CommMonitor.App", appType.Namespace);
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
            "0.1.10",
            assembly.GetCustomAttribute<AssemblyInformationalVersionAttribute>()?
                .InformationalVersion);

        FileVersionInfo versionInfo = FileVersionInfo.GetVersionInfo(assembly.Location);
        Assert.Equal("Cherrug串口监控", versionInfo.ProductName);
        Assert.Equal("Cherrug串口监控", versionInfo.FileDescription);
        Assert.Equal("0.1.10.0", versionInfo.FileVersion);
        Assert.Equal("0.1.10", versionInfo.ProductVersion);
    }

    [Fact]
    public void App_assembly_targets_x64()
    {
        using FileStream stream = File.OpenRead(typeof(MainViewModel).Assembly.Location);
        using var reader = new PEReader(stream);

        Assert.Equal(Machine.Amd64, reader.PEHeaders.CoffHeader.Machine);
    }
}