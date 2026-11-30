using System;
using System.IO;
using System.Runtime.InteropServices;
using Xunit;

namespace Fonitas.Tests
{
    public class ClientTests
    {
        static ClientTests()
        {
            var path = Environment.GetEnvironmentVariable("FONITAS_CORE_LIB");
            if (string.IsNullOrEmpty(path))
            {
                var fileName = "libfonitas_core.so";
                if (OperatingSystem.IsWindows())
                {
                    fileName = "fonitas_core.dll";
                }
                else if (OperatingSystem.IsMacOS())
                {
                    fileName = "libfonitas_core.dylib";
                }

                path = Path.GetFullPath(Path.Combine(
                    AppContext.BaseDirectory,
                    "..", "..", "..", "..", "..", "..",
                    "fonitas-license-core", "target", "debug", fileName));
            }

            var libraryPath = path;
            NativeLibrary.SetDllImportResolver(typeof(Client).Assembly, (name, assembly, searchPath) =>
            {
                if (name == "fonitas_core")
                {
                    return NativeLibrary.Load(libraryPath);
                }
                return IntPtr.Zero;
            });
        }

        [Fact]
        public void Status_and_tier_names()
        {
            Assert.Equal("fonitas: lease expired", FonitasException.MessageFor(Status.Expired));
            Assert.Equal("ultra", Tier.Ultra.ToName());
            Assert.Equal("none", ((Tier)99).ToName());
        }

        [Fact]
        public void Client_fail_closed_without_a_lease()
        {
            Assert.False(FonitasCore.IsValid());
            Assert.False(FonitasCore.HasFeature("ssh_sync"));
            Assert.Equal(Tier.None, FonitasCore.GetTier());
            var beforeInit = Assert.Throws<FonitasException>(() => FonitasCore.Activate("FNT-TEST"));
            Assert.Equal(Status.Storage, beforeInit.Status);

            var empty = Assert.Throws<FonitasException>(() => Client.Init("", ""));
            Assert.Equal(Status.InvalidArg, empty.Status);

            var client = Client.Init("fonitas_sdk_dotnet_test", "");
            Assert.Equal("fonitas_sdk_dotnet_test", client.AppSlug);
            Assert.False(client.IsValid());
            Assert.Equal(Tier.None, client.GetTier());
            Assert.False(client.HasFeature("ssh_sync"));
            var emptyCode = Assert.Throws<FonitasException>(() => client.Activate(""));
            Assert.Equal(Status.InvalidArg, emptyCode.Status);
            client.Deactivate();

            FonitasCore.Init("fonitas_sdk_dotnet_test", "");
            Assert.False(FonitasCore.IsValid());
            Assert.False(FonitasCore.HasFeature("ssh_sync"));
            Assert.Equal(Tier.None, FonitasCore.GetTier());
            FonitasCore.Deactivate();
        }
    }
}
