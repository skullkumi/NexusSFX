using UnityEditor;
using UnityEngine;

namespace jp.kumi.nexussfx
{
    internal static class NexusSFXGrabPassValidator
    {
        [MenuItem("Tools/NexusSFX/Validate GrabPass Rendering")]
        private static void ValidateFromMenu()
        {
            Validate(true);
        }

        internal static bool Validate(bool showDialog)
        {
            bool shared = ValidateShader("!Kumi/ScreenSpace/NexusSFX/Shared", out var sharedColor, out var sharedOrderDelta);
            bool perObject = ValidateShader("!Kumi/ScreenSpace/NexusSFX/Per Object", out var perObjectColor, out var perObjectOrderDelta);
            string report =
                $"Shared: {(shared ? "OK" : "FAILED")} ({FormatColor(sharedColor)}, Order Δ {sharedOrderDelta:F3})\n" +
                $"Per Object: {(perObject ? "OK" : "FAILED")} ({FormatColor(perObjectColor)}, Order Δ {perObjectOrderDelta:F3})";

            report =
                $"Shared: {(shared ? "OK" : "FAILED")} ({FormatColor(sharedColor)}, Order Delta {sharedOrderDelta:F3})\n" +
                $"Per Object: {(perObject ? "OK" : "FAILED")} ({FormatColor(perObjectColor)}, Order Delta {perObjectOrderDelta:F3})";
            if (shared && perObject) Debug.Log("NexusSFX GrabPass rendering validation\n" + report);
            else Debug.LogError("NexusSFX GrabPass rendering validation\n" + report);
            if (showDialog) EditorUtility.DisplayDialog("NexusSFX GrabPass", report, "OK");
            return shared && perObject;
        }

        private static bool ValidateShader(string shaderName, out Color centerColor, out float orderDelta)
        {
            centerColor = Color.clear;
            orderDelta = 0.0f;
            var shader = Shader.Find(shaderName);
            var backgroundShader = Shader.Find("Unlit/Color");
            if (shader == null || backgroundShader == null) return false;

            GameObject cameraObject = null;
            GameObject backgroundObject = null;
            GameObject effectObject = null;
            Material backgroundMaterial = null;
            Material effectMaterial = null;
            RenderTexture target = null;
            Texture2D result = null;

            try
            {
                cameraObject = new GameObject("NexusSFX GrabPass Test Camera") { hideFlags = HideFlags.HideAndDontSave };
                var camera = cameraObject.AddComponent<Camera>();
                camera.enabled = false;
                camera.orthographic = true;
                camera.orthographicSize = 1.0f;
                camera.aspect = 1.0f;
                camera.nearClipPlane = 0.01f;
                camera.farClipPlane = 10.0f;
                camera.clearFlags = CameraClearFlags.SolidColor;
                camera.backgroundColor = Color.black;

                backgroundObject = GameObject.CreatePrimitive(PrimitiveType.Quad);
                backgroundObject.name = "NexusSFX GrabPass Test Background";
                backgroundObject.hideFlags = HideFlags.HideAndDontSave;
                backgroundObject.transform.SetPositionAndRotation(new Vector3(0, 0, 2), Quaternion.identity);
                backgroundObject.transform.localScale = Vector3.one * 2.2f;
                backgroundMaterial = new Material(backgroundShader) { hideFlags = HideFlags.HideAndDontSave };
                backgroundMaterial.color = Color.green;
                backgroundMaterial.renderQueue = 2000;
                backgroundObject.GetComponent<Renderer>().sharedMaterial = backgroundMaterial;

                effectObject = GameObject.CreatePrimitive(PrimitiveType.Quad);
                effectObject.name = "NexusSFX GrabPass Test Effect";
                effectObject.hideFlags = HideFlags.HideAndDontSave;
                effectObject.transform.SetPositionAndRotation(new Vector3(0, 0, 1), Quaternion.identity);
                effectObject.transform.localScale = Vector3.one * 2.2f;
                effectMaterial = new Material(shader) { hideFlags = HideFlags.HideAndDontSave };
                // The validator positions a regular world-space Quad. Vertex Move is
                // validated by shader compilation; disable it for this GrabPass test.
                effectMaterial.SetFloat("_NexusSFXVertexMove", 0.0f);
                effectMaterial.SetFloat("_NexusSFXDistanceMode", 2.0f);
                effectMaterial.SetFloat("_NexusSFXMirrorMode", 1.0f);
                effectMaterial.SetFloat("_NexusSFXOpacity", 1.0f);
                effectMaterial.SetColor("_NexusSFXGrabTint", new Color(0.5f, 0.5f, 0.5f, 1.0f));
                effectMaterial.renderQueue = 4002;
                effectObject.GetComponent<Renderer>().sharedMaterial = effectMaterial;

                target = RenderTexture.GetTemporary(64, 64, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.Linear);
                camera.targetTexture = target;
                var previous = RenderTexture.active;
                RenderTexture.active = target;
                result = new Texture2D(64, 64, TextureFormat.RGBA32, false, true) { hideFlags = HideFlags.HideAndDontSave };
                centerColor = RenderCenter(camera, result);
                RenderTexture.active = previous;

                // A 0.5 sRGB tint is about 0.214 in the linear test target. Keep this
                // test focused on the screen capture itself; module effects are tested
                // independently so a module cannot make GrabPass look broken.
                bool grabPassValid = centerColor.r < 0.03f && centerColor.g > 0.12f &&
                    centerColor.g < 0.30f && centerColor.b < 0.03f;

                string overlayEnabled = FindProperty(shader, "_NSFXOverlayEnabled");
                string overlayOrder = FindProperty(shader, "_NSFXOverlayOrder");
                string overlayTint = FindProperty(shader, "_NSFXOverlayTint");
                string overlayOpacity = FindProperty(shader, "_NSFXOverlayOpacity");
                string vignetteEnabled = FindProperty(shader, "_NSFXVignetteEnabled");
                string vignetteOrder = FindProperty(shader, "_NSFXVignetteOrder");
                string vignetteColor = FindProperty(shader, "_NSFXVignetteColor");
                string vignetteAlpha = FindProperty(shader, "_NSFXVignetteAlpha");
                if (string.IsNullOrEmpty(overlayEnabled) || string.IsNullOrEmpty(overlayOrder) ||
                    string.IsNullOrEmpty(overlayTint) || string.IsNullOrEmpty(overlayOpacity) ||
                    string.IsNullOrEmpty(vignetteEnabled) || string.IsNullOrEmpty(vignetteOrder) ||
                    string.IsNullOrEmpty(vignetteColor) || string.IsNullOrEmpty(vignetteAlpha)) return false;

                SetNumber(effectMaterial, overlayEnabled, 1);
                SetNumber(effectMaterial, vignetteEnabled, 1);
                effectMaterial.SetColor(overlayTint, Color.red);
                effectMaterial.SetFloat(overlayOpacity, 1.0f);
                effectMaterial.SetColor(vignetteColor, Color.blue);
                effectMaterial.SetFloat(vignetteAlpha, 0.5f);

                SetNumber(effectMaterial, overlayOrder, 10);
                SetNumber(effectMaterial, vignetteOrder, 20);
                RenderTexture.active = target;
                Color overlayFirst = RenderCenter(camera, result);
                SetNumber(effectMaterial, overlayOrder, 20);
                SetNumber(effectMaterial, vignetteOrder, 10);
                Color vignetteFirst = RenderCenter(camera, result);
                RenderTexture.active = previous;
                orderDelta = Mathf.Max(
                    Mathf.Abs(overlayFirst.r - vignetteFirst.r),
                    Mathf.Max(Mathf.Abs(overlayFirst.g - vignetteFirst.g), Mathf.Abs(overlayFirst.b - vignetteFirst.b)));
                return grabPassValid && orderDelta > 0.08f;
            }
            finally
            {
                if (cameraObject != null) Object.DestroyImmediate(cameraObject);
                if (backgroundObject != null) Object.DestroyImmediate(backgroundObject);
                if (effectObject != null) Object.DestroyImmediate(effectObject);
                if (backgroundMaterial != null) Object.DestroyImmediate(backgroundMaterial);
                if (effectMaterial != null) Object.DestroyImmediate(effectMaterial);
                if (result != null) Object.DestroyImmediate(result);
                if (target != null) RenderTexture.ReleaseTemporary(target);
            }
        }

        private static string FormatColor(Color color)
        {
            return $"R {color.r:F3}, G {color.g:F3}, B {color.b:F3}";
        }

        private static Color RenderCenter(Camera camera, Texture2D result)
        {
            camera.Render();
            result.ReadPixels(new Rect(0, 0, 64, 64), 0, 0, false);
            result.Apply(false, false);
            return result.GetPixel(32, 32);
        }

        private static string FindProperty(Shader shader, string suffix)
        {
            for (int i = 0; i < shader.GetPropertyCount(); i++)
            {
                string propertyName = shader.GetPropertyName(i);
                if (propertyName.EndsWith(suffix, System.StringComparison.Ordinal)) return propertyName;
            }
            return null;
        }

        private static void SetNumber(Material material, string propertyName, int value)
        {
            int index = material.shader.FindPropertyIndex(propertyName);
            if (index >= 0 && material.shader.GetPropertyType(index).ToString() == "Int")
                material.SetInteger(propertyName, value);
            else
                material.SetFloat(propertyName, value);
        }

    }
}
