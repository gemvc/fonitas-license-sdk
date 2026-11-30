using System;

namespace Fonitas
{
    /// <summary>C-ABI status code returned by libfonitas_core.</summary>
    public enum Status
    {
        Ok = 0,
        InvalidArg = -1,
        CryptoFail = -2,
        Expired = -3,
        ClockRollback = -4,
        MachineMismatch = -5,
        Network = -6,
        Storage = -7,
        InternalPanic = -99
    }

    /// <summary>License tier reported by fonitas_get_tier. Unknown values fail closed to None.</summary>
    public enum Tier
    {
        None = 0,
        Lite = 1,
        Pro = 2,
        Premium = 3,
        Ultra = 4
    }

    public static class TierNames
    {
        public static string ToName(this Tier tier)
        {
            switch (tier)
            {
                case Tier.None: return "none";
                case Tier.Lite: return "lite";
                case Tier.Pro: return "pro";
                case Tier.Premium: return "premium";
                case Tier.Ultra: return "ultra";
                default: return "none";
            }
        }
    }

    public sealed class FonitasException : Exception
    {
        public FonitasException(Status status)
            : base(MessageFor(status))
        {
            Status = status;
        }

        public Status Status { get; }

        public static string MessageFor(Status status)
        {
            switch (status)
            {
                case Status.Ok: return "fonitas: ok";
                case Status.InvalidArg: return "fonitas: invalid argument";
                case Status.CryptoFail: return "fonitas: cryptographic verification failed";
                case Status.Expired: return "fonitas: lease expired";
                case Status.ClockRollback: return "fonitas: clock rollback detected";
                case Status.MachineMismatch: return "fonitas: machine fingerprint mismatch";
                case Status.Network: return "fonitas: network error";
                case Status.Storage: return "fonitas: secure storage error";
                case Status.InternalPanic: return "fonitas: internal panic";
                default: return "fonitas: status " + (int)status;
            }
        }
    }
}
