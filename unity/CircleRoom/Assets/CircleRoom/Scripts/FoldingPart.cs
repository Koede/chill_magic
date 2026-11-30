using System;
using UnityEngine;

namespace Wrenhaven
{
    // One piece of furniture that folds out of the wall: a set of transforms eased between "away" and "out".
    public class FoldingPart : MonoBehaviour
    {
        [Serializable]
        public class Piece
        {
            public Transform target;
            public Vector3 awayPosition, outPosition;
            public Quaternion awayRotation, outRotation;
            public Vector3 awayScale, outScale;
            public bool awayVisible, outVisible;
        }

        public string partName;
        public bool isOut;
        public float seconds = 2f;
        public Piece[] pieces;

        [Header("Prompt (leave range at 0 for none)")]
        public Vector3 promptPoint;
        public float promptRange;
        public string showText, hideText;

        float t;

        void Start()
        {
            t = isOut ? 1f : 0f;
            Apply();
        }

        void Update()
        {
            float goal = isOut ? 1f : 0f;
            if (Mathf.Approximately(t, goal)) return;
            t = Mathf.MoveTowards(t, goal, Time.deltaTime / Mathf.Max(0.05f, seconds));
            Apply();
        }

        public void Apply() => Pose(Application.isPlaying ? t : (isOut ? 1f : 0f));

        void Pose(float amount)
        {
            float e = Mathf.SmoothStep(0f, 1f, amount);
            foreach (var p in pieces)
            {
                if (p.target == null) continue;
                p.target.localPosition = Vector3.LerpUnclamped(p.awayPosition, p.outPosition, e);
                p.target.localRotation = Quaternion.SlerpUnclamped(p.awayRotation, p.outRotation, e);
                p.target.localScale = Vector3.LerpUnclamped(p.awayScale, p.outScale, e);
                // something that only exists in one pose appears as soon as the move starts
                bool visible = amount <= 0f ? p.awayVisible : amount >= 1f ? p.outVisible : p.awayVisible || p.outVisible;
                if (p.target.gameObject.activeSelf != visible) p.target.gameObject.SetActive(visible);
            }
        }
    }
}
