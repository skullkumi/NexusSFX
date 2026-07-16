{
    float savedFalloff = gfx.falloff;
    gfx.falloff *= NexusSFXLocalAudio(_NSFXColorAudioLinkBand);
    float selectMask = 1.0;
    float3 selectedHSV = NexusSFXRGBToHSV(max(gfx.color.rgb, 0.0));

    uint executedEffects = 0;
    [unroll] for (uint orderPass = 0; orderPass < 4; orderPass++)
    {
        uint effect = 0xffffffffu;
        uint bestOrder = 0xffffffffu;
        if (_NSFXHSVSelectEnabled != 0 && (executedEffects & 1) == 0 && _NSFXHSVSelectOrder < bestOrder)
        { effect = 0; bestOrder = _NSFXHSVSelectOrder; }
        if (_NSFXHSVTransformEnabled != 0 && (executedEffects & 2) == 0 &&
            (_NSFXHSVTransformOrder < bestOrder || (_NSFXHSVTransformOrder == bestOrder && effect > 1)))
        { effect = 1; bestOrder = _NSFXHSVTransformOrder; }
        if ((_NSFXCorrectionEnabled != 0 || gfx.glitchGrayscale > 0.0) && (executedEffects & 4) == 0 &&
            (_NSFXCorrectionOrder < bestOrder || (_NSFXCorrectionOrder == bestOrder && effect > 2)))
        { effect = 2; bestOrder = _NSFXCorrectionOrder; }
        if ((_NSFXPosterizeEnabled != 0 || gfx.glitchPosterize > 0.0) && (executedEffects & 8) == 0 &&
            (_NSFXPosterizeOrder < bestOrder || (_NSFXPosterizeOrder == bestOrder && effect > 3)))
        { effect = 3; bestOrder = _NSFXPosterizeOrder; }
        if (effect == 0xffffffffu) break;
        executedEffects |= 1u << effect;

        if (effect == 0)
        {
            selectedHSV = NexusSFXRGBToHSV(max(gfx.color.rgb, 0.0));
            float3 target = NexusSFXRGBToHSV(_NSFXHSVTarget.rgb);
            float3 delta = abs(target-selectedHSV);
            delta.x = min(delta.x, 1.0-delta.x);
            float3 range = max(_NSFXHSVRange.xyz, 0.0);
            float3 smoothRange = max(_NSFXHSVSmooth.xyz, 0.0001);
            float3 selected = 1.0-smoothstep(range, range+smoothRange, delta);
            selectMask = selected.x*selected.y*selected.z;
            if (_NSFXHSVDesaturate != 0)
            {
                selectedHSV.y *= selectMask;
                if (_NSFXHSVTransformEnabled == 0 || (executedEffects & 2) != 0)
                    gfx.color.rgb = lerp(gfx.color.rgb, NexusSFXHSVToRGB(selectedHSV), gfx.falloff);
            }
        }
        else if (effect == 1)
        {
            if ((executedEffects & 1) == 0)
                selectedHSV = NexusSFXRGBToHSV(max(gfx.color.rgb, 0.0));
            float3 target = NexusSFXRGBToHSV(_NSFXHSVTransformColor.rgb);
            target.x = frac(target.x + _Time.y*_NSFXHSVHueSpeed);
            float hueDelta = frac(target.x-selectedHSV.x);
            hueDelta -= step(0.5,hueDelta);
            float smoothHueShift = -8.0*hueDelta*(hueDelta*hueDelta-0.25);
            selectedHSV.x = _NSFXHSVHueAmount < 0.9999
                ? frac(selectedHSV.x+smoothHueShift*_NSFXHSVHueAmount)
                : target.x;
            selectedHSV.y = lerp(selectedHSV.y,target.y,_NSFXHSVSaturationAmount);
            selectedHSV.z = lerp(selectedHSV.z,target.z,_NSFXHSVValueAmount);
            gfx.color.rgb = lerp(gfx.color.rgb,NexusSFXHSVToRGB(selectedHSV),gfx.falloff*selectMask);
        }
        else if (effect == 2)
        {
            float3 corrected = gfx.color.rgb;
            if (_NSFXACESEnabled != 0) corrected = NexusSFXACES(max(corrected,0.0));
            corrected = lerp(corrected,1.0-min(1.0,corrected),saturate(_NSFXInvert.xyz));
            corrected = max(0.0,(corrected-0.5)*_NSFXContrast.xyz+0.5);
            corrected = pow(max(corrected,0.00001),max(_NSFXGamma.xyz,0.0001));
            corrected *= _NSFXBrightness.xyz;
            corrected = lerp(corrected,dot(corrected,float3(0.2126,0.7152,0.0722)),saturate(_NSFXGrayscale+gfx.glitchGrayscale));
            corrected = lerp(corrected,_NSFXMixColor.rgb,_NSFXMixFactor);
            corrected += _NSFXEmission.rgb;
            gfx.color.rgb = lerp(gfx.color.rgb,corrected,gfx.falloff);
        }
        else
        {
            float steps = max(gfx.glitchPosterize > 0.0 ? gfx.glitchPosterize : _NSFXPosterizeSteps,1.0);
            float luminance = max(dot(gfx.color.rgb,float3(0.2126,0.7152,0.0722)),0.0001);
            float quantized;
            if (_NSFXDitherEnabled != 0)
            {
                // Leviant's default ordered-dither mask is 8x8. Using pixel coordinates
                // keeps the pattern stable instead of stretching it with screen size.
                float dither = NexusSFXSampleRepeat(_NSFXDitherTexture,i.pos.xy/8.0).r;
                dither = pow(saturate(dither),1.0/2.4);
                if (_NSFXDitherColorize != 0)
                {
                    float3 channels = gfx.color.rgb*steps;
                    channels = floor(channels)+step(dither.xxx,frac(channels));
                    gfx.color.rgb = lerp(gfx.color.rgb,channels/steps,gfx.falloff);
                    quantized = luminance;
                }
                else
                {
                    float lo = floor(luminance*steps)/steps;
                    float hi = ceil(luminance*steps)/steps;
                    quantized = frac(luminance*steps)>dither ? hi : lo;
                }
            }
            else quantized = round(luminance*steps)/steps;
            if (_NSFXDitherEnabled == 0 || _NSFXDitherColorize == 0)
                gfx.color.rgb = lerp(gfx.color.rgb,gfx.color.rgb/luminance*quantized,gfx.falloff);
        }
    }
    gfx.falloff = savedFalloff;
}
