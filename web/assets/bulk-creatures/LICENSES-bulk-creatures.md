# Licences: bulk creatures and familiars

Every model here is realistic PBR from the Khronos glTF sample set. Licences differ by model: read each entry below, not just the intro. Files are converted copies (plain glTF, PNG textures); source files are not shipped. Forest (personal project) allowed the non-CC models; the licence is recorded so it can be checked before any public release.

## Khronos glTF-Sample-Assets

Source: https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models

Per-model LICENSE.md files. Barramundi: CC0 1.0 and CC-BY 4.0 are both listed; credited as CC-BY 4.0. Dragon (DragonAttenuation): Stanford Graphics Library licence for the model files, CC-BY 4.0 for the metadata. Duck: SCEA Shared Source License 1.0 for the model files, CC-BY 4.0 for the metadata. Forest (personal project) allowed these two, which are not CC-licensed for the model files; they are listed so the licence is on record.

- Barramundi fish (realistic) (`kh_barramundi`): REALISTIC, CC-BY-4.0 (file-level CC0-1.0 also listed; credited as CC-BY), author Khronos glTF sample (see the model's LICENSE.md for the author credit) (credit required)
- Dragon (realistic PBR, transmission test model) (`kh_dragon`): REALISTIC, Stanford Graphics Library (non-CC); metadata CC-BY-4.0, author Khronos glTF sample; see LICENSE.md for the original author credit (credit required)
- Duck (realistic PBR) (`kh_duck`): REALISTIC, SCEA Shared Source License 1.0 (non-CC); metadata CC-BY-4.0, author Khronos glTF sample; see LICENSE.md for the original author credit (credit required)

## Notes

- Textures are PNG, resized to 1024 px (realistic sources). Meshopt and Draco are not used, so the stock GLTFLoader can read every file.
- Animations are the source clips, unchanged; names are in CATALOGUE-bulk-creatures.json.
- size_m is the skinned bind-pose box measured in three.js by render.mjs.
