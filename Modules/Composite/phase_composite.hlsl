{
    float savedFalloff = gfx.falloff;
    gfx.falloff *= NexusSFXLocalAudio(_NSFXCompositeAudioLinkBand);

    uint executedEffects = 0;
    [unroll] for (uint orderPass = 0; orderPass < 3; orderPass++)
    {
        uint effect = 0xffffffffu;
        uint bestOrder = 0xffffffffu;
        if (_NSFXOverlayEnabled != 0 && (executedEffects & 1) == 0 && _NSFXOverlayOrder < bestOrder)
        { effect = 0; bestOrder = _NSFXOverlayOrder; }
        if (_NSFXStaticEnabled != 0 && (executedEffects & 2) == 0 &&
            (_NSFXStaticOrder < bestOrder || (_NSFXStaticOrder == bestOrder && effect > 1)))
        { effect = 1; bestOrder = _NSFXStaticOrder; }
        if (_NSFXVignetteEnabled != 0 && (executedEffects & 4) == 0 &&
            (_NSFXVignetteOrder < bestOrder || (_NSFXVignetteOrder == bestOrder && effect > 2)))
        { effect = 2; bestOrder = _NSFXVignetteOrder; }
        if (effect == 0xffffffffu) break;
        executedEffects |= 1u << effect;

        if (effect == 0)
        {
            float s,c; sincos(_NSFXOverlayRotation*UNITY_HALF_PI,s,c);
            float2 ouv = gfx.viewDirection.xy/max(abs(gfx.viewDirection.z),0.0001);
            ouv = mul(float2x2(c,-s,s,c),ouv);
            ouv = ouv*_NSFXOverlayTexture_ST.xy+_NSFXOverlayTexture_ST.zw+0.5+_Time.y*_NSFXOverlayScroll.xy;
            float inside = 1.0;
            if (_NSFXOverlayGrid != 0) ouv = frac(ouv);
            else { inside = step(0,ouv.x)*step(0,ouv.y)*step(ouv.x,1)*step(ouv.y,1); ouv=saturate(ouv); }
            if (_NSFXOverlaySheet != 0)
            {
                uint2 grid = max((uint2)_NSFXOverlaySheetSize.xy,1);
                uint total = max((uint)_NSFXOverlayFrames.y,1);
                uint frame = ((uint)_NSFXOverlayFrames.x+(uint)floor(_Time.y*_NSFXOverlayFrames.z*total))%total;
                uint2 cell = uint2(frame%grid.x,grid.y-1-frame/grid.x);
                ouv = (ouv+cell)/grid;
            }
            float4 overlay = NexusSFXSampleRepeat(_NSFXOverlayTexture,ouv);
            float3 overlayColor = overlay.rgb*_NSFXOverlayTint.rgb;
            float overlayMix = overlay.a*_NSFXOverlayOpacity*inside*gfx.falloff;
            gfx.color.rgb = lerp(gfx.color.rgb,overlayColor,overlayMix);
        }
        else if (effect == 1)
        {
            float staticValue = NexusSFXHash12(gfx.uv+frac(_Time.y))*tan(_NSFXStaticIntensity*UNITY_HALF_PI);
            float3 staticColor = staticValue*_NSFXStaticColor.rgb*lerp(gfx.color.rgb,1.0,_NSFXStaticAlpha);
            gfx.color.rgb = lerp(gfx.color.rgb,staticColor+gfx.color.rgb*_NSFXStaticBrightness,gfx.falloff);
        }
        else
        {
            float2 vuv = gfx.viewDirection.xy/max(abs(gfx.viewDirection.z),0.0001);
            if (_NSFXVignetteShape<0) vuv.y*=1.0+_NSFXVignetteShape; else vuv.x*=1.0-_NSFXVignetteShape;
            float rounding=max(_NSFXVignetteRounding,0.05);
            float z=pow(dot(1.0,pow(abs(vuv),2.0/rounding)),rounding/2.0);
            float vignetteMix=saturate(pow(saturate(z+_NSFXVignetteWidth),rcp(tan(_NSFXVignetteAlpha*UNITY_HALF_PI))))*gfx.falloff;
            gfx.color.rgb=lerp(gfx.color.rgb,_NSFXVignetteColor.rgb,vignetteMix);
        }
    }
    gfx.falloff = savedFalloff;
}
