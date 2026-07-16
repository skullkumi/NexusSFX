{
    if (_NSFXMaskEnabled != 0)
    {
        if (_NSFXMaskNoise != 0) gfx.mask = float4(NexusSFXHash33(float3(gfx.screenUV,frac(_Time.y))),1.0);
        else
        {
            float2 muv = gfx.screenUV*_NSFXMaskTexture_ST.xy+_NSFXMaskTexture_ST.zw+_Time.y*_NSFXMaskScroll.xy;
            gfx.mask = NexusSFXSampleRepeat(_NSFXMaskTexture,muv);
        }
        gfx.mask = lerp(gfx.mask,_NSFXMaskColor,_NSFXMaskMix);
    }
}
