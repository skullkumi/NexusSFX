{
    float savedFalloff = gfx.falloff;
    gfx.falloff *= NexusSFXLocalAudio(_NSFXOpticsAudioLinkBand);

    uint executedEffects = 0;
    [unroll] for (uint orderPass = 0; orderPass < 3; orderPass++)
    {
        uint effect = 0xffffffffu;
        uint bestOrder = 0xffffffffu;
        if (_NSFXBlurEnabled != 0 && _NSFXBlurMode != 0 && (executedEffects & 1) == 0 && _NSFXBlurOrder < bestOrder)
        { effect = 0; bestOrder = _NSFXBlurOrder; }
        if (_NSFXChromaticEnabled != 0 && _NSFXChromaticMode != 0 && (executedEffects & 2) == 0 &&
            (_NSFXChromaticOrder < bestOrder || (_NSFXChromaticOrder == bestOrder && effect > 1)))
        { effect = 1; bestOrder = _NSFXChromaticOrder; }
        if (_NSFXNeonEnabled != 0 && (executedEffects & 4) == 0 &&
            (_NSFXNeonOrder < bestOrder || (_NSFXNeonOrder == bestOrder && effect > 2)))
        { effect = 2; bestOrder = _NSFXNeonOrder; }
        if (effect == 0xffffffffu) break;
        executedEffects |= 1u << effect;

        if (effect == 0)
        {
            float maskGray = lerp(1.0, dot(gfx.mask.rgb, 0.333333), _NSFXBlurMask);
            float samples = clamp(round(_NSFXBlurSamples), 1.0, 128.0);
            float3 sum = 0;
            float sampleWeight = 0;
            float2 direction;
            float rotation = (_NSFXBlurRotation + _Time.y * _NSFXBlurRotationSpeed) * UNITY_HALF_PI;
            sincos(rotation, direction.y, direction.x);
            direction.y *= _ScreenParams.x / _ScreenParams.y;
            direction *= _NSFXBlurRange * gfx.falloff * NexusSFXEyeScale();
            [loop] for (int n = 0; n < 128; n++)
            {
                if (n >= (int)samples) break;
                float t = (n + 0.5) / samples;
                float2 offset = 0;
                if (_NSFXBlurMode == 1)
                {
                    offset = (t - 0.5) * direction;
                    sum += NexusSFXSample(gfx.uv + offset).rgb;
                    sampleWeight += 1.0;
                }
                else if (_NSFXBlurMode == 2)
                {
                    float2 perpendicular;
                    sincos(rotation+UNITY_HALF_PI,perpendicular.y,perpendicular.x);
                    perpendicular.y *= _ScreenParams.x/_ScreenParams.y;
                    perpendicular *= _NSFXBlurRange*gfx.falloff*NexusSFXEyeScale();
                    sum += NexusSFXSample(gfx.uv + (t-0.5)*direction).rgb;
                    sum += NexusSFXSample(gfx.uv + (t-0.5)*perpendicular).rgb;
                    sampleWeight += 2.0;
                }
                else if (_NSFXBlurMode == 3)
                {
                    float s, c; sincos(rotation + t * UNITY_TWO_PI, s, c);
                    offset = float2(c,s*(_ScreenParams.x/_ScreenParams.y)) *
                        _NSFXBlurRange * gfx.falloff * NexusSFXEyeScale();
                    sum += NexusSFXSample(gfx.uv + offset).rgb;
                    sampleWeight += 1.0;
                }
                else
                {
                    float2 radial = -(gfx.screenUV-gfx.effectCenter+_NSFXBlurCenter.xy);
                    float2 rotated = float2(radial.y,-radial.x);
                    float sr,cr; sincos(rotation,sr,cr);
                    radial = radial*cr+rotated*sr;
                    radial.y *= _ScreenParams.x/_ScreenParams.y;
                    offset = (t-0.5)*radial*_NSFXBlurRange*gfx.falloff*NexusSFXEyeScale();
                    sum += NexusSFXSample(gfx.uv + offset).rgb;
                    sampleWeight += 1.0;
                }
            }
            sum /= max(sampleWeight,1.0);
            gfx.color.rgb = lerp(gfx.color.rgb, sum, _NSFXBlurColor.rgb * maskGray);
        }
        else if (effect == 1)
        {
            float animated = _NSFXChromaticOffset * pow(0.5 + 0.5*cos(_Time.y*_NSFXChromaticSpeed), 3.0) * gfx.falloff;
            float2 shift = _NSFXChromaticDirection.xy;
            if (_NSFXChromaticMode == 2)
            {
                float2 radial = gfx.viewDirection.xy/max(-gfx.viewDirection.z,0.0001);
#if !defined(UNITY_SINGLE_PASS_STEREO)
                radial *= _ScreenParams.yy/_ScreenParams.xy;
#endif
                radial += _NSFXChromaticCenter.xy;
                shift = -radial*length(radial);
            }
            else shift.y *= _ScreenParams.x/_ScreenParams.y;
            shift *= animated * NexusSFXEyeScale();
            shift += gfx.glitchChromaOffset;
            float3 chroma;
            if (_NSFXChromaticQuality == 0)
            {
                chroma = gfx.color.rgb;
                chroma.r = NexusSFXSample(gfx.uv-shift).r;
                chroma.b = NexusSFXSample(gfx.uv+shift).b;
            }
            else
            {
                float samples = clamp(round(_NSFXChromaticSamples), 1.0, 128.0);
                float sampleStep = rcp(samples);
                float dithering = sampleStep*_NSFXChromaticDithering*
                    (fmod(i.pos.x+i.pos.y*2.0,4.0)/4.0-0.5);
                chroma = 0;
                [loop] for (int n = 0; n < 128; n++)
                {
                    if (n >= (int)samples) break;
                    float t = n*sampleStep;
                    float3 spectralX = float3(3.54541723,2.86670055,2.29421995)*
                        (t-float3(0.69548916,0.49416934,0.28269708));
                    float3 spectral = saturate(1.0-spectralX*spectralX-
                        float3(0.02320775,0.15936245,0.53520021))*float3(2.5,2.5,5.0);
                    float samplePosition = _NSFXChromaticMode == 1
                        ? t-0.5+dithering
                        : t+dithering;
                    chroma += spectral*NexusSFXSample(gfx.uv+samplePosition*shift).rgb;
                }
                chroma /= samples;
            }
            gfx.color.rgb = lerp(gfx.color.rgb, chroma, _NSFXChromaticStrength * lerp(1.0, gfx.mask.rgb, _NSFXChromaticMask));
        }
        else
        {
            float2 px = _NexusSFXTexelSize.xy * _NSFXNeonWidth * NexusSFXEyeScale().x;
            float3 around = NexusSFXSample(gfx.uv-float2(px.x,0)).rgb + NexusSFXSample(gfx.uv+float2(px.x,0)).rgb;
            around += NexusSFXSample(gfx.uv-float2(0,px.y)).rgb + NexusSFXSample(gfx.uv+float2(0,px.y)).rgb;
            float3 edge = (4.0*gfx.color.rgb*_NSFXNeonBackgroundMix-around) * _NSFXNeonBrightness;
            edge = lerp(edge, length(edge)>1.0 ? normalize(edge) : 0.0, _NSFXNeonPosterize);
            edge = lerp(edge, abs(edge), _NSFXNeonGlow);
            float3 neon = gfx.color.rgb*_NSFXNeonBackground.rgb + edge*_NSFXNeonColor.rgb;
            gfx.color.rgb = lerp(gfx.color.rgb, neon, _NSFXNeonStrength*gfx.falloff);
        }
    }
    gfx.falloff = savedFalloff;
}
