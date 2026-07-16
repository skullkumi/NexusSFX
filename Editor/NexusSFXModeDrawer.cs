using System.Collections.Generic;
using jp.lilxyzw.shadercore;
using UnityEditor;
using UnityEngine;
using UnityEngine.UIElements;

#if !UNITY_6000_1_OR_NEWER
using MaterialProperty = jp.lilxyzw.shadercore.MaterialProperty;
#endif

namespace jp.kumi.nexussfx
{
    internal static class NexusSFXModeDrawer
    {
        private static readonly List<string> ModeNames = new() { "Off", "Shared", "Per Object" };
        private static readonly string[] ShaderNames =
        {
            "!Kumi/ScreenSpace/NexusSFX/Off",
            "!Kumi/ScreenSpace/NexusSFX/Shared",
            "!Kumi/ScreenSpace/NexusSFX/Per Object"
        };

        [InitializeOnLoadMethod]
        private static void Initialize()
        {
            AttributeActions.AddDrawer("NexusSFXMode", DrawMode);
        }

        private static void DrawMode(SCMaterialEditor editor, MaterialProperty property, string args, VisualElement container)
        {
            int current = property.hasMixedValue ? 0 : Mathf.Clamp(property.intValue, 0, 2);
            if (editor.shader != null)
            {
                int editorShaderMode = System.Array.IndexOf(ShaderNames, editor.shader.name);
                if (editorShaderMode >= 0) current = editorShaderMode;
            }
            else if (!property.hasMixedValue && property.targets != null && property.targets.Length > 0 &&
                property.targets[0] is Material currentMaterial && currentMaterial.shader != null)
            {
                int shaderMode = System.Array.IndexOf(ShaderNames, currentMaterial.shader.name);
                if (shaderMode >= 0) current = shaderMode;
            }
            var popup = new PopupField<string>("Grab Mode", ModeNames, current);
            popup.tooltip = "Off performs no GrabPass. Shared is recommended. Per Object captures before every renderer.";
            popup.RegisterValueChangedCallback(evt =>
            {
                int mode = ModeNames.IndexOf(evt.newValue);
                if (mode < 0) return;
                var shader = Shader.Find(ShaderNames[mode]);
                if (shader == null)
                {
                    Debug.LogError($"NexusSFX shader was not found: {ShaderNames[mode]}");
                    popup.SetValueWithoutNotify(evt.previousValue);
                    return;
                }

                var targets = property.targets;
                if (targets == null || targets.Length == 0) return;

                Undo.RecordObjects(targets, "Change NexusSFX Grab Mode");
                foreach (var target in targets)
                {
                    if (target is not Material material) continue;
                    int renderQueue = material.renderQueue;
                    bool instancing = material.enableInstancing;
                    bool doubleSidedGI = material.doubleSidedGI;
                    material.shader = shader;
                    material.SetFloat("_NexusSFXMode", mode);
                    material.renderQueue = renderQueue;
                    material.enableInstancing = instancing;
                    material.doubleSidedGI = doubleSidedGI;
                    EditorUtility.SetDirty(material);
                }
                // Switching the shader invalidates the MaterialProperty instances used by the
                // current visual tree. Rebuild the inspector on the next editor tick instead of
                // broadcasting SCUpdateEvent to those stale elements synchronously.
                popup.SetValueWithoutNotify(ModeNames[mode]);
                popup.SetEnabled(false);
                EditorApplication.delayCall += () =>
                {
                    if (editor == null) return;
                    editor.NotifyShaderChanged();
                    editor.UpdateInspectorGUI();
                    editor.Repaint();
                    ActiveEditorTracker.sharedTracker.ForceRebuild();
                };
            });
            container.Add(popup);

            var help = new HelpBox(
                "Shared minimizes screen copies. Per Object is more accurate for render order but is significantly more expensive.",
                HelpBoxMessageType.Info);
            container.Add(help);
        }
    }
}
