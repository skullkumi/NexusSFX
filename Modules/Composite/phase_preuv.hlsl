{
    float savedFalloff = gfx.falloff;
    gfx.falloff *= NexusSFXLocalAudio(_NSFXCompositeAudioLinkBand);
    if (_NSFXGlitchEnabled != 0)
    {
        float2 block = floor(gfx.viewDirection.xy*max(_NSFXGlitchBlockSize,1.0));
        float time = floor(_Time.y*max(_NSFXGlitchRate,0.01));
        float3 noise = NexusSFXHash33(float3(block,time));
        float active = pow(abs(sin(_Time.y*UNITY_PI/max(_NSFXGlitchPeriod,0.01))),rcp(max(_NSFXGlitchActiveTime,0.01))-1.0);
        float lineThreshold = noise.y*noise.y*_NSFXGlitchLine*active;
        float blockThreshold = noise.x*_NSFXGlitchBlock*active;
        if (noise.z<lineThreshold) gfx.uv.x += (noise.x-0.5)*0.02;
        else if (noise.z<blockThreshold) gfx.uv += (noise.xy-0.5)*0.01;
        if (noise.y<lineThreshold) gfx.glitchChromaOffset = float2((noise.x-0.5)*0.02,0);
        if (noise.x<blockThreshold*0.2) gfx.glitchGrayscale = 1.0;
        if (noise.z<blockThreshold*0.1) gfx.glitchPosterize = max(2.0,noise.x*32.0);
    }
    gfx.falloff = savedFalloff;
}
