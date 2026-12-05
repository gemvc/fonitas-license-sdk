using System;
using System.Runtime.InteropServices;

namespace Fonitas
{
    /// <summary>
    /// Thin wrapper around the process-wide libfonitas_core runtime.
    /// Entitlement decisions stay in the native library. A second Init replaces
    /// the native runtime for the whole process.
    /// </summary>
    public sealed class Client
    {
        private Client(string appSlug)
        {
            AppSlug = appSlug;
        }

        public string AppSlug { get; }

        /// <summary>
        /// Initializes the native runtime for <paramref name="appSlug"/>.
        /// <paramref name="storageDir"/> is forwarded to fonitas_init and is currently unused by the core.
        /// </summary>
        public static Client Init(string appSlug, string storageDir)
        {
            CallInit(appSlug, storageDir);
            return new Client(appSlug ?? string.Empty);
        }

        public void Activate(string licenseCode)
        {
            CallActivate(licenseCode);
        }

        public void Refresh()
        {
            Native.ThrowIfError(Native.fonitas_refresh());
        }

        public bool IsValid()
        {
            return Native.fonitas_is_valid();
        }

        public Tier GetTier()
        {
            var tier = (Tier)Native.fonitas_get_tier();
            switch (tier)
            {
                case Tier.None:
                case Tier.Lite:
                case Tier.Pro:
                case Tier.Premium:
                case Tier.Ultra:
                    return tier;
                default:
                    return Tier.None;
            }
        }

        public bool HasFeature(string featureKey)
        {
            var ptr = Native.AllocUtf8(featureKey);
            try
            {
                return Native.fonitas_has_feature(ptr);
            }
            finally
            {
                Marshal.FreeHGlobal(ptr);
            }
        }

        public void SyncJwks()
        {
            Native.ThrowIfError(Native.fonitas_sync_jwks());
        }

        public void Deactivate()
        {
            Native.ThrowIfError(Native.fonitas_deactivate());
        }

        private static void CallInit(string appSlug, string storageDir)
        {
            var slug = Native.AllocUtf8(appSlug);
            var dir = Native.AllocUtf8(storageDir);
            try
            {
                Native.ThrowIfError(Native.fonitas_init(slug, dir));
            }
            finally
            {
                Marshal.FreeHGlobal(slug);
                Marshal.FreeHGlobal(dir);
            }
        }

        private static void CallActivate(string licenseCode)
        {
            var code = Native.AllocUtf8(licenseCode);
            try
            {
                Native.ThrowIfError(Native.fonitas_activate(code));
            }
            finally
            {
                Marshal.FreeHGlobal(code);
            }
        }
    }

    /// <summary>Package-level client matching the documented .NET quick start.</summary>
    public static class FonitasCore
    {
        private static volatile Client _client;

        public static void Init(string appSlug, string storageDir)
        {
            _client = Client.Init(appSlug, storageDir);
        }

        public static bool IsValid()
        {
            var client = _client;
            return client != null && client.IsValid();
        }

        public static Tier GetTier()
        {
            var client = _client;
            return client == null ? Tier.None : client.GetTier();
        }

        public static bool HasFeature(string featureKey)
        {
            var client = _client;
            return client != null && client.HasFeature(featureKey);
        }

        public static void Activate(string licenseCode)
        {
            var client = _client;
            if (client == null)
            {
                throw new FonitasException(Status.Storage);
            }
            client.Activate(licenseCode);
        }

        public static void Refresh()
        {
            var client = _client;
            if (client == null)
            {
                throw new FonitasException(Status.Storage);
            }
            client.Refresh();
        }

        public static void SyncJwks()
        {
            var client = _client;
            if (client == null)
            {
                throw new FonitasException(Status.Storage);
            }
            client.SyncJwks();
        }

        public static void Deactivate()
        {
            var client = _client;
            if (client == null)
            {
                throw new FonitasException(Status.Storage);
            }
            client.Deactivate();
        }
    }
}
