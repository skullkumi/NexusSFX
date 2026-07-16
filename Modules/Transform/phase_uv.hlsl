{
    float savedFalloff = gfx.falloff;
    gfx.falloff *= NexusSFXLocalAudio(_NSFXTransformAudioLinkBand);
    float2 eyeScale = NexusSFXEyeScale();

    uint executedEffects = 0;
    [unroll] for (uint orderPass = 0; orderPass < 6; orderPass++)
    {
        uint effect = 0xffffffffu;
        uint bestOrder = 0xffffffffu;
        if (_NSFXZoomEnabled != 0 && _NSFXZoomMode == 5 && (executedEffects & 1) == 0 && _NSFXZoomOrder < bestOrder)
        { effect = 0; bestOrder = _NSFXZoomOrder; }
        if (_NSFXGirlscamEnabled != 0 && _NSFXGirlscam > 0.0001 && (executedEffects & 2) == 0 &&
            (_NSFXGirlscamOrder < bestOrder || (_NSFXGirlscamOrder == bestOrder && effect > 1)))
        { effect = 1; bestOrder = _NSFXGirlscamOrder; }
        if (_NSFXFlipEnabled != 0 && (executedEffects & 4) == 0 &&
            (_NSFXFlipOrder < bestOrder || (_NSFXFlipOrder == bestOrder && effect > 2)))
        { effect = 2; bestOrder = _NSFXFlipOrder; }
        if (_NSFXShakeEnabled != 0 && (executedEffects & 8) == 0 &&
            (_NSFXShakeOrder < bestOrder || (_NSFXShakeOrder == bestOrder && effect > 3)))
        { effect = 3; bestOrder = _NSFXShakeOrder; }
        if (_NSFXPixelEnabled != 0 && (executedEffects & 16) == 0 &&
            (_NSFXPixelOrder < bestOrder || (_NSFXPixelOrder == bestOrder && effect > 4)))
        { effect = 4; bestOrder = _NSFXPixelOrder; }
        if (_NSFXDistortionEnabled != 0 && (executedEffects & 32) == 0 &&
            (_NSFXDistortionOrder < bestOrder || (_NSFXDistortionOrder == bestOrder && effect > 5)))
        { effect = 5; bestOrder = _NSFXDistortionOrder; }
        if (effect == 0xffffffffu) break;
        executedEffects |= 1u << effect;

        if (effect == 0)
        {
            float gravity = rcp(max(_NSFXGravitation, 0.0001));
            float magFade = rcp(gravity * dot(gfx.viewCenter, gfx.viewCenter) + 1.0);
            float3 centerDir = normalize(gfx.viewCenter);
            float a = acos(clamp(dot(gfx.viewDirection, centerDir), -1.0, 1.0)) / UNITY_PI;
            float angleFade = smoothstep(_NSFXAngleEnd, _NSFXAngleStart, a);
            float3 viewPosition = gfx.viewDirection * 0.5;
            float3 distortedPosition = lerp(viewPosition, centerDir,
                magFade * angleFade * gfx.falloff * tan(_NSFXZoomScale * UNITY_HALF_PI));
            float4 grabDestination = ComputeGrabScreenPos(UnityViewToClipPos(viewPosition));
            float4 grabSource = ComputeGrabScreenPos(UnityViewToClipPos(distortedPosition));
            float2 projectedOffset = grabSource.xy/max(grabSource.w,0.0001) -
                grabDestination.xy/max(grabDestination.w,0.0001);
            gfx.uv += projectedOffset;
        }
        else if (effect == 1)
        {
            float jitterStrength = _NSFXGirlscam * lerp(abs(_SinTime.w), 1.0, sin(_NSFXGirlscamTime));
            float threshold = saturate(1.0 - jitterStrength * 1.2);
            float displacement = 0.002 + pow(jitterStrength, 3.0) * 0.05;
            float jitter = NexusSFXHash12(float2(round(gfx.uv.y * _NexusSFXTexelSize.w) * _NexusSFXTexelSize.y, _SinTime.w)) * 2.0 - 1.0;
            gfx.uv.x += jitter * step(threshold, abs(jitter)) * displacement * gfx.falloff * eyeScale.x;
        }
        else if (effect == 2)
        {
#if defined(UNITY_SINGLE_PASS_STEREO)
            float4 stereoScaleOffset = unity_StereoScaleOffset[unity_StereoEyeIndex];
            float2 localUV = (gfx.uv-stereoScaleOffset.zw)/max(stereoScaleOffset.xy,0.0001);
            localUV = lerp(localUV,1.0-localUV,saturate(_NSFXFlip.xy)*gfx.falloff);
            gfx.uv = localUV*stereoScaleOffset.xy+stereoScaleOffset.zw;
#else
            gfx.uv = lerp(gfx.uv,1.0-gfx.uv,saturate(_NSFXFlip.xy)*gfx.falloff);
#endif
        }
        else if (effect == 3)
        {
            float2 shakeUV = _Time.x * _NSFXShakeScroll.xy;
            float2 shake = UnpackNormal(NexusSFXSampleRepeat(_NSFXShakeTexture, shakeUV)).xy;
            shake *= _NSFXShakeIntensity.xy;
            shake += _NSFXShakeWave.xy * float2(cos(_Time.y*_NSFXShakeWaveSpeed.x), sin(_Time.y*_NSFXShakeWaveSpeed.y));
            shake.x *= _ScreenParams.y / _ScreenParams.x;
            gfx.uv += shake * gfx.falloff * eyeScale;
        }
        else if (effect == 4)
        {
            float2 effectiveSize = lerp(1.0,max(_NSFXPixelSize.xy,1.0),gfx.falloff);
            float2 pixels = _ScreenParams.xy / eyeScale / effectiveSize;
            gfx.uv = round(gfx.uv * pixels) / pixels;
        }
        else
        {
            float2 displacement = 0;
            if (_NSFXDistortionTextureEnabled != 0)
            {
                float2 duv = gfx.screenUV;
                duv.x *= _ScreenParams.x / _ScreenParams.y;
                duv = duv * _NSFXDistortionTexture_ST.xy + _NSFXDistortionTexture_ST.zw + _Time.x * _NSFXDistortionScroll.xy;
                displacement = UnpackNormal(NexusSFXSampleRepeat(_NSFXDistortionTexture, duv)).xy * _NSFXDistortionIntensity.xy;
            }
            if (_NSFXDistortionWaveEnabled != 0)
            {
                float2 s, c;
                sincos(_NSFXDistortionWaveDensity.xy * (gfx.screenUV - 0.5) + _Time.yy * _NSFXDistortionWaveSpeed.xy, s, c);
                displacement += _NSFXDistortionWave.xy * (s + c);
            }
            displacement.x *= _ScreenParams.y / _ScreenParams.x;
            gfx.uv += displacement * gfx.falloff * eyeScale * dot(gfx.mask.rgb, 0.333333);
        }
    }
    gfx.falloff = savedFalloff;
}
