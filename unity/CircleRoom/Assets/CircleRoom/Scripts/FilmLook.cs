using UnityEngine;

namespace Wrenhaven
{
    // The web room's film curve (ACES), exposure and vignette, so lamplight rolls off softly instead of clipping.
    [ExecuteAlways]
    [RequireComponent(typeof(Camera))]
    public class FilmLook : MonoBehaviour
    {
        public Shader shader;
        [Range(0.25f, 4f)] public float exposure = 1.2f;
        [Range(0f, 1f)] public float vignette = 0.35f;
        Material material;

        void OnRenderImage(RenderTexture source, RenderTexture destination)
        {
            if (shader == null) { Graphics.Blit(source, destination); return; }
            if (material == null) material = new Material(shader) { hideFlags = HideFlags.HideAndDontSave };
            material.SetFloat("_Exposure", exposure);
            material.SetFloat("_Vignette", vignette);
            Graphics.Blit(source, destination, material);
        }
    }
}
