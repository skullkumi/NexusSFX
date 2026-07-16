{
    float savedFalloff = gfxv.falloff;
    gfxv.falloff *= NexusSFXLocalAudio(_NSFXTransformAudioLinkBand);
    bool zoomActive = _NSFXZoomEnabled != 0 && _NSFXZoomMode >= 1 && _NSFXZoomMode <= 4;
    bool rotationActive = _NSFXRotationEnabled != 0;

    // Leviant's angular fade is zero at the camera forward direction and grows
    // toward the edge. Unity view-space forward is -Z.
    float centerAngle = acos(clamp(dot(normalize(gfxv.viewCenter), float3(0,0,-1)), -1.0, 1.0)) / UNITY_PI;
    float angleFade = smoothstep(_NSFXAngleEnd, _NSFXAngleStart, centerAngle);

    if (zoomActive && (!rotationActive || _NSFXZoomOrder <= _NSFXRotationOrder))
    {
        float zoom = 2.0 - 2.0 / max(_NSFXZoomScale + 1.0, 0.0001);
        float4 focusGrab = ComputeGrabScreenPos(UnityViewToClipPos(float4(0,0,1,1)));
        float2 focusUV = focusGrab.xy / max(focusGrab.w, 0.0001);
        float4 centerGrab = ComputeGrabScreenPos(UnityViewToClipPos(gfxv.viewCenter));
        float2 centerUV = centerGrab.xy / max(centerGrab.w, 0.0001);
        float centerVisible = step(0.0001, centerGrab.w) * NexusSFXInsideEyeUV(centerUV);

        if (_NSFXZoomMode == 1)
            gfxv.grabPosition.xy = lerp(gfxv.grabPosition.xy, focusUV * gfxv.grabPosition.w,
                gfxv.falloff * zoom);
        else if (_NSFXZoomMode == 2)
            gfxv.grabPosition.xy = lerp(gfxv.grabPosition.xy, centerUV * gfxv.grabPosition.w,
                centerVisible * gfxv.falloff * zoom);
        else if (_NSFXZoomMode == 3)
            gfxv.grabPosition.xy = lerp(gfxv.grabPosition.xy, centerUV * gfxv.grabPosition.w,
                angleFade * gfxv.falloff * zoom);
        else
        {
            float3 forward = normalize(-gfxv.viewCenter);
            float3 up = float3(0,1,0);
            float3 right = -normalize(cross(forward,up));
            up = -normalize(cross(right,forward));
            float3 centeredPosition = mul(float3x3(right,up,forward),gfxv.viewPosition);
            float centering = angleFade * gfxv.falloff;
            gfxv.viewPosition = lerp(gfxv.viewPosition,centeredPosition,centering);
            gfxv.clipPosition = UnityViewToClipPos(gfxv.viewPosition);
            gfxv.grabPosition = ComputeGrabScreenPos(gfxv.clipPosition);
            gfxv.grabPosition.xy = lerp(gfxv.grabPosition.xy,centerUV*gfxv.grabPosition.w,
                centering*_NSFXZoomScale);
            gfxv.worldRay = mul((float3x3)UNITY_MATRIX_I_V,gfxv.viewPosition);
        }
    }

    if (rotationActive)
    {
        float s, c;
        float rotation = _NSFXRotation * cos(_Time.y * _NSFXRotationSpeed * UNITY_TWO_PI) * gfxv.falloff;
        sincos(rotation, s, c);
        gfxv.viewPosition.xy = mul(float2x2(c,-s,s,c), gfxv.viewPosition.xy);
        gfxv.clipPosition = UnityViewToClipPos(gfxv.viewPosition);
        gfxv.grabPosition = ComputeGrabScreenPos(gfxv.clipPosition);
        gfxv.worldRay = mul((float3x3)UNITY_MATRIX_I_V, gfxv.viewPosition);
    }

    if (zoomActive && rotationActive && _NSFXZoomOrder > _NSFXRotationOrder)
    {
        float zoom = 2.0 - 2.0 / max(_NSFXZoomScale + 1.0, 0.0001);
        float4 focusGrab = ComputeGrabScreenPos(UnityViewToClipPos(float4(0,0,1,1)));
        float2 focusUV = focusGrab.xy / max(focusGrab.w, 0.0001);
        float4 centerGrab = ComputeGrabScreenPos(UnityViewToClipPos(gfxv.viewCenter));
        float2 centerUV = centerGrab.xy / max(centerGrab.w, 0.0001);
        float centerVisible = step(0.0001, centerGrab.w) * NexusSFXInsideEyeUV(centerUV);

        if (_NSFXZoomMode == 1)
            gfxv.grabPosition.xy = lerp(gfxv.grabPosition.xy, focusUV * gfxv.grabPosition.w,
                gfxv.falloff * zoom);
        else if (_NSFXZoomMode == 2)
            gfxv.grabPosition.xy = lerp(gfxv.grabPosition.xy, centerUV * gfxv.grabPosition.w,
                centerVisible * gfxv.falloff * zoom);
        else if (_NSFXZoomMode == 3)
            gfxv.grabPosition.xy = lerp(gfxv.grabPosition.xy, centerUV * gfxv.grabPosition.w,
                angleFade * gfxv.falloff * zoom);
        else
        {
            float3 forward = normalize(-gfxv.viewCenter);
            float3 up = float3(0,1,0);
            float3 right = -normalize(cross(forward,up));
            up = -normalize(cross(right,forward));
            float3 centeredPosition = mul(float3x3(right,up,forward),gfxv.viewPosition);
            float centering = angleFade * gfxv.falloff;
            gfxv.viewPosition = lerp(gfxv.viewPosition,centeredPosition,centering);
            gfxv.clipPosition = UnityViewToClipPos(gfxv.viewPosition);
            gfxv.grabPosition = ComputeGrabScreenPos(gfxv.clipPosition);
            gfxv.grabPosition.xy = lerp(gfxv.grabPosition.xy,centerUV*gfxv.grabPosition.w,
                centering*_NSFXZoomScale);
            gfxv.worldRay = mul((float3x3)UNITY_MATRIX_I_V,gfxv.viewPosition);
        }
    }
    gfxv.falloff = savedFalloff;
}
