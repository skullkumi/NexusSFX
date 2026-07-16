#ifndef GRABFX_COMMON_INCLUDED
#define GRABFX_COMMON_INCLUDED

#include "UnityCG.cginc"

SamplerState sampler_linear_repeat;
SamplerState sampler_linear_clamp;
SamplerState sampler_point_clamp;
Texture2D<float4> _AudioTexture;
float4 _AudioTexture_TexelSize;

struct NexusSFXVertexContext
{
    float4 objectVertex;
    float4 clipPosition;
    float4 grabPosition;
    float3 viewPosition;
    float3 viewCenter;
    float3 worldRay;
    float falloff;
};

struct NexusSFXPixelContext
{
    float2 uv;
    float2 originalUV;
    float2 screenUV;
    float2 effectCenter;
    float3 viewDirection;
    float3 worldRay;
    float3 viewCenter;
    float falloff;
    float4 mask;
    float4 color;
    float2 glitchChromaOffset;
    float glitchGrayscale;
    float glitchPosterize;
};

float NexusSFXSafeRange(float minValue, float maxValue)
{
    return max(maxValue - minValue, 0.0001);
}

float2 NexusSFXEyeScale()
{
#if defined(UNITY_SINGLE_PASS_STEREO)
    return float2(0.5, 1.0);
#else
    return 1.0;
#endif
}

float2 NexusSFXClampEyeUV(float2 uv)
{
#if defined(UNITY_SINGLE_PASS_STEREO)
    float4 so = unity_StereoScaleOffset[unity_StereoEyeIndex];
    float2 lo = so.zw + _NexusSFXTexelSize.xy;
    float2 hi = so.zw + so.xy - _NexusSFXTexelSize.xy;
    return clamp(uv, lo, hi);
#else
    return saturate(uv);
#endif
}

float NexusSFXInsideEyeUV(float2 uv)
{
#if defined(UNITY_SINGLE_PASS_STEREO)
    float4 so = unity_StereoScaleOffset[unity_StereoEyeIndex];
    float2 localUV = (uv - so.zw) / max(so.xy, 0.0001);
    return step(0.0, localUV.x) * step(0.0, localUV.y) * step(localUV.x, 1.0) * step(localUV.y, 1.0);
#else
    return step(0.0, uv.x) * step(0.0, uv.y) * step(uv.x, 1.0) * step(uv.y, 1.0);
#endif
}

float2 NexusSFXRepeatEyeUV(float2 uv)
{
#if defined(UNITY_SINGLE_PASS_STEREO)
    float4 so = unity_StereoScaleOffset[unity_StereoEyeIndex];
    return frac((uv - so.zw) / max(so.xy, 0.0001)) * so.xy + so.zw;
#else
    return frac(uv);
#endif
}

float2 NexusSFXResolveGrabUV(float2 uv, float2 originalUV, out float inside)
{
    inside = NexusSFXInsideEyeUV(uv);
    if (_NexusSFXScreenMode < 0.5) return NexusSFXClampEyeUV(uv);
    if (_NexusSFXScreenMode < 1.5) return lerp(NexusSFXClampEyeUV(originalUV), NexusSFXClampEyeUV(uv), inside);
    if (_NexusSFXScreenMode < 2.5) return NexusSFXClampEyeUV(uv);
    inside = 1.0;
    return NexusSFXRepeatEyeUV(uv);
}

float4 NexusSFXSample(float2 uv)
{
    return _NexusSFXTexture.SampleLevel(sampler_linear_clamp, NexusSFXClampEyeUV(uv), 0);
}

float4 NexusSFXReadAudioLink()
{
    if (_AudioTexture_TexelSize.z <= 16.0 || _AudioTexture_TexelSize.w <= 4.0) return 0.0;
    float height = max(_AudioTexture_TexelSize.w, 1.0);
    return max(0.0, float4(
        _AudioTexture.SampleLevel(sampler_point_clamp, float2(0.0, 0.5 / height), 0).r,
        _AudioTexture.SampleLevel(sampler_point_clamp, float2(0.0, 1.5 / height), 0).r,
        _AudioTexture.SampleLevel(sampler_point_clamp, float2(0.0, 2.5 / height), 0).r,
        _AudioTexture.SampleLevel(sampler_point_clamp, float2(0.0, 3.5 / height), 0).r));
}

float NexusSFXSelectAudioBand(float4 audioData, int band)
{
    if (band == 0) return audioData.x;
    if (band == 1) return audioData.y;
    if (band == 2) return audioData.z;
    return audioData.w;
}

float NexusSFXAudioValue(int band)
{
    return saturate(NexusSFXSelectAudioBand(NexusSFXReadAudioLink(), clamp(band, 0, 3)) * _NexusSFXAudioLinkGain);
}

float NexusSFXGlobalAudio()
{
    return _NexusSFXAudioLinkMode == 1.0 ? NexusSFXAudioValue((int)round(_NexusSFXAudioLinkBand)) : 1.0;
}

float NexusSFXLocalAudio(float localBand)
{
    if (_NexusSFXAudioLinkMode != 2.0 || localBand < 0.5) return 1.0;
    return NexusSFXAudioValue((int)round(localBand) - 1);
}

float4 NexusSFXSampleRepeat(Texture2D textureObject, float2 uv)
{
    return textureObject.Sample(sampler_linear_repeat, uv);
}

float NexusSFXHash11(float p)
{
    p = frac(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return frac(p);
}

float NexusSFXHash12(float2 p)
{
    float3 p3 = frac(float3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 19.19);
    return frac((p3.x + p3.y) * p3.z);
}

float3 NexusSFXHash33(float3 p)
{
    p = frac(p * float3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return frac((p.xxy + p.yzz) * p.zyx);
}

float3 NexusSFXRGBToHSV(float3 c)
{
    float4 K = float4(0.0, -1.0/3.0, 2.0/3.0, -1.0);
    float4 p = lerp(float4(c.bg, K.wz), float4(c.gb, K.xy), step(c.b, c.g));
    float4 q = lerp(float4(p.xyw, c.r), float4(c.r, p.yzx), step(p.x, c.r));
    float d = q.x - min(q.w, q.y);
    return float3(abs(q.z + (q.w-q.y)/(6.0*d+1.0e-10)), d/(q.x+1.0e-10), q.x);
}

float3 NexusSFXHSVToRGB(float3 c)
{
    float4 K = float4(1.0, 2.0/3.0, 1.0/3.0, 3.0);
    float3 p = abs(frac(c.xxx + K.xyz) * 6.0 - K.www);
    return c.z * lerp(K.xxx, saturate(p-K.xxx), c.y);
}

float3 NexusSFXACES(float3 x)
{
    return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14));
}

bool NexusSFXIsMirror()
{
    return unity_CameraProjection[2][0] != 0.0 || unity_CameraProjection[2][1] != 0.0;
}

#endif
