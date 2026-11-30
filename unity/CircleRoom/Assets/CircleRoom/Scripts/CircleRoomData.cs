using System;
using UnityEngine;

namespace Wrenhaven
{
    // The shape of CircleRoom.json, written by scripts/unity/export_circle_room.js.
    // Positions are in the web room's coordinates (right-handed); use Convert to bring them into Unity.
    [Serializable]
    public class RoomData
    {
        public float[] spawn;
        public float yaw;
        public float[] centre;
        public float radius;
        public float exposure;
        public Box[] solids;
        public Den den;
        public LightInfo[] lights;
        public GlowInfo[] glows;
        public PartInfo[] parts;
        public Prompt[] prompts;
        public string[] hidden;      // in the model, but switched off for now (stand-ins, bed linen for when you are in it)
        public Person[] people;
    }

    [Serializable] public class Box { public float x0, x1, z0, z1; }

    // the bubble den: a smaller round floor, a few steps down, overlapping the tower
    [Serializable] public class Den { public float x, z, r, y, d, th, half, phi, back, step, rise; }

    [Serializable]
    public class LightInfo
    {
        public string type, parent;
        public float[] color, pos, target, ground;
        public float intensity, range, angle;
        public bool shadow;
    }

    [Serializable]
    public class GlowInfo
    {
        public float[] pos, size, color;
        public float alpha;
        public bool flame;
        public string parent;
    }

    [Serializable] public class PartInfo { public string name; public float start; public Move[] moves; }
    [Serializable] public class Move { public string node; public Pose away, @out; }
    [Serializable] public class Pose { public float[] p, q, s; public bool v; }
    [Serializable] public class Person { public string name, node, doing; }
    [Serializable] public class Prompt { public string part; public float[] pos; public float range; }

    public static class Convert
    {
        // glTFast mirrors the X axis on import; everything read from the JSON has to match.
        public static Vector3 Point(float[] a) => new Vector3(-a[0], a[1], a[2]);
        public static Quaternion Rotation(float[] q) => new Quaternion(q[0], -q[1], -q[2], q[3]);
        public static Vector3 Scale(float[] s) => new Vector3(s[0], s[1], s[2]);
        public static Color Colour(float[] linear) => new Color(linear[0], linear[1], linear[2], 1f).gamma;
    }
}
