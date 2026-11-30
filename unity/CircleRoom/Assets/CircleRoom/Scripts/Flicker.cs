using UnityEngine;

namespace Wrenhaven
{
    // Candle and fire light: a slow wander in brightness.
    [RequireComponent(typeof(Light))]
    public class Flicker : MonoBehaviour
    {
        public float amount = 0.08f;
        Light lamp;
        float baseIntensity, offset;

        void Start()
        {
            lamp = GetComponent<Light>();
            baseIntensity = lamp.intensity;
            offset = Random.value * 100f;
        }

        void Update()
        {
            float n = Mathf.PerlinNoise(offset, Time.time * 4f) - 0.5f;
            lamp.intensity = baseIntensity * (1f + 2f * amount * n);
        }
    }
}
