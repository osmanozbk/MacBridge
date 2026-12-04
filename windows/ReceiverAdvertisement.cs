using System.ComponentModel;
using System.Net;
using System.Runtime.InteropServices;

namespace MacBridge.Receiver;

/// DNS-SD is discovery only. A public pin is a hint, never trust proof; no secret is advertised.
internal sealed class ReceiverAdvertisement : IAsyncDisposable
{
    private const int Pending = 9506;
    private static readonly Completion Callback = OnComplete;
    private TaskCompletionSource<int> completion = new(TaskCreationOptions.RunContinuationsAsynchronously);
    private IntPtr instance, request, cancel, context;
    private bool registered, removing;

    internal static async Task<ReceiverAdvertisement> StartAsync(IPAddress address, ushort port, string fingerprint, bool pairing, CancellationToken token)
    {
        if (!ReceiverProbeServer.IsPrivateIPv4(address) || port == 0)
            throw new ArgumentException(L10n.S("Discovery requires a private local IPv4 address and valid port."));
        token.ThrowIfCancellationRequested();
        var advertisement = new ReceiverAdvertisement();
        try
        {
            // MachineName is display metadata, never a trusted identity.
            var label = new string(Environment.MachineName.Where(c => char.IsAsciiLetterOrDigit(c) || c == '-').Take(48).ToArray());
            if (label.Length == 0) label = "Windows";
            var name = $"MacBridge-{label}._macbridge._tcp.local";
            var ip = BitConverter.ToUInt32(address.GetAddressBytes());
            advertisement.instance = DnsServiceConstructInstance(name, label + ".local", ref ip, IntPtr.Zero,
                port, 0, 0, 6, ["v", "ipv4", "port", "mode", "pin", "pairport"], ["1", address.ToString(), port.ToString(System.Globalization.CultureInfo.InvariantCulture), pairing ? "pair" : "video", CertificatePin.Normalize(fingerprint), "54434"]);
            if (advertisement.instance == IntPtr.Zero) throw new Win32Exception(L10n.S("Could not create the DNS-SD advertisement."));
            advertisement.cancel = Marshal.AllocHGlobal(IntPtr.Size);
            Marshal.WriteIntPtr(advertisement.cancel, IntPtr.Zero);
            advertisement.context = GCHandle.ToIntPtr(GCHandle.Alloc(advertisement));
            var native = new Registration { Version = 1, Instance = advertisement.instance,
                Callback = Marshal.GetFunctionPointerForDelegate(Callback), Context = advertisement.context };
            advertisement.request = Marshal.AllocHGlobal(Marshal.SizeOf<Registration>());
            Marshal.StructureToPtr(native, advertisement.request, false);
            var result = DnsServiceRegister(advertisement.request, advertisement.cancel);
            if (result != Pending) advertisement.completion.TrySetResult(result);
            using var cancellation = token.Register(() => DnsServiceRegisterCancel(advertisement.cancel));
            var status = await advertisement.completion.Task.ConfigureAwait(false);
            // A cancellation can race successful registration; DisposeAsync removes it.
            advertisement.registered = status == 0;
            token.ThrowIfCancellationRequested();
            if (status != 0) throw new Win32Exception(status, L10n.S("Could not publish the Windows device advertisement."));
            return advertisement;
        }
        catch { await advertisement.DisposeAsync(); throw; }
    }

    public async ValueTask DisposeAsync()
    {
        var status = 0;
        if (registered)
        {
            registered = false;
            removing = true;
            completion = new(TaskCreationOptions.RunContinuationsAsynchronously);
            var result = DnsServiceDeRegister(request, IntPtr.Zero);
            status = result == Pending ? await completion.Task.ConfigureAwait(false) : result;
        }

        if (context != IntPtr.Zero) { GCHandle.FromIntPtr(context).Free(); context = IntPtr.Zero; }
        if (request != IntPtr.Zero) { Marshal.FreeHGlobal(request); request = IntPtr.Zero; }
        if (cancel != IntPtr.Zero) { Marshal.FreeHGlobal(cancel); cancel = IntPtr.Zero; }
        if (instance != IntPtr.Zero) { DnsServiceFreeInstance(instance); instance = IntPtr.Zero; }
        if (status != 0) throw new Win32Exception(status, L10n.S("Could not remove the device advertisement."));
    }

    private static void OnComplete(int status, IntPtr context, IntPtr returnedInstance)
    {
        var advertisement = (ReceiverAdvertisement)GCHandle.FromIntPtr(context).Target!;
        if (returnedInstance != IntPtr.Zero && returnedInstance != advertisement.instance)
        {
            if (advertisement.removing) DnsServiceFreeInstance(returnedInstance);
            else
            {
                DnsServiceFreeInstance(advertisement.instance);
                advertisement.instance = returnedInstance;
                var request = Marshal.PtrToStructure<Registration>(advertisement.request);
                request.Instance = returnedInstance;
                Marshal.StructureToPtr(request, advertisement.request, false);
            }
        }
        advertisement.completion.TrySetResult(status);
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct Registration
    {
        internal uint Version, InterfaceIndex;
        internal IntPtr Instance, Callback, Context, Credentials;
        internal int UnicastEnabled;
    }
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void Completion(int status, IntPtr context, IntPtr instance);
    [DllImport("dnsapi.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
    private static extern IntPtr DnsServiceConstructInstance(string name, string host, ref uint ipv4, IntPtr ipv6,
        ushort port, ushort priority, ushort weight, uint propertyCount,
        [MarshalAs(UnmanagedType.LPArray, ArraySubType = UnmanagedType.LPWStr)] string[] keys,
        [MarshalAs(UnmanagedType.LPArray, ArraySubType = UnmanagedType.LPWStr)] string[] values);
    [DllImport("dnsapi.dll", ExactSpelling = true)] private static extern int DnsServiceRegister(IntPtr request, IntPtr cancel);
    [DllImport("dnsapi.dll", ExactSpelling = true)] private static extern int DnsServiceDeRegister(IntPtr request, IntPtr cancel);
    [DllImport("dnsapi.dll", ExactSpelling = true)] private static extern int DnsServiceRegisterCancel(IntPtr cancel);
    [DllImport("dnsapi.dll", ExactSpelling = true)] private static extern void DnsServiceFreeInstance(IntPtr instance);
}
