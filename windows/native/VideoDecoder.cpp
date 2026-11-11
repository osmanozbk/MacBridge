#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <d3d11_1.h>
#include <d3d10.h>
#include <dxgi1_2.h>
#include <mfapi.h>
#include <mfidl.h>
#include <mftransform.h>
#include <mferror.h>
#include <wmcodecdsp.h>
#include <codecapi.h>
#include <wrl/client.h>
#include <algorithm>
#include <memory>
#include <new>
#include <cstring>
#include <limits>

using Microsoft::WRL::ComPtr;
static void Check(HRESULT hr) { if (FAILED(hr)) throw hr; }

struct MediaRuntime {
    MediaRuntime() {
        Check(CoInitializeEx(nullptr, COINIT_MULTITHREADED));
        const HRESULT hr = MFStartup(MF_VERSION, MFSTARTUP_LITE);
        if (FAILED(hr)) { CoUninitialize(); throw hr; }
    }
    ~MediaRuntime() { MFShutdown(); CoUninitialize(); }
};

// This object and all its methods belong to one dedicated MTA worker thread.
// Runtime is declared first and destroyed last, after every MF/COM resource.
class VideoDecoder {
    MediaRuntime runtime;
    HWND window;
    UINT frameRate;
    DWORD owner = GetCurrentThreadId();
    ComPtr<ID3D11Device> device;
    ComPtr<ID3D11DeviceContext> context;
    ComPtr<ID3D11VideoDevice> videoDevice;
    ComPtr<ID3D11VideoContext> videoContext;
    ComPtr<ID3D11VideoContext1> colorContext;
    ComPtr<IMFDXGIDeviceManager> manager;
    ComPtr<IMFTransform> decoder;
    ComPtr<IDXGISwapChain1> swapChain;
    ComPtr<ID3D11VideoProcessorEnumerator> enumerator;
    ComPtr<ID3D11VideoProcessor> processor;
    UINT width = 0, height = 0;
    UINT rendered = 0;

    void SetOutputType() {
        for (DWORD index = 0; index < 64; ++index) {
            ComPtr<IMFMediaType> type;
            HRESULT hr = decoder->GetOutputAvailableType(0, index, &type);
            if (hr == MF_E_NO_MORE_TYPES) break;
            Check(hr);
            GUID subtype{};
            Check(type->GetGUID(MF_MT_SUBTYPE, &subtype));
            if (subtype != MFVideoFormat_NV12) continue;
            UINT32 w = 0, h = 0;
            Check(MFGetAttributeSize(type.Get(), MF_MT_FRAME_SIZE, &w, &h));
            // H.264 surfaces may include eight coded padding rows; presentation crops to 1080.
            if (w != 1920 || (h != 1080 && h != 1088)) continue;
            Check(decoder->SetOutputType(0, type.Get(), 0));
            MFT_OUTPUT_STREAM_INFO info{};
            Check(decoder->GetOutputStreamInfo(0, &info));
            // CPU output allocation is deliberately unsupported in this GPU path.
            if (!(info.dwFlags & (MFT_OUTPUT_STREAM_PROVIDES_SAMPLES | MFT_OUTPUT_STREAM_CAN_PROVIDE_SAMPLES)))
                throw MF_E_UNSUPPORTED_D3D_TYPE;
            return;
        }
        throw MF_E_INVALIDMEDIATYPE;
    }

    void EnsureSwapChain() {
        RECT rect{};
        if (!GetClientRect(window, &rect)) throw HRESULT_FROM_WIN32(GetLastError());
        const UINT w = static_cast<UINT>(std::max<LONG>(1, rect.right));
        const UINT h = static_cast<UINT>(std::max<LONG>(1, rect.bottom));
        if (w == width && h == height) return;
        processor.Reset(); enumerator.Reset();
        if (swapChain) { context->ClearState(); context->Flush(); Check(swapChain->ResizeBuffers(2, w, h, DXGI_FORMAT_B8G8R8A8_UNORM, 0)); }
        else {
            ComPtr<IDXGIDevice> dxgiDevice;
            ComPtr<IDXGIAdapter> adapter;
            ComPtr<IDXGIFactory2> factory;
            Check(device.As(&dxgiDevice));
            Check(dxgiDevice->GetAdapter(&adapter));
            Check(adapter->GetParent(IID_PPV_ARGS(&factory)));
            DXGI_SWAP_CHAIN_DESC1 description{};
            description.Width = w; description.Height = h;
            description.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
            description.SampleDesc.Count = 1;
            description.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
            description.BufferCount = 2;
            description.Scaling = DXGI_SCALING_STRETCH;
            description.SwapEffect = DXGI_SWAP_EFFECT_FLIP_DISCARD;
            description.AlphaMode = DXGI_ALPHA_MODE_IGNORE;
            Check(factory->CreateSwapChainForHwnd(device.Get(), window, &description, nullptr, nullptr, &swapChain));
            Check(factory->MakeWindowAssociation(window, DXGI_MWA_NO_ALT_ENTER));
        }
        D3D11_VIDEO_PROCESSOR_CONTENT_DESC content{};
        content.InputFrameFormat = D3D11_VIDEO_FRAME_FORMAT_PROGRESSIVE;
        content.InputFrameRate = {frameRate, 1}; content.OutputFrameRate = {frameRate, 1};
        content.InputWidth = 1920; content.InputHeight = 1080;
        content.OutputWidth = w; content.OutputHeight = h;
        content.Usage = D3D11_VIDEO_USAGE_PLAYBACK_NORMAL;
        Check(videoDevice->CreateVideoProcessorEnumerator(&content, &enumerator));
        Check(videoDevice->CreateVideoProcessor(enumerator.Get(), 0, &processor));
        UINT inputSupport = 0, outputSupport = 0;
        Check(enumerator->CheckVideoProcessorFormat(DXGI_FORMAT_NV12, &inputSupport));
        Check(enumerator->CheckVideoProcessorFormat(DXGI_FORMAT_B8G8R8A8_UNORM, &outputSupport));
        if (!(inputSupport & D3D11_VIDEO_PROCESSOR_FORMAT_SUPPORT_INPUT) ||
            !(outputSupport & D3D11_VIDEO_PROCESSOR_FORMAT_SUPPORT_OUTPUT)) throw MF_E_UNSUPPORTED_D3D_TYPE;
        width = w; height = h;
    }

    void Present(IMFSample* sample) {
        ComPtr<IMFMediaBuffer> buffer;
        ComPtr<IMFDXGIBuffer> dxgi;
        ComPtr<ID3D11Texture2D> texture;
        Check(sample->GetBufferByIndex(0, &buffer));
        Check(buffer.As(&dxgi)); // No CPU buffer fallback/readback.
        Check(dxgi->GetResource(IID_PPV_ARGS(&texture)));
        UINT subresource = 0;
        Check(dxgi->GetSubresourceIndex(&subresource));
        D3D11_TEXTURE2D_DESC textureDescription{};
        texture->GetDesc(&textureDescription);
        if (textureDescription.Format != DXGI_FORMAT_NV12 || textureDescription.Width != 1920 ||
            textureDescription.Height < 1080 || textureDescription.Height > 1088 ||
            textureDescription.MipLevels != 1 || subresource >= textureDescription.ArraySize)
            throw MF_E_INVALIDMEDIATYPE;
        EnsureSwapChain();
        ComPtr<ID3D11Texture2D> backBuffer;
        Check(swapChain->GetBuffer(0, IID_PPV_ARGS(&backBuffer)));
        D3D11_VIDEO_PROCESSOR_INPUT_VIEW_DESC inputDescription{};
        inputDescription.ViewDimension = D3D11_VPIV_DIMENSION_TEXTURE2D;
        inputDescription.Texture2D.ArraySlice = subresource;
        ComPtr<ID3D11VideoProcessorInputView> input;
        Check(videoDevice->CreateVideoProcessorInputView(texture.Get(), enumerator.Get(), &inputDescription, &input));
        D3D11_VIDEO_PROCESSOR_OUTPUT_VIEW_DESC outputDescription{};
        outputDescription.ViewDimension = D3D11_VPOV_DIMENSION_TEXTURE2D;
        ComPtr<ID3D11VideoProcessorOutputView> output;
        Check(videoDevice->CreateVideoProcessorOutputView(backBuffer.Get(), enumerator.Get(), &outputDescription, &output));
        RECT source{0, 0, 1920, 1080};
        const double scale = std::min(width / 1920.0, height / 1080.0);
        const LONG dw = static_cast<LONG>(1920 * scale), dh = static_cast<LONG>(1080 * scale);
        RECT destination{(static_cast<LONG>(width) - dw) / 2, (static_cast<LONG>(height) - dh) / 2, 0, 0};
        destination.right = destination.left + dw; destination.bottom = destination.top + dh;
        RECT target{0, 0, static_cast<LONG>(width), static_cast<LONG>(height)};
        videoContext->VideoProcessorSetStreamFrameFormat(processor.Get(), 0, D3D11_VIDEO_FRAME_FORMAT_PROGRESSIVE);
        videoContext->VideoProcessorSetStreamSourceRect(processor.Get(), 0, TRUE, &source);
        videoContext->VideoProcessorSetStreamDestRect(processor.Get(), 0, TRUE, &destination);
        videoContext->VideoProcessorSetOutputTargetRect(processor.Get(), TRUE, &target);
        D3D11_VIDEO_COLOR black{};
        videoContext->VideoProcessorSetOutputBackgroundColor(processor.Get(), FALSE, &black);
        colorContext->VideoProcessorSetStreamColorSpace1(processor.Get(), 0, DXGI_COLOR_SPACE_YCBCR_STUDIO_G22_LEFT_P709);
        colorContext->VideoProcessorSetOutputColorSpace1(processor.Get(), DXGI_COLOR_SPACE_RGB_FULL_G22_NONE_P709);
        D3D11_VIDEO_PROCESSOR_STREAM stream{};
        stream.Enable = TRUE; stream.pInputSurface = input.Get();
        Check(videoContext->VideoProcessorBlt(processor.Get(), output.Get(), 0, 1, &stream));
        HRESULT hr = swapChain->Present(0, DXGI_PRESENT_DO_NOT_WAIT);
        if (hr == DXGI_ERROR_WAS_STILL_DRAWING || hr == DXGI_STATUS_OCCLUDED) return;
        Check(hr);
        ++rendered;
    }

    void Drain() {
        for (int iteration = 0; iteration < 8; ++iteration) {
            MFT_OUTPUT_DATA_BUFFER output{};
            DWORD status = 0;
            const HRESULT hr = decoder->ProcessOutput(0, 1, &output, &status);
            ComPtr<IMFSample> sample; sample.Attach(output.pSample);
            ComPtr<IMFCollection> events; events.Attach(output.pEvents);
            if (hr == MF_E_TRANSFORM_NEED_MORE_INPUT) return;
            if (hr == MF_E_TRANSFORM_STREAM_CHANGE) { SetOutputType(); continue; }
            Check(hr);
            if (sample) Present(sample.Get());
        }
        throw MF_E_NOTACCEPTING; // Never allow an unbounded output loop.
    }

public:
    VideoDecoder(HWND target, UINT rate) : window(target), frameRate(rate) {
        if (!IsWindow(window)) throw E_INVALIDARG;
        D3D_FEATURE_LEVEL level{};
        Check(D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr,
            D3D11_CREATE_DEVICE_VIDEO_SUPPORT | D3D11_CREATE_DEVICE_BGRA_SUPPORT,
            nullptr, 0, D3D11_SDK_VERSION, &device, &level, &context));
        ComPtr<ID3D10Multithread> multithread;
        Check(context.As(&multithread));
        multithread->SetMultithreadProtected(TRUE);
        Check(device.As(&videoDevice)); Check(context.As(&videoContext)); Check(context.As(&colorContext));
        UINT managerToken = 0;
        Check(MFCreateDXGIDeviceManager(&managerToken, &manager));
        Check(manager->ResetDevice(device.Get(), managerToken));
        Check(CoCreateInstance(CLSID_CMSH264DecoderMFT, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&decoder)));
        ComPtr<IMFAttributes> attributes;
        Check(decoder->GetAttributes(&attributes));
        UINT32 aware = 0;
        Check(attributes->GetUINT32(MF_SA_D3D11_AWARE, &aware));
        if (!aware) throw MF_E_UNSUPPORTED_D3D_TYPE;
        Check(attributes->SetUINT32(CODECAPI_AVDecVideoMaxCodedWidth, 1920));
        Check(attributes->SetUINT32(CODECAPI_AVDecVideoMaxCodedHeight, 1088));
        Check(attributes->SetUINT32(CODECAPI_AVLowLatencyMode, TRUE));
        Check(decoder->ProcessMessage(MFT_MESSAGE_SET_D3D_MANAGER, reinterpret_cast<ULONG_PTR>(manager.Get())));
        ComPtr<IMFMediaType> input;
        Check(MFCreateMediaType(&input));
        Check(input->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video));
        Check(input->SetGUID(MF_MT_SUBTYPE, MFVideoFormat_H264));
        Check(MFSetAttributeSize(input.Get(), MF_MT_FRAME_SIZE, 1920, 1080));
        Check(MFSetAttributeRatio(input.Get(), MF_MT_FRAME_RATE, frameRate, 1));
        Check(MFSetAttributeRatio(input.Get(), MF_MT_PIXEL_ASPECT_RATIO, 1, 1));
        Check(input->SetUINT32(MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive));
        Check(decoder->SetInputType(0, input.Get(), 0));
        SetOutputType();
        EnsureSwapChain();
        Check(decoder->ProcessMessage(MFT_MESSAGE_NOTIFY_BEGIN_STREAMING, 0));
        Check(decoder->ProcessMessage(MFT_MESSAGE_NOTIFY_START_OF_STREAM, 0));
    }
    ~VideoDecoder() {
        if (decoder) decoder->ProcessMessage(MFT_MESSAGE_COMMAND_FLUSH, 0);
        if (context) { context->ClearState(); context->Flush(); }
    }
    UINT Submit(const BYTE* data, UINT size, LONGLONG time, BOOL key) {
        if (owner != GetCurrentThreadId()) throw RPC_E_WRONG_THREAD;
        if (!data || size < 5 || size > 2 * 1024 * 1024 || time < 0 || time > std::numeric_limits<LONGLONG>::max() / 10) throw E_INVALIDARG;
        ComPtr<IMFMediaBuffer> buffer;
        ComPtr<IMFSample> sample;
        Check(MFCreateMemoryBuffer(size, &buffer));
        BYTE* destination = nullptr;
        Check(buffer->Lock(&destination, nullptr, nullptr));
        std::memcpy(destination, data, size);
        Check(buffer->Unlock()); Check(buffer->SetCurrentLength(size));
        Check(MFCreateSample(&sample)); Check(sample->AddBuffer(buffer.Get()));
        Check(sample->SetSampleTime(time * 10)); Check(sample->SetSampleDuration(10000000 / frameRate));
        Check(sample->SetUINT32(MFSampleExtension_CleanPoint, key ? TRUE : FALSE));
        HRESULT hr = decoder->ProcessInput(0, sample.Get(), 0);
        if (hr == MF_E_NOTACCEPTING) { Drain(); hr = decoder->ProcessInput(0, sample.Get(), 0); }
        Check(hr); Drain();
        return rendered;
    }
};

extern "C" __declspec(dllexport) HRESULT __stdcall MBVideoCreateWithFrameRate(HWND window, UINT frameRate, void** result) noexcept {
    if (!result) return E_POINTER;
    *result = nullptr;
    if (frameRate != 30 && frameRate != 60) return E_INVALIDARG;
    try { auto decoder = std::make_unique<VideoDecoder>(window, frameRate); *result = decoder.release(); return S_OK; }
    catch (HRESULT hr) { return hr; }
    catch (const std::bad_alloc&) { return E_OUTOFMEMORY; }
    catch (...) { return E_FAIL; }
}
// Keep the old entry point ABI for older 30 FPS clients; new clients use the named FPS API.
extern "C" __declspec(dllexport) HRESULT __stdcall MBVideoCreate(HWND window, void** result) noexcept {
    return MBVideoCreateWithFrameRate(window, 30, result);
}
extern "C" __declspec(dllexport) HRESULT __stdcall MBVideoSubmit(void* decoder, const BYTE* data, UINT size,
    LONGLONG time, BOOL key, UINT* rendered) noexcept {
    if (!decoder || !rendered) return E_POINTER;
    try { *rendered = static_cast<VideoDecoder*>(decoder)->Submit(data, size, time, key); return S_OK; }
    catch (HRESULT hr) { return hr; }
    catch (const std::bad_alloc&) { return E_OUTOFMEMORY; }
    catch (...) { return E_FAIL; }
}
extern "C" __declspec(dllexport) void __stdcall MBVideoDestroy(void* decoder) noexcept {
    delete static_cast<VideoDecoder*>(decoder);
}
