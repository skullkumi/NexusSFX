using System;
using System.Collections.Generic;
using System.Linq;
using jp.lilxyzw.shadercore;
using UnityEditor.UIElements;
using UnityEngine;
using UnityEngine.UIElements;

/// <summary>
/// Shader Core UI with NexusSFX-specific progressive disclosure.
/// Feature switches stay visible; their detail controls appear only while enabled.
/// </summary>
public sealed class NexusSFXShaderGUI : SCMaterialEditor
{
    private static readonly Dictionary<Shader, string[]> PropertyNameCache = new();
    private const string FeatureSeparatorClass = "nexussfx-feature-separator";

    // The first feature in each module already has the foldout header above it. Every
    // subsequent feature starts a new visual group with a separator and breathing room.
    private static readonly string[] SeparatedFeatureStarts =
    {
        "_NSFXGirlscamEnabled",
        "_NSFXRotationEnabled",
        "_NSFXFlipEnabled",
        "_NSFXShakeEnabled",
        "_NSFXPixelEnabled",
        "_NSFXDistortionEnabled",
        "_NSFXChromaticEnabled",
        "_NSFXNeonEnabled",
        "_NSFXHSVTransformEnabled",
        "_NSFXCorrectionEnabled",
        "_NSFXPosterizeEnabled",
        "_NSFXMaskEnabled",
        "_NSFXOverlayEnabled",
        "_NSFXStaticEnabled",
        "_NSFXVignetteEnabled"
    };

    public override VisualElement CreateInspectorGUI()
    {
        var root = base.CreateInspectorGUI();
        EnsureGuide(root);

        // SCMaterialEditor rebuilds the same root after shader/module changes. A light
        // scheduled refresh therefore keeps conditional visibility valid after Grab Mode
        // switches, module Apply, Undo, animation preview and multi-material editing.
        root.schedule.Execute(() => RefreshConditionalVisibility(root)).Every(250);
        return root;
    }

    private void RefreshConditionalVisibility(VisualElement root)
    {
        EnsureGuide(root);

        var materials = targets?.OfType<Material>().Where(material => material != null).ToArray();
        if (materials == null || materials.Length == 0) return;

        string search = root.Q<ToolbarSearchField>()?.value ?? string.Empty;
        var containers = root.Query<VisualElement>().ToList()
            .Where(element => element.GetType().Name == "SCPropertyContainer")
            .ToArray();

        foreach (var container in containers)
        {
            var propertyElements = container.Query<VisualElement>().ToList()
                .OfType<IMaterialPropertyElement>()
                .Where(element => element.Property != null)
                .ToArray();
            if (propertyElements.Length == 0) continue;

            ApplyFeatureGroupStyle(container, propertyElements);

            bool hasRule = false;
            bool conditionVisible = false;
            foreach (var element in propertyElements)
            {
                bool visible = ShouldShow(
                    element.Property.name,
                    element.Property.displayName,
                    materials,
                    out bool matched);
                hasRule |= matched;
                conditionVisible |= matched && visible;
            }
            if (!hasRule) conditionVisible = true;

            bool searchVisible = string.IsNullOrEmpty(search) || propertyElements.Any(element =>
                element.Property.name.IndexOf(search, StringComparison.OrdinalIgnoreCase) >= 0 ||
                element.Property.displayName.IndexOf(search, StringComparison.OrdinalIgnoreCase) >= 0);
            SetVisible(container, conditionVisible && searchVisible);
        }

        // Remove empty foldouts as well, so disabled single-purpose sections such as
        // Order do not leave a blank header behind.
        foreach (var foldout in root.Query<Foldout>().ToList().OrderByDescending(ElementDepth))
        {
            var children = foldout.Query<VisualElement>().ToList()
                .Where(element => element.GetType().Name == "SCPropertyContainer")
                .ToArray();
            if (children.Length == 0) continue;
            SetVisible(foldout, children.Any(child => child.resolvedStyle.display != DisplayStyle.None));
        }
    }

    private static void SetVisible(VisualElement element, bool visible)
    {
        var desired = visible ? DisplayStyle.Flex : DisplayStyle.None;
        if (element.style.display.value != desired) element.style.display = desired;
    }

    private static void ApplyFeatureGroupStyle(
        VisualElement container,
        IMaterialPropertyElement[] propertyElements)
    {
        if (container.ClassListContains(FeatureSeparatorClass)) return;
        if (!propertyElements.Any(element =>
                SeparatedFeatureStarts.Any(suffix => EndsWith(element.Property.name, suffix)))) return;

        container.AddToClassList(FeatureSeparatorClass);
        container.style.marginTop = 8;
        container.style.paddingTop = 7;
        container.style.borderTopWidth = 1;
        container.style.borderTopColor = new Color(0.5f, 0.5f, 0.5f, 0.55f);

        // Emphasize the switch/mode that starts the new feature group.
        foreach (var label in container.Query<Label>().ToList())
            label.style.unityFontStyleAndWeight = FontStyle.Bold;
    }

    private static void EnsureGuide(VisualElement root)
    {
        if (root.Q<HelpBox>("NexusSFXConditionalUIHelp") != null) return;

        var guide = new HelpBox(
            "Enableで機能を有効にすると詳細設定が表示されます。Effect Orderは同じ処理ステージ内で小さい値から実行されます。",
            HelpBoxMessageType.Info)
        {
            name = "NexusSFXConditionalUIHelp"
        };
        root.Insert(Mathf.Min(3, root.childCount), guide);
    }

    private static int ElementDepth(VisualElement element)
    {
        int depth = 0;
        while (element.parent != null)
        {
            depth++;
            element = element.parent;
        }
        return depth;
    }

    private static bool ShouldShow(
        string propertyName,
        string displayName,
        Material[] materials,
        out bool matched)
    {
        matched = true;

        // Modules use this common display name for their ordering control. Keeping the
        // rule independent of property prefixes also covers modules added in the future.
        if (string.Equals(displayName, "Effect Order", StringComparison.Ordinal))
            return Enabled(materials, "_NexusSFXShowEffectOrder");

        // Built-in renderer and capture settings.
        if (EndsWith(propertyName, "_NexusSFXMinRange") || EndsWith(propertyName, "_NexusSFXMaxRange"))
            return Any(materials, "_NexusSFXDistanceMode", value => value < 1.5f);
        if (EndsWith(propertyName, "_NexusSFXOutsideColor"))
            return Any(materials, "_NexusSFXScreenMode", value => Mathf.RoundToInt(value) == 2);
        if (EndsWith(propertyName, "_NexusSFXCenteringLimit"))
            return Enabled(materials, "_NexusSFXCenteringMode");
        if (EndsWith(propertyName, "_NexusSFXStencilRef") ||
            EndsWith(propertyName, "_NexusSFXStencilReadMask") ||
            EndsWith(propertyName, "_NexusSFXStencilWriteMask") ||
            EndsWith(propertyName, "_NexusSFXStencilPass") ||
            EndsWith(propertyName, "_NexusSFXStencilFail") ||
            EndsWith(propertyName, "_NexusSFXStencilZFail"))
            return Enabled(materials, "_NexusSFXStencilComp");
        if (EndsWith(propertyName, "_NexusSFXAudioLinkBand"))
            return Any(materials, "_NexusSFXAudioLinkMode", value => Mathf.RoundToInt(value) == 1);
        if (EndsWith(propertyName, "_NexusSFXAudioLinkGain"))
            return Enabled(materials, "_NexusSFXAudioLinkMode");
        if (EndsWith(propertyName, "_NSFXTransformAudioLinkBand") ||
            EndsWith(propertyName, "_NSFXOpticsAudioLinkBand") ||
            EndsWith(propertyName, "_NSFXColorAudioLinkBand") ||
            EndsWith(propertyName, "_NSFXCompositeAudioLinkBand"))
            return Any(materials, "_NexusSFXAudioLinkMode", value => Mathf.RoundToInt(value) == 2);

        // Transform.
        if (HasSuffix(propertyName, "_NSFXZoomOrder", "_NSFXZoomMode")) return Enabled(materials, "_NSFXZoomEnabled");
        if (EndsWith(propertyName, "_NSFXZoomScale")) return Enabled(materials, "_NSFXZoomEnabled") && Enabled(materials, "_NSFXZoomMode");
        if (EndsWith(propertyName, "_NSFXGravitation")) return Enabled(materials, "_NSFXZoomEnabled") && Any(materials, "_NSFXZoomMode", value => Mathf.RoundToInt(value) == 5);
        if (EndsWith(propertyName, "_NSFXAngleStart") || EndsWith(propertyName, "_NSFXAngleEnd"))
            return Enabled(materials, "_NSFXZoomEnabled") && Any(materials, "_NSFXZoomMode", value => Mathf.RoundToInt(value) >= 3);
        if (HasSuffix(propertyName, "_NSFXGirlscamOrder", "_NSFXGirlscam", "_NSFXGirlscamTime"))
            return Enabled(materials, "_NSFXGirlscamEnabled");
        if (HasSuffix(propertyName, "_NSFXRotationOrder", "_NSFXRotation", "_NSFXRotationSpeed"))
            return Enabled(materials, "_NSFXRotationEnabled");
        if (HasSuffix(propertyName, "_NSFXFlipOrder", "_NSFXFlip")) return Enabled(materials, "_NSFXFlipEnabled");
        if (EndsWith(propertyName, "_NSFXShakeOrder")) return Enabled(materials, "_NSFXShakeEnabled");
        if (HasSuffix(propertyName, "_NSFXShakeTexture", "_NSFXShakeIntensity", "_NSFXShakeScroll", "_NSFXShakeWave", "_NSFXShakeWaveSpeed"))
            return Enabled(materials, "_NSFXShakeEnabled");
        if (EndsWith(propertyName, "_NSFXPixelOrder")) return Enabled(materials, "_NSFXPixelEnabled");
        if (EndsWith(propertyName, "_NSFXPixelSize")) return Enabled(materials, "_NSFXPixelEnabled");
        if (EndsWith(propertyName, "_NSFXDistortionOrder")) return Enabled(materials, "_NSFXDistortionEnabled");
        if (HasSuffix(propertyName, "_NSFXDistortionTextureEnabled", "_NSFXDistortionWaveEnabled"))
            return Enabled(materials, "_NSFXDistortionEnabled");
        if (HasSuffix(propertyName, "_NSFXDistortionTexture", "_NSFXDistortionIntensity", "_NSFXDistortionScroll"))
            return Enabled(materials, "_NSFXDistortionEnabled") && Enabled(materials, "_NSFXDistortionTextureEnabled");
        if (HasSuffix(propertyName, "_NSFXDistortionWave", "_NSFXDistortionWaveSpeed", "_NSFXDistortionWaveDensity"))
            return Enabled(materials, "_NSFXDistortionEnabled") && Enabled(materials, "_NSFXDistortionWaveEnabled");

        // Optics.
        if (HasSuffix(propertyName, "_NSFXBlurOrder", "_NSFXBlurMode")) return Enabled(materials, "_NSFXBlurEnabled");
        if (HasSuffix(propertyName, "_NSFXBlurColor", "_NSFXBlurRange", "_NSFXBlurRotation", "_NSFXBlurRotationSpeed", "_NSFXBlurSamples", "_NSFXBlurCenter", "_NSFXBlurMask"))
            return Enabled(materials, "_NSFXBlurEnabled") && Enabled(materials, "_NSFXBlurMode");
        if (HasSuffix(propertyName, "_NSFXChromaticOrder", "_NSFXChromaticMode")) return Enabled(materials, "_NSFXChromaticEnabled");
        if (HasSuffix(propertyName, "_NSFXChromaticQuality", "_NSFXChromaticOffset", "_NSFXChromaticSpeed", "_NSFXChromaticStrength", "_NSFXChromaticMask"))
            return Enabled(materials, "_NSFXChromaticEnabled") && Enabled(materials, "_NSFXChromaticMode");
        if (HasSuffix(propertyName, "_NSFXChromaticSamples", "_NSFXChromaticDithering"))
            return Enabled(materials, "_NSFXChromaticEnabled") && Enabled(materials, "_NSFXChromaticMode") &&
                Any(materials, "_NSFXChromaticQuality", value => Mathf.RoundToInt(value) == 1);
        if (EndsWith(propertyName, "_NSFXChromaticDirection"))
            return Enabled(materials, "_NSFXChromaticEnabled") &&
                Any(materials, "_NSFXChromaticMode", value => Mathf.RoundToInt(value) == 1);
        if (EndsWith(propertyName, "_NSFXChromaticCenter"))
            return Enabled(materials, "_NSFXChromaticEnabled") &&
                Any(materials, "_NSFXChromaticMode", value => Mathf.RoundToInt(value) == 2);
        if (EndsWith(propertyName, "_NSFXNeonOrder")) return Enabled(materials, "_NSFXNeonEnabled");
        if (HasSuffix(propertyName, "_NSFXNeonColor", "_NSFXNeonBackground", "_NSFXNeonStrength", "_NSFXNeonBackgroundMix", "_NSFXNeonBrightness", "_NSFXNeonPosterize", "_NSFXNeonWidth", "_NSFXNeonGlow"))
            return Enabled(materials, "_NSFXNeonEnabled");

        // Color.
        if (EndsWith(propertyName, "_NSFXHSVSelectOrder")) return Enabled(materials, "_NSFXHSVSelectEnabled");
        if (HasSuffix(propertyName, "_NSFXHSVTarget", "_NSFXHSVRange", "_NSFXHSVSmooth", "_NSFXHSVDesaturate"))
            return Enabled(materials, "_NSFXHSVSelectEnabled");
        if (EndsWith(propertyName, "_NSFXHSVTransformOrder")) return Enabled(materials, "_NSFXHSVTransformEnabled");
        if (HasSuffix(propertyName, "_NSFXHSVTransformColor", "_NSFXHSVHueAmount", "_NSFXHSVHueSpeed", "_NSFXHSVSaturationAmount", "_NSFXHSVValueAmount"))
            return Enabled(materials, "_NSFXHSVTransformEnabled");
        if (EndsWith(propertyName, "_NSFXCorrectionOrder")) return Enabled(materials, "_NSFXCorrectionEnabled");
        if (HasSuffix(propertyName, "_NSFXACESEnabled", "_NSFXEmission", "_NSFXMixColor", "_NSFXMixFactor", "_NSFXGrayscale", "_NSFXContrast", "_NSFXGamma", "_NSFXBrightness", "_NSFXInvert"))
            return Enabled(materials, "_NSFXCorrectionEnabled");
        if (EndsWith(propertyName, "_NSFXPosterizeOrder")) return Enabled(materials, "_NSFXPosterizeEnabled");
        if (EndsWith(propertyName, "_NSFXPosterizeSteps")) return Enabled(materials, "_NSFXPosterizeEnabled");
        if (EndsWith(propertyName, "_NSFXDitherEnabled")) return Enabled(materials, "_NSFXPosterizeEnabled");
        if (HasSuffix(propertyName, "_NSFXDitherColorize", "_NSFXDitherTexture"))
            return Enabled(materials, "_NSFXPosterizeEnabled") && Enabled(materials, "_NSFXDitherEnabled");

        // Composite.
        if (EndsWith(propertyName, "_NSFXGlitchOrder")) return Enabled(materials, "_NSFXGlitchEnabled");
        if (HasSuffix(propertyName, "_NSFXGlitchBlockSize", "_NSFXGlitchBlock", "_NSFXGlitchLine", "_NSFXGlitchRate", "_NSFXGlitchActiveTime", "_NSFXGlitchPeriod"))
            return Enabled(materials, "_NSFXGlitchEnabled");
        if (EndsWith(propertyName, "_NSFXMaskOrder")) return Enabled(materials, "_NSFXMaskEnabled");
        if (HasSuffix(propertyName, "_NSFXMaskNoise", "_NSFXMaskTexture", "_NSFXMaskColor", "_NSFXMaskMix", "_NSFXMaskScroll"))
            return Enabled(materials, "_NSFXMaskEnabled");
        if (EndsWith(propertyName, "_NSFXOverlayOrder")) return Enabled(materials, "_NSFXOverlayEnabled");
        if (HasSuffix(propertyName, "_NSFXOverlayTexture", "_NSFXOverlayTint", "_NSFXOverlayOpacity", "_NSFXOverlayRotation", "_NSFXOverlayScroll", "_NSFXOverlayGrid", "_NSFXOverlaySheet"))
            return Enabled(materials, "_NSFXOverlayEnabled");
        if (HasSuffix(propertyName, "_NSFXOverlaySheetSize", "_NSFXOverlayFrames"))
            return Enabled(materials, "_NSFXOverlayEnabled") && Enabled(materials, "_NSFXOverlaySheet");
        if (EndsWith(propertyName, "_NSFXStaticOrder")) return Enabled(materials, "_NSFXStaticEnabled");
        if (HasSuffix(propertyName, "_NSFXStaticColor", "_NSFXStaticIntensity", "_NSFXStaticAlpha", "_NSFXStaticBrightness"))
            return Enabled(materials, "_NSFXStaticEnabled");
        if (EndsWith(propertyName, "_NSFXVignetteOrder")) return Enabled(materials, "_NSFXVignetteEnabled");
        if (HasSuffix(propertyName, "_NSFXVignetteColor", "_NSFXVignetteAlpha", "_NSFXVignetteWidth", "_NSFXVignetteShape", "_NSFXVignetteRounding"))
            return Enabled(materials, "_NSFXVignetteEnabled");

        matched = false;
        return true;
    }

    private static bool Enabled(Material[] materials, string suffix)
    {
        return Any(materials, suffix, value => value > 0.5f);
    }

    private static bool Any(Material[] materials, string suffix, Func<float, bool> predicate)
    {
        foreach (var material in materials)
        {
            string propertyName = ResolvePropertyName(material.shader, suffix);
            if (string.IsNullOrEmpty(propertyName) || !material.HasProperty(propertyName)) continue;

            int propertyIndex = material.shader.FindPropertyIndex(propertyName);
            bool isInteger = propertyIndex >= 0 &&
                material.shader.GetPropertyType(propertyIndex).ToString() == "Int";
            float value = isInteger
                ? material.GetInteger(propertyName)
                : material.GetFloat(propertyName);
            if (predicate(value)) return true;
        }
        return false;
    }

    private static string ResolvePropertyName(Shader shader, string suffix)
    {
        if (shader == null) return null;
        if (!PropertyNameCache.TryGetValue(shader, out var names))
        {
            names = Enumerable.Range(0, shader.GetPropertyCount()).Select(shader.GetPropertyName).ToArray();
            PropertyNameCache[shader] = names;
        }
        return names.FirstOrDefault(name => EndsWith(name, suffix));
    }

    private static bool HasSuffix(string propertyName, params string[] suffixes)
    {
        return suffixes.Any(suffix => EndsWith(propertyName, suffix));
    }

    private static bool EndsWith(string propertyName, string suffix)
    {
        return propertyName.EndsWith(suffix, StringComparison.Ordinal);
    }
}
