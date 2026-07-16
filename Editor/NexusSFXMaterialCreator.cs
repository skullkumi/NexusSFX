using UnityEditor;
using UnityEngine;

namespace jp.kumi.nexussfx
{
    internal static class NexusSFXMaterialCreator
    {
        [MenuItem("Assets/Create/NexusSFX Material", priority = 210)]
        private static void CreateMaterial()
        {
            var shader = Shader.Find("!Kumi/ScreenSpace/NexusSFX/Shared");
            if (shader == null)
            {
                Debug.LogError("!Kumi/ScreenSpace/NexusSFX/Shared was not found. Run Tools/NexusSFX/Validate Installation.");
                return;
            }

            var material = new Material(shader)
            {
                name = "New NexusSFX Material"
            };
            material.SetFloat("_NexusSFXMode", 1);
            ProjectWindowUtil.CreateAsset(material, "New NexusSFX Material.mat");
        }
    }
}
