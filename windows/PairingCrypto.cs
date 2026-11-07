using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

namespace MacBridge.Receiver;

internal sealed class PairingCrypto : SafeHandleZeroOrMinusOneIsInvalid
{
    internal PairingCrypto(bool initiator = false) : base(true)
    {
        SetHandle(MBPairCreate(initiator ? 1 : 0));
        if (IsInvalid) throw new IOException("Güvenli eşleştirme başlatılamadı.");
    }
    protected override bool ReleaseHandle() { MBPairDestroy(handle); return true; }
    internal byte[] Next() => Output((output, capacity) => MBPairNext(this, output, capacity));
    internal void Read(byte[] input)
    {
        if (input.Length is < 1 or > 16384 || MBPairRead(this, input, input.Length) != 0)
            throw new IOException("Geçersiz eşleştirme mesajı.");
    }
    internal string Code()
    {
        if (MBPairCode(this, out var code) != 0) throw new IOException("Eşleştirme kodu oluşturulamadı.");
        return code.ToString("D6", System.Globalization.CultureInfo.InvariantCulture);
    }
    internal void Confirm() { if (MBPairConfirm(this) != 0) throw new IOException("Eşleştirme onaylanamadı."); }
    internal byte[] Seal(byte[] input) => Transform(input, true);
    internal byte[] Open(byte[] input) => Transform(input, false);
    private byte[] Transform(byte[] input, bool seal)
    {
        if (input.Length is < 1 or > 16384) throw new IOException("Eşleştirme mesajı boyutu geçersiz.");
        return Output((output, capacity) => seal ? MBPairEncrypt(this, input, input.Length, output, capacity)
                                               : MBPairDecrypt(this, input, input.Length, output, capacity));
    }
    private static byte[] Output(Func<byte[], int, int> operation)
    {
        var output = new byte[16384];
        var count = operation(output, output.Length);
        if (count <= 0 || count > output.Length) throw new IOException("Eşleştirme mesajı doğrulanamadı.");
        return output[..count];
    }
    [DllImport("MacBridge.Pairing", CallingConvention = CallingConvention.Cdecl)] private static extern IntPtr MBPairCreate(int initiator);
    [DllImport("MacBridge.Pairing", CallingConvention = CallingConvention.Cdecl)] private static extern void MBPairDestroy(IntPtr context);
    [DllImport("MacBridge.Pairing", CallingConvention = CallingConvention.Cdecl)] private static extern int MBPairNext(PairingCrypto context, [Out] byte[] output, int capacity);
    [DllImport("MacBridge.Pairing", CallingConvention = CallingConvention.Cdecl)] private static extern int MBPairRead(PairingCrypto context, byte[] input, int length);
    [DllImport("MacBridge.Pairing", CallingConvention = CallingConvention.Cdecl)] private static extern int MBPairCode(PairingCrypto context, out uint code);
    [DllImport("MacBridge.Pairing", CallingConvention = CallingConvention.Cdecl)] private static extern int MBPairConfirm(PairingCrypto context);
    [DllImport("MacBridge.Pairing", CallingConvention = CallingConvention.Cdecl)] private static extern int MBPairEncrypt(PairingCrypto context, byte[] input, int length, [Out] byte[] output, int capacity);
    [DllImport("MacBridge.Pairing", CallingConvention = CallingConvention.Cdecl)] private static extern int MBPairDecrypt(PairingCrypto context, byte[] input, int length, [Out] byte[] output, int capacity);
}
