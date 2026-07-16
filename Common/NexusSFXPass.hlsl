#pragma target 4.0
#pragma vertex NexusSFXVert
#pragma fragment NexusSFXFrag

#include "NexusSFXCommon.hlsl"

__SC_BIRP_properties__
__SC_INCLUDES__

struct NexusSFXAppData
{
    float4 vertex : POSITION;
    float3 texcoord : TEXCOORD0;
    UNITY_VERTEX_INPUT_INSTANCE_ID
};

struct NexusSFXV2F
{
    float4 pos : SV_POSITION;
    float4 grabPos : TEXCOORD0;
    float4 screenPos : TEXCOORD1;
    float4 centerGrabPos : TEXCOORD2;
    float3 viewPos : TEXCOORD3;
    float3 viewCenter : TEXCOORD4;
    float3 worldRay : TEXCOORD5;
    float2 fade : TEXCOORD6;
    UNITY_VERTEX_OUTPUT_STEREO
};

NexusSFXV2F NexusSFXVert(NexusSFXAppData v)
{
    NexusSFXV2F o;
    UNITY_SETUP_INSTANCE_ID(v);
    UNITY_INITIALIZE_OUTPUT(NexusSFXV2F, o);
    UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);

    float3 cameraPosition = _WorldSpaceCameraPos;
#if defined(UNITY_SINGLE_PASS_STEREO)
    cameraPosition = (unity_StereoWorldSpaceCameraPos[0] + unity_StereoWorldSpaceCameraPos[1]) * 0.5;
#endif

    float3 worldCenter = mul(unity_ObjectToWorld, float4(0,0,0,1)).xyz;
    float4 objectVertex = v.vertex;
    if (_NexusSFXParticle > 0.5)
    {
        objectVertex.xyz -= v.texcoord;
        worldCenter = v.texcoord;
    }

    float3 distanceVector = cameraPosition - worldCenter;
    float distanceToCamera = length(distanceVector);
    float distanceMetric = _NexusSFXDistanceMode < 0.5
        ? distanceToCamera
        : max(abs(distanceVector.x), max(abs(distanceVector.y), abs(distanceVector.z)));
    NexusSFXVertexContext gfxv;
    gfxv.objectVertex = objectVertex;
    // Leviant-style camera attachment: when enabled, local vertices are already
    // interpreted as view-space coordinates and therefore follow the active camera.
    gfxv.viewPosition = _NexusSFXVertexMove > 0.5
        ? objectVertex.xyz
        : UnityObjectToViewPos(objectVertex.xyz);
    gfxv.viewCenter = UnityWorldToViewPos(worldCenter);
    gfxv.clipPosition = UnityViewToClipPos(gfxv.viewPosition);
    gfxv.grabPosition = ComputeGrabScreenPos(gfxv.clipPosition);
    gfxv.worldRay = mul((float3x3)UNITY_MATRIX_I_V, gfxv.viewPosition);
    gfxv.falloff = _NexusSFXDistanceMode > 1.5
        ? 1.0
        : saturate((_NexusSFXMaxRange - distanceMetric) / NexusSFXSafeRange(_NexusSFXMinRange, _NexusSFXMaxRange));
    gfxv.falloff *= NexusSFXGlobalAudio();

    float centerAlignment = saturate(dot(normalize(gfxv.viewCenter), float3(0,0,-1)));
    float centerFade = centerAlignment > _NexusSFXCenteringLimit
        ? (centerAlignment - _NexusSFXCenteringLimit) / max(1.0 - _NexusSFXCenteringLimit, 0.0001)
        : 0.0;
    if (_NexusSFXCenteringMode > 1.5) gfxv.falloff *= centerFade;

    __SC_PHASE_vertex__

    bool hiddenByDistance = _NexusSFXDistanceMode < 1.5 && distanceMetric > _NexusSFXMaxRange;
    bool hidden = hiddenByDistance || gfxv.falloff <= 0.0 || (_NexusSFXMirrorMode == 0 && NexusSFXIsMirror());
    o.pos = hidden ? float4(0,0,-2,1) : gfxv.clipPosition;
    o.grabPos = gfxv.grabPosition;
    o.screenPos = ComputeScreenPos(o.pos);
    o.centerGrabPos = ComputeGrabScreenPos(UnityViewToClipPos(gfxv.viewCenter));
    o.viewPos = gfxv.viewPosition;
    o.viewCenter = gfxv.viewCenter;
    o.worldRay = gfxv.worldRay;
    o.fade = float2(gfxv.falloff, centerFade);
    return o;
}

float4 NexusSFXFrag(NexusSFXV2F i) : SV_Target
{
    UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
    NexusSFXPixelContext gfx;
    gfx.uv = i.grabPos.xy / max(i.grabPos.w, 0.0001);
    gfx.originalUV = gfx.uv;
    gfx.screenUV = i.screenPos.xy / max(i.screenPos.w, 0.0001);
    float2 objectCenterUV = i.centerGrabPos.xy / max(i.centerGrabPos.w, 0.0001);
    gfx.effectCenter = _NexusSFXCenteringMode > 0.5 ? lerp(0.5, objectCenterUV, saturate(i.fade.y)) : 0.5;
    gfx.viewDirection = normalize(i.viewPos);
    gfx.worldRay = normalize(i.worldRay);
    gfx.viewCenter = i.viewCenter;
    gfx.falloff = saturate(i.fade.x);
    gfx.mask = 1.0;
    gfx.color = 0.0;
    gfx.glitchChromaOffset = 0.0;
    gfx.glitchGrayscale = 0.0;
    gfx.glitchPosterize = 0.0;

    __SC_PHASE_preuv__
    __SC_PHASE_mask__
    __SC_PHASE_uv__
    float insideGrab;
    gfx.uv = NexusSFXResolveGrabUV(gfx.uv, gfx.originalUV, insideGrab);
    gfx.color = NexusSFXSample(gfx.uv);
    if (_NexusSFXScreenMode > 1.5 && _NexusSFXScreenMode < 2.5)
        gfx.color = lerp(_NexusSFXOutsideColor, gfx.color, insideGrab);
    gfx.color *= _NexusSFXGrabTint;
    __SC_PHASE_sample__
    __SC_PHASE_color__
    __SC_PHASE_composite__
    gfx.color.a = saturate(_NexusSFXOpacity * gfx.falloff);
    return gfx.color;
}
