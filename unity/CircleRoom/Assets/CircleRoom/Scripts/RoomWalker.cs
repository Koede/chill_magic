using UnityEngine;

namespace Wrenhaven
{
    // First-person walking, with the same floor plan as the web room: the round tower floor, the bubble den
    // and its steps, the closet aisle, and a box around each piece of furniture. All the sums are done in the
    // web room's coordinates, so X is mirrored on the way in and out.
    [RequireComponent(typeof(Camera))]
    public class RoomWalker : MonoBehaviour
    {
        public TextAsset roomData;
        public float walkSpeed = 1.55f, runSpeed = 2.6f, eyeHeight = 1.62f;
        public float mouseSensitivity = 2f;

        const float Body = 0.26f;
        RoomData room;
        float yaw, pitch, floor, bob;
        Vector2 plan;               // where you stand, in web coordinates (x, z)
        FoldingPart[] parts;
        FoldingPart aimed;
        GUIStyle hintStyle;

        void Start()
        {
            room = JsonUtility.FromJson<RoomData>(roomData.text);
            parts = FindObjectsOfType<FoldingPart>();
            plan = new Vector2(-transform.position.x, transform.position.z);
            var e = transform.eulerAngles;
            yaw = e.y;
            pitch = e.x > 180f ? e.x - 360f : e.x;
            Grab(true);
        }

        void Grab(bool on)
        {
            Cursor.lockState = on ? CursorLockMode.Locked : CursorLockMode.None;
            Cursor.visible = !on;
        }

        void Update()
        {
            if (Input.GetKeyDown(KeyCode.Escape)) Grab(false);
            if (Input.GetMouseButtonDown(0) && Cursor.lockState != CursorLockMode.Locked) { Grab(true); return; }

            if (Cursor.lockState == CursorLockMode.Locked)
            {
                yaw += Input.GetAxisRaw("Mouse X") * mouseSensitivity;
                pitch = Mathf.Clamp(pitch - Input.GetAxisRaw("Mouse Y") * mouseSensitivity, -80f, 80f);
            }
            transform.rotation = Quaternion.Euler(pitch, yaw, 0f);

            float f = Axis(KeyCode.W, KeyCode.UpArrow) - Axis(KeyCode.S, KeyCode.DownArrow);
            float s = Axis(KeyCode.D, KeyCode.RightArrow) - Axis(KeyCode.A, KeyCode.LeftArrow);
            var wish = Quaternion.Euler(0f, yaw, 0f) * new Vector3(s, 0f, f);
            if (wish.sqrMagnitude > 1f) wish.Normalize();
            float speed = (Input.GetKey(KeyCode.LeftShift) || Input.GetKey(KeyCode.RightShift)) ? runSpeed : walkSpeed;
            float step = speed * Mathf.Min(Time.deltaTime, 0.05f);
            plan.x -= wish.x * step;
            plan.y += wish.z * step;
            plan = Collide(plan);
            bob += wish.magnitude * step * 3.4f;

            floor = Mathf.Lerp(floor, FloorHeight(plan), Mathf.Min(1f, Time.deltaTime * 10f));
            transform.position = new Vector3(-plan.x, eyeHeight + floor + Mathf.Sin(bob * 2f) * 0.012f, plan.y);

            aimed = Aimed();
            if (aimed != null && (Input.GetKeyDown(KeyCode.E) || Input.GetKeyDown(KeyCode.Return))) aimed.isOut = !aimed.isOut;
        }

        static float Axis(KeyCode a, KeyCode b) => Input.GetKey(a) || Input.GetKey(b) ? 1f : 0f;

        FoldingPart Aimed()
        {
            FoldingPart best = null;
            float bestDot = 0.72f;
            foreach (var p in parts)
            {
                if (p.promptRange <= 0f) continue;
                Vector3 to = p.promptPoint - transform.position;
                if (to.magnitude > p.promptRange) continue;
                float dot = Vector3.Dot(transform.forward, to.normalized);
                if (dot > bestDot) { bestDot = dot; best = p; }
            }
            return best;
        }

        void OnGUI()
        {
            if (aimed == null) return;
            if (hintStyle == null)
            {
                hintStyle = new GUIStyle(GUI.skin.label) { alignment = TextAnchor.MiddleCenter, fontStyle = FontStyle.Italic };
                hintStyle.normal.textColor = new Color(0.95f, 0.92f, 0.84f);
            }
            hintStyle.fontSize = Mathf.RoundToInt(Screen.height * 0.025f);
            GUI.Label(new Rect(0, Screen.height * 0.85f, Screen.width, Screen.height * 0.06f),
                "E   " + (aimed.isOut ? aimed.hideText : aimed.showText), hintStyle);
        }

        // ---------- the floor plan, ported from collide() and DEN.floorY in web/bedroom/playable.html ----------
        Vector2 Collide(Vector2 p)
        {
            float cx = room.centre[0], cz = room.centre[2], radius = room.radius;
            var den = room.den;
            float dx0 = p.x - cx, dz0 = p.y - cz, d0 = Mathf.Sqrt(dx0 * dx0 + dz0 * dz0), lim = radius - Body - 0.02f;
            float dwx = cx + den.z, dwz = cz - den.x, ex = p.x - dwx, ez = p.y - dwz;
            float de = Mathf.Max(Mathf.Sqrt(ex * ex + ez * ez), 1e-5f), dlim = den.r - Body - 0.02f;
            if (d0 > lim && de > dlim)
            {
                float px = cz - p.y, pz = p.x - cx;
                bool inAisle = pz > 1.5f && Mathf.Abs(px) < 0.14f && pz < 3.3f;
                float ux = Mathf.Cos(den.th * Mathf.Deg2Rad), uz = Mathf.Sin(den.th * Mathf.Deg2Rad);
                float along = px * ux + pz * uz, lat = pz * ux - px * uz;
                float width = radius * Mathf.Sin(den.half * Mathf.Deg2Rad) - Body - 0.02f;
                bool inSteps = along > 1.5f && along < den.d && Mathf.Abs(lat) < width;
                if (!inAisle && !inSteps)
                {
                    float ax = Mathf.Clamp(px, -0.14f, 0.14f), az = Mathf.Clamp(pz, 1.5f, 3.3f);
                    float dA = new Vector2(px - ax, pz - az).magnitude, dT = d0 - lim, dD = de - dlim;
                    float sa = Mathf.Clamp(along, 1.5f, den.d), sl = Mathf.Clamp(lat, -width, width);
                    float dS = new Vector2(along - sa, lat - sl).magnitude;
                    float m = Mathf.Min(Mathf.Min(dA, dT), Mathf.Min(dD, dS));
                    if (m == dS) { float qx = sa * ux - sl * uz, qz = sa * uz + sl * ux; p = new Vector2(cx + qz, cz - qx); }
                    else if (m == dA) p = new Vector2(cx + az, cz - ax);
                    else if (m == dD) p = new Vector2(dwx + ex / de * dlim, dwz + ez / de * dlim);
                    else p = new Vector2(cx + dx0 / d0 * lim, cz + dz0 / d0 * lim);
                }
            }
            foreach (var c in room.solids)
            {
                float nx = Mathf.Clamp(p.x, c.x0, c.x1), nz = Mathf.Clamp(p.y, c.z0, c.z1);
                float dx = p.x - nx, dz = p.y - nz, d2 = dx * dx + dz * dz;
                if (d2 >= Body * Body) continue;
                if (d2 > 1e-8f) { float d = Mathf.Sqrt(d2); p = new Vector2(nx + dx / d * Body, nz + dz / d * Body); }
                else
                {
                    float l = p.x - c.x0, r = c.x1 - p.x, n = p.y - c.z0, f = c.z1 - p.y, m = Mathf.Min(Mathf.Min(l, r), Mathf.Min(n, f));
                    if (m == l) p.x = c.x0 - Body; else if (m == r) p.x = c.x1 + Body; else if (m == n) p.y = c.z0 - Body; else p.y = c.z1 + Body;
                }
            }
            return p;
        }

        float FloorHeight(Vector2 p)
        {
            var den = room.den;
            float px = room.centre[2] - p.y, pz = p.x - room.centre[0];
            float dd = new Vector2(px - den.x, pz - den.z).magnitude;
            if (dd > den.r) return 0f;
            float b = Mathf.DeltaAngle(den.back, Mathf.Atan2(pz - den.z, px - den.x) * Mathf.Rad2Deg);
            if (Mathf.Abs(b) > den.phi + 2f) return den.y;
            int k = Mathf.FloorToInt((den.r - dd) / den.step);
            return k >= 2 ? den.y : -(k + 1) * den.rise;
        }
    }
}
