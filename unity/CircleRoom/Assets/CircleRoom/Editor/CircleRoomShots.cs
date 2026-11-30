using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

namespace Wrenhaven.EditorTools
{
    // Builds the scene and saves four pictures of it to Shots/. From the command line (no -nographics):
    // Unity.exe -batchmode -quit -projectPath . -executeMethod Wrenhaven.EditorTools.CircleRoomShots.BuildAndShoot
    public static class CircleRoomShots
    {
        public static void BuildAndShoot()
        {
            CircleRoomBuilder.Build();
            Shoot();
        }

        [MenuItem("Wrenhaven/Save Pictures of the Circle Room")]
        public static void Shoot()
        {
            var cam = Camera.main;
            if (cam == null) throw new System.Exception("Circle room: no camera, so the scene was not built.");
            Vector3 home = cam.transform.position;
            Quaternion facing = cam.transform.rotation;
            var target = new RenderTexture(1280, 800, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB);
            var image = new Texture2D(1280, 800, TextureFormat.RGB24, false);
            Directory.CreateDirectory("Shots");
            Vector3 eye = new Vector3(-1.36f, 1.62f, 1.2f);
            var views = new (string name, Vector3 toward)[]
            {
                ("start", Vector3.zero), ("bed", Vector3.right), ("window", Vector3.left),
                ("desk", Vector3.back), ("stove", Vector3.forward),
            };
            foreach (var (name, toward) in views)
            {
                if (name == "start") cam.transform.SetPositionAndRotation(home, facing);
                else
                {
                    cam.transform.position = eye - toward * 0.9f;
                    cam.transform.rotation = Quaternion.LookRotation(toward + Vector3.down * 0.15f);
                }
                cam.targetTexture = target;
                cam.Render();
                RenderTexture.active = target;
                image.ReadPixels(new Rect(0, 0, 1280, 800), 0, 0);
                image.Apply();
                File.WriteAllBytes("Shots/" + name + ".png", image.EncodeToPNG());
            }
            RenderTexture.active = null;
            cam.targetTexture = null;
            cam.transform.SetPositionAndRotation(home, facing);
            Debug.Log("Circle room: pictures saved to Shots/.");
        }
    }
}
