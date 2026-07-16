using jp.lilxyzw.shadercore;
using UnityEditor;
using UnityEngine;
using UnityEngine.UIElements;

#if !UNITY_6000_1_OR_NEWER
using MaterialProperty = jp.lilxyzw.shadercore.MaterialProperty;
#endif

namespace jp.kumi.nexussfx
{
    internal static class NexusSFXRenderQueueDrawer
    {
        private const string QueueProperty = "_NexusSFXRenderQueue";

        [InitializeOnLoadMethod]
        private static void Initialize()
        {
            AttributeActions.AddDrawer("NexusSFXRenderQueue", Draw);
        }

        private static void Draw(SCMaterialEditor editor, MaterialProperty property, string args, VisualElement container)
        {
            var firstMaterial = property.targets != null && property.targets.Length > 0
                ? property.targets[0] as Material
                : null;
            bool enabled = !property.hasMixedValue && property.floatValue > 0.5f;
            int queue = firstMaterial != null && firstMaterial.HasProperty(QueueProperty)
                ? Mathf.RoundToInt(firstMaterial.GetFloat(QueueProperty))
                : 4002;

            var toggle = new Toggle(property.displayName) { value = enabled };
            var queueField = new IntegerField("Render Queue") { value = queue };
            queueField.SetEnabled(enabled);

            void Apply(bool useCustomQueue, int queueValue)
            {
                if (property.targets == null || property.targets.Length == 0) return;
                queueValue = Mathf.Max(0, queueValue);
                Undo.RecordObjects(property.targets, "Change NexusSFX Render Queue");
                foreach (var target in property.targets)
                {
                    if (target is not Material material) continue;
                    material.SetFloat(property.name, useCustomQueue ? 1.0f : 0.0f);
                    if (material.HasProperty(QueueProperty)) material.SetFloat(QueueProperty, queueValue);
                    material.renderQueue = useCustomQueue ? queueValue : -1;
                    EditorUtility.SetDirty(material);
                }
            }

            toggle.RegisterValueChangedCallback(evt =>
            {
                queueField.SetEnabled(evt.newValue);
                Apply(evt.newValue, queueField.value);
                editor.Repaint();
            });
            queueField.RegisterValueChangedCallback(evt => Apply(toggle.value, evt.newValue));

            container.Add(toggle);
            container.Add(queueField);
        }
    }
}
