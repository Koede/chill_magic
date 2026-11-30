using System.Collections.Generic;
using System.IO;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

namespace Wrenhaven.EditorTools
{
    // Puts the scene together from the exported model and its JSON: lights, flames, windows, folding furniture,
    // the player and the sound of rain. Run it again after a new export.
    public static class CircleRoomBuilder
    {
        const string Root = "Assets/CircleRoom";
        const string ModelPath = Root + "/Model/CircleRoom.glb";
        const string DataPath = Root + "/Model/CircleRoom.json";
        const string ScenePath = Root + "/Scenes/CircleRoom.unity";
        const string AudioPath = Root + "/Audio/";

        // overall brightness of the lamps; change it and rebuild if the room is too dim or too hot
        const float LampScale = 1f;
        // stands in for the light bouncing round the room, which the web page gets from its own probe
        const float AmbientScale = 2.5f;

        [InitializeOnLoadMethod]
        static void BuildOnFirstOpen()
        {
            EditorApplication.delayCall += () =>
            {
                if (Application.isBatchMode || File.Exists(ScenePath)) return;
                if (AssetDatabase.LoadAssetAtPath<GameObject>(ModelPath) != null) Build();
            };
        }

        [MenuItem("Wrenhaven/Build Circle Room Scene")]
        public static void Build()
        {
            var model = AssetDatabase.LoadAssetAtPath<GameObject>(ModelPath);
            var json = AssetDatabase.LoadAssetAtPath<TextAsset>(DataPath);
            if (model == null || json == null)
            {
                Debug.LogError("Circle room: could not load " + ModelPath + " or " + DataPath +
                               ". Check that the glTFast package finished installing, then run this again.");
                return;
            }
            var data = JsonUtility.FromJson<RoomData>(json.text);

            ProjectSettings();
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);

            var room = (GameObject)PrefabUtility.InstantiatePrefab(model, scene);
            PrefabUtility.UnpackPrefabInstance(room, PrefabUnpackMode.Completely, InteractionMode.AutomatedAction);
            var nodes = new Dictionary<string, Transform>();
            foreach (var t in room.GetComponentsInChildren<Transform>(true))
                if (!nodes.ContainsKey(t.name)) nodes.Add(t.name, t);

            Effects(room);
            foreach (var name in data.hidden ?? new string[0])
                if (nodes.TryGetValue(name, out var off)) off.gameObject.SetActive(false);
            foreach (var person in data.people ?? new Person[0])
                if (nodes.TryGetValue(person.node, out var who)) who.name = char.ToUpper(person.name[0]) + person.name.Substring(1) + " (" + person.doing + ")";
            Lights(data, nodes);
            Glows(data, nodes);
            Parts(data, nodes);          // last, so lamps and glows already ride on their nodes
            Player(data, json);
            Sounds(data, nodes);
            Motes(data);
            Ambient(data);

            Directory.CreateDirectory(Root + "/Scenes");
            EditorSceneManager.SaveScene(scene, ScenePath);
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
            Debug.Log("Circle room built: " + nodes.Count + " nodes, " + data.lights.Length + " lights, " +
                      data.glows.Length + " glows. Press Play.");
        }

        static void ProjectSettings()
        {
            PlayerSettings.colorSpace = ColorSpace.Linear;
            PlayerSettings.productName = "Circle Room";
            GraphicsSettings.lightsUseLinearIntensity = true;
            QualitySettings.pixelLightCount = 24;
            QualitySettings.shadows = ShadowQuality.All;
            QualitySettings.shadowDistance = 20f;
            QualitySettings.shadowResolution = ShadowResolution.High;
        }

        static Material SavedMaterial(string name, string shaderName)
        {
            string path = Root + "/Materials/" + name + ".mat";
            var found = AssetDatabase.LoadAssetAtPath<Material>(path);
            if (found != null) return found;
            Directory.CreateDirectory(Root + "/Materials");
            AssetDatabase.Refresh();
            var m = new Material(Shader.Find(shaderName));
            AssetDatabase.CreateAsset(m, path);
            return m;
        }

        // the exporter names the page's two custom shaders fx_window_N and fx_fire_N
        static void Effects(GameObject room)
        {
            var window = SavedMaterial("RainWindow", "Wrenhaven/RainWindow");
            var fire = SavedMaterial("StoveFire", "Wrenhaven/StoveFire");
            foreach (var r in room.GetComponentsInChildren<Renderer>(true))
            {
                var mats = r.sharedMaterials;
                bool changed = false;
                for (int i = 0; i < mats.Length; i++)
                {
                    if (mats[i] == null) continue;
                    if (mats[i].name.StartsWith("fx_window")) { mats[i] = window; changed = true; }
                    else if (mats[i].name.StartsWith("fx_fire")) { mats[i] = fire; changed = true; }
                }
                if (!changed) continue;
                r.sharedMaterials = mats;
                r.shadowCastingMode = ShadowCastingMode.Off;
            }
        }

        // Turns a three.js intensity (physically based, inverse square) into a built-in pipeline intensity that
        // gives about the same brightness at the given distance.
        static float Intensity(float three, float exposure, float distance, float range)
        {
            float x = distance / range;
            float unityFalloff = 1f / (1f + 25f * x * x);
            return LampScale * three * exposure / Mathf.PI / (distance * distance) / unityFalloff;
        }

        static void Lights(RoomData data, Dictionary<string, Transform> nodes)
        {
            var holder = new GameObject("Lights").transform;
            int n = 0;
            foreach (var info in data.lights)
            {
                bool spot = info.type == "spot";
                if (!spot && info.type != "point") continue;
                var go = new GameObject((spot ? "Window light " : "Lamp ") + n++);
                go.transform.position = Convert.Point(info.pos);
                var light = go.AddComponent<Light>();
                light.type = spot ? LightType.Spot : LightType.Point;
                light.color = Convert.Colour(info.color);
                light.range = info.range > 0f ? info.range : 10f;
                float reach = 1f;
                if (spot)
                {
                    Vector3 to = Convert.Point(info.target) - go.transform.position;
                    go.transform.rotation = Quaternion.LookRotation(to);
                    light.spotAngle = info.angle;
                    light.innerSpotAngle = info.angle * 0.4f;
                    reach = to.magnitude;
                }
                light.intensity = Intensity(info.intensity, data.exposure, reach, light.range);
                // shadows for the fire, the window and the bigger lamps; small candles stay cheap
                bool shadows = info.shadow || info.intensity > 2f;
                light.shadows = shadows ? LightShadows.Soft : LightShadows.None;
                light.shadowBias = 0.02f;
                light.shadowNormalBias = 0.2f;
                light.shadowNearPlane = 0.12f;
                light.renderMode = LightRenderMode.ForcePixel;
                bool warm = info.color[0] > info.color[2] * 1.5f;
                if (!spot && warm) go.AddComponent<Flicker>();
                Attach(go.transform, info.parent, nodes, holder);
            }
        }

        static void Attach(Transform child, string parent, Dictionary<string, Transform> nodes, Transform fallback)
        {
            if (!string.IsNullOrEmpty(parent) && nodes.TryGetValue(parent, out var node)) child.SetParent(node, true);
            else child.SetParent(fallback, true);
        }

        static void Glows(RoomData data, Dictionary<string, Transform> nodes)
        {
            var holder = new GameObject("Glows").transform;
            var cache = new Dictionary<string, Material>();
            var quad = Resources.GetBuiltinResource<Mesh>("Quad.fbx");
            int n = 0;
            foreach (var g in data.glows)
            {
                var colour = Convert.Colour(g.color);
                if (g.flame) { colour *= 2.5f; colour.a = 1f; }
                else colour.a = Mathf.Clamp01(g.alpha) * 0.35f;
                string key = (g.flame ? "Flame_" : "Halo_") + ColorUtility.ToHtmlStringRGB(Convert.Colour(g.color)) +
                             "_" + Mathf.RoundToInt(colour.a * 100);
                if (!cache.TryGetValue(key, out var mat))
                {
                    mat = SavedMaterial(key, "Wrenhaven/Glow");
                    mat.SetColor("_Color", colour);
                    mat.SetFloat("_Sharpness", g.flame ? 1.2f : 2.5f);
                    EditorUtility.SetDirty(mat);
                    cache.Add(key, mat);
                }
                var go = new GameObject((g.flame ? "Flame " : "Halo ") + n++);
                go.transform.position = Convert.Point(g.pos);
                go.transform.localScale = new Vector3(g.size[0], g.size[1], 1f);
                go.AddComponent<MeshFilter>().sharedMesh = quad;
                var r = go.AddComponent<MeshRenderer>();
                r.sharedMaterial = mat;
                r.shadowCastingMode = ShadowCastingMode.Off;
                r.receiveShadows = false;
                go.AddComponent<FaceCamera>().uprightOnly = g.flame;
                Attach(go.transform, g.parent, nodes, holder);
            }
        }

        static void Parts(RoomData data, Dictionary<string, Transform> nodes)
        {
            var holder = new GameObject("Folding furniture").transform;
            var seconds = new Dictionary<string, float> { { "desk", 1f }, { "tea", 2.8f }, { "lamps", 2.6f }, { "sky", 2.2f }, { "shut", 1.4f }, { "ladder", 2.6f } };
            var text = new Dictionary<string, string[]>
            {
                { "desk", new[] { "fold the desk down", "fold the desk up" } },
                { "tea", new[] { "call up the tea table", "send the tea table down" } },
                { "lamps", new[] { "let the lanterns down", "haul the lanterns up" } },
            };
            int missing = 0;
            foreach (var info in data.parts)
            {
                var go = new GameObject(info.name);
                go.transform.SetParent(holder, false);
                var part = go.AddComponent<FoldingPart>();
                part.partName = info.name;
                part.isOut = info.start > 0.5f;
                if (seconds.TryGetValue(info.name, out var s)) part.seconds = s;
                var pieces = new List<FoldingPart.Piece>();
                foreach (var m in info.moves)
                {
                    if (!nodes.TryGetValue(m.node, out var target)) { missing++; continue; }
                    pieces.Add(new FoldingPart.Piece
                    {
                        target = target,
                        awayPosition = Convert.Point(m.away.p), outPosition = Convert.Point(m.@out.p),
                        awayRotation = Convert.Rotation(m.away.q), outRotation = Convert.Rotation(m.@out.q),
                        awayScale = Convert.Scale(m.away.s), outScale = Convert.Scale(m.@out.s),
                        awayVisible = m.away.v, outVisible = m.@out.v,
                    });
                }
                part.pieces = pieces.ToArray();
                foreach (var p in data.prompts)
                {
                    if (p.part != info.name || !text.TryGetValue(p.part, out var words)) continue;
                    part.promptPoint = Convert.Point(p.pos);
                    part.promptRange = p.range;
                    part.showText = words[0];
                    part.hideText = words[1];
                }
                // the roof, shutters and ladder have no prompt yet: tick Is Out in the Inspector to move them
                part.Apply();
            }
            if (missing > 0) Debug.LogWarning("Circle room: " + missing + " moving pieces were not found in the model.");
        }

        static void Player(RoomData data, TextAsset json)
        {
            var go = new GameObject("Player") { tag = "MainCamera" };
            go.transform.position = Convert.Point(data.spawn);
            // the web camera looks down -Z at yaw 0; after mirroring X that is a Unity heading of 180 - yaw
            go.transform.rotation = Quaternion.Euler(0f, 180f - data.yaw * Mathf.Rad2Deg, 0f);
            var cam = go.AddComponent<Camera>();
            cam.fieldOfView = 68f;
            cam.nearClipPlane = 0.03f;
            cam.farClipPlane = 60f;
            cam.clearFlags = CameraClearFlags.SolidColor;
            cam.backgroundColor = new Color(0.03f, 0.04f, 0.06f);
            cam.renderingPath = RenderingPath.DeferredShading;   // many small lamps
            cam.allowHDR = true;
            go.AddComponent<AudioListener>();
            var film = go.AddComponent<FilmLook>();
            film.shader = Shader.Find("Hidden/Wrenhaven/FilmLook");
            go.AddComponent<RoomWalker>().roomData = json;
        }

        static AudioSource Loop(string file, float volume, Vector3? at, float reach)
        {
            var clip = AssetDatabase.LoadAssetAtPath<AudioClip>(AudioPath + file);
            if (clip == null) { Debug.LogWarning("Circle room: no recording at " + AudioPath + file); return null; }
            var source = new GameObject(Path.GetFileNameWithoutExtension(file)).AddComponent<AudioSource>();
            source.clip = clip;
            source.loop = true;
            source.volume = volume;
            source.spatialBlend = at.HasValue ? 1f : 0f;
            if (at.HasValue)
            {
                source.transform.position = at.Value;
                source.rolloffMode = AudioRolloffMode.Linear;
                source.minDistance = 0.5f;
                source.maxDistance = reach;
            }
            return source;
        }

        // rain on the roof everywhere, rain on the big window and the stove's crackle where they are
        static void Sounds(RoomData data, Dictionary<string, Transform> nodes)
        {
            var holder = new GameObject("Sounds").transform;
            var list = new List<AudioSource> { Loop("rain_roof_slate_steady.ogg", 0.55f, null, 0f) };
            Vector3 fire = Vector3.zero, window = Vector3.zero;
            float best = 0f;
            foreach (var l in data.lights)
            {
                if (l.type == "point" && l.shadow && l.intensity > best) { best = l.intensity; fire = Convert.Point(l.pos); }
                if (l.type == "spot")
                {
                    // the window light shines in from outside: the glass is where its beam meets the wall
                    Vector3 from = Convert.Point(l.pos), to = Convert.Point(l.target), centre = Convert.Point(data.centre);
                    Vector3 flat = to - from; flat.y = 0f;
                    window = centre - flat.normalized * data.radius + Vector3.up * 1.4f;
                }
            }
            if (best > 0f) list.Add(Loop("fire_small.ogg", 0.7f, fire, 5f));
            if (window != Vector3.zero) list.Add(Loop("rain_window_steady.ogg", 0.6f, window, 4.5f));
            list.Add(Loop("clock_tick.ogg", 0.25f, Convert.Point(data.centre) + Vector3.up * 1.6f, 3f));
            foreach (var s in list) if (s != null) s.transform.SetParent(holder, true);
        }

        // dust in the lamplight
        static void Motes(RoomData data)
        {
            var mat = SavedMaterial("Mote", "Wrenhaven/Glow");
            mat.SetColor("_Color", new Color(1f, 0.85f, 0.6f, 0.5f));
            mat.SetFloat("_Sharpness", 2f);
            EditorUtility.SetDirty(mat);
            var go = new GameObject("Dust motes");
            go.transform.position = Convert.Point(data.centre) + Vector3.up * 1.6f;
            var ps = go.AddComponent<ParticleSystem>();
            var main = ps.main;
            main.loop = true;
            main.prewarm = true;
            main.startLifetime = 24f;
            main.startSpeed = 0f;
            main.startSize = new ParticleSystem.MinMaxCurve(0.006f, 0.014f);
            main.maxParticles = 260;
            main.simulationSpace = ParticleSystemSimulationSpace.World;
            var emission = ps.emission;
            emission.rateOverTime = 10f;
            var shape = ps.shape;
            shape.shapeType = ParticleSystemShapeType.Box;
            shape.scale = new Vector3(3.6f, 2.6f, 3.6f);
            var noise = ps.noise;
            noise.enabled = true;
            noise.strength = 0.02f;
            noise.frequency = 0.3f;
            var fade = ps.colorOverLifetime;
            fade.enabled = true;
            var g = new Gradient();
            g.SetKeys(new[] { new GradientColorKey(Color.white, 0f), new GradientColorKey(Color.white, 1f) },
                      new[] { new GradientAlphaKey(0f, 0f), new GradientAlphaKey(1f, 0.2f), new GradientAlphaKey(1f, 0.8f), new GradientAlphaKey(0f, 1f) });
            fade.color = g;
            var r = go.GetComponent<ParticleSystemRenderer>();
            r.sharedMaterial = mat;
            r.shadowCastingMode = ShadowCastingMode.Off;
        }

        static void Ambient(RoomData data)
        {
            Color up = Color.black, down = Color.black;
            foreach (var l in data.lights)
            {
                if (l.type != "ambient" && l.type != "hemisphere") continue;
                var c = new Color(l.color[0], l.color[1], l.color[2]) * l.intensity;
                up += c;
                down += l.type == "hemisphere" ? new Color(l.ground[0], l.ground[1], l.ground[2]) * l.intensity : c;
            }
            float k = AmbientScale * data.exposure / Mathf.PI;
            RenderSettings.skybox = null;
            RenderSettings.ambientMode = AmbientMode.Trilight;
            RenderSettings.ambientSkyColor = (up * k).gamma;
            RenderSettings.ambientEquatorColor = ((up + down) * 0.5f * k).gamma;
            RenderSettings.ambientGroundColor = (down * k).gamma;
            RenderSettings.defaultReflectionMode = DefaultReflectionMode.Custom;
            RenderSettings.reflectionIntensity = 0.3f;

            var probe = new GameObject("Room reflections").AddComponent<ReflectionProbe>();
            probe.transform.position = Convert.Point(data.centre) + Vector3.up * 1.5f;
            probe.size = new Vector3(9f, 6f, 9f);
            probe.mode = ReflectionProbeMode.Realtime;
            probe.refreshMode = ReflectionProbeRefreshMode.OnAwake;
            probe.clearFlags = ReflectionProbeClearFlags.SolidColor;
            probe.backgroundColor = Color.black;
            probe.hdr = true;
        }
    }
}
