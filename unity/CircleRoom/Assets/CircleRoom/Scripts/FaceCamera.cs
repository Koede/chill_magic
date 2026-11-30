using UnityEngine;

namespace Wrenhaven
{
    // Keeps a flame or halo quad turned toward whoever is looking.
    public class FaceCamera : MonoBehaviour
    {
        public bool uprightOnly;

        void OnWillRenderObject()
        {
            var cam = Camera.current;
            if (cam == null) return;
            if (uprightOnly)
            {
                Vector3 to = transform.position - cam.transform.position;
                to.y = 0f;
                if (to.sqrMagnitude > 1e-4f) transform.rotation = Quaternion.LookRotation(to);
            }
            else transform.rotation = cam.transform.rotation;
        }
    }
}
