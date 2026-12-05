using System;
using System.Runtime.InteropServices;
using System.Text;

namespace Fonitas
{
    internal static class Native
    {
        internal const string LibraryName = "fonitas_core";

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        internal static extern int fonitas_init(IntPtr appSlug, IntPtr storageDir);

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        internal static extern int fonitas_activate(IntPtr licenseCode);

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        internal static extern int fonitas_refresh();

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        [return: MarshalAs(UnmanagedType.I1)]
        internal static extern bool fonitas_is_valid();

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        internal static extern int fonitas_get_tier();

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        [return: MarshalAs(UnmanagedType.I1)]
        internal static extern bool fonitas_has_feature(IntPtr featureKey);

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        internal static extern int fonitas_sync_jwks();

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        internal static extern int fonitas_deactivate();

        [DllImport(LibraryName, CallingConvention = CallingConvention.Cdecl)]
        internal static extern void fonitas_free_string(IntPtr ptr);

        internal static IntPtr AllocUtf8(string value)
        {
            var bytes = Encoding.UTF8.GetBytes(value ?? string.Empty);
            var ptr = Marshal.AllocHGlobal(bytes.Length + 1);
            Marshal.Copy(bytes, 0, ptr, bytes.Length);
            Marshal.WriteByte(ptr, bytes.Length, 0);
            return ptr;
        }

        internal static void ThrowIfError(int code)
        {
            if (code == (int)Status.Ok)
            {
                return;
            }
            throw new FonitasException((Status)code);
        }
    }
}
