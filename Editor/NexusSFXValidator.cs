using System;
using System.Linq;
using System.Text;
using UnityEditor;
using UnityEngine;

namespace jp.kumi.nexussfx
{
    internal static class NexusSFXValidator
    {
        // Validates the isolated NexusSFX hosts and all selected effect modules after each editor-domain reload.
        // Compiles every pass after a domain reload so shader regressions are visible immediately.
        private static readonly string[] ShaderNames =
        {
            "NexusSFX/Off",
            "NexusSFX/Shared",
            "NexusSFX/Per Object"
        };

        [InitializeOnLoadMethod]
        private static void ScheduleValidation()
        {
            EditorApplication.delayCall += () => Validate(false);
        }

        [MenuItem("Tools/NexusSFX/Validate Installation")]
        private static void ValidateFromMenu()
        {
            Validate(true);
        }

        /// <summary>
        /// Batch-mode entry point for release and CI validation.
        /// </summary>
        public static void ValidateBatch()
        {
            if (!Validate(false))
                throw new InvalidOperationException("NexusSFX shader validation failed. See the Unity log for details.");
        }

        private static bool Validate(bool showDialog)
        {
            var report = new StringBuilder("NexusSFX validation\n");
            bool valid = true;

            foreach (string shaderName in ShaderNames)
            {
                // Resolve the generated shader by name so validation works both from
                // Assets (UnityPackage) and Packages (VPM/UPM) installations.
                var shader = Shader.Find(shaderName);
                if (shader == null)
                {
                    report.Append("[Missing] ").Append(shaderName).Append('\n');
                    valid = false;
                    continue;
                }

                var material = new Material(shader);
                try
                {
                    for (int pass = 0; pass < material.passCount; pass++)
                        ShaderUtil.CompilePass(material, pass, true);
                }
                finally
                {
                    UnityEngine.Object.DestroyImmediate(material);
                }

                var errors = ShaderUtil.GetShaderMessages(shader)
                    .Where(message => message.severity.ToString() == "Error")
                    .ToArray();
                report.Append(errors.Length == 0 ? "[OK] " : "[Shader errors] ")
                    .Append(shaderName).Append(" - ").Append(errors.Length).Append(" errors\n");
                foreach (var error in errors.Take(8))
                    report.Append("  ").Append(error.file).Append(':').Append(error.line).Append(' ')
                        .Append(error.message).Append('\n');
                valid &= errors.Length == 0;
            }

            if (valid) Debug.Log(report.ToString());
            else Debug.LogError(report.ToString());
            if (showDialog) EditorUtility.DisplayDialog("NexusSFX", report.ToString(), "OK");
            return valid;
        }
    }
}
