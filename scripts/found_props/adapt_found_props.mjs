import {NodeIO} from '@gltf-transform/core'; import {ALL_EXTENSIONS} from '@gltf-transform/extensions'; import {prune, dedup, getBounds} from '@gltf-transform/functions'; import draco3d from 'draco3dgltf'; import {execFileSync, spawnSync as require_spawn} from 'child_process'; import fs from 'fs';
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'draco3d.decoder':await draco3d.createDecoderModule()});
const TOOL=process.env.TOOL, OUT=process.env.OUT;
const jobs=JSON.parse(fs.readFileSync('jobs.json'));
for(const j of jobs){
  const doc=await io.read(j.in); const root=doc.getRoot();
  // drop unwanted nodes
  for(const n of root.listNodes()) if((j.drop||[]).includes(n.getName())) n.dispose();
  // textures: optional logo removal, then resize
  for(const t of root.listTextures()){
    const png=t.getMimeType()==='image/png';
    const args=[TOOL,String(j.max||1024),'auto'];
    if(j.rects) args.push(JSON.stringify(j.rects));
    const r=require_spawn('python3',['-I',...args],{input:Buffer.from(t.getImage()),maxBuffer:1<<28}); const out=r.stdout; const keepPng=r.stderr.toString().trim()==='png';
    t.setImage(new Uint8Array(out)); t.setMimeType(keepPng?'image/png':'image/jpeg');
    if(t.getURI()) t.setURI(t.getURI().replace(/\.(png|jpg|jpeg)$/i, keepPng?'.png':'.jpg'));
  }
  await doc.transform(prune(),dedup());
  // recentre: bottom at y=0, centred in x,z; optional uniform scale to a target height
  const scene=root.listScenes()[0]; const b=getBounds(scene);
  const size=[b.max[0]-b.min[0],b.max[1]-b.min[1],b.max[2]-b.min[2]];
  const s=j.height?j.height/size[1]:1;
  const wrap=doc.createNode(j.out).setScale([s,s,s]).setTranslation([-(b.min[0]+b.max[0])/2*s,-b.min[1]*s,-(b.min[2]+b.max[2])/2*s]);
  for(const c of scene.listChildren()){scene.removeChild(c);wrap.addChild(c)}
  scene.addChild(wrap);
  // drop Draco so three.js needs no extra decoder
  root.listExtensionsUsed().filter(e=>e.extensionName==='KHR_draco_mesh_compression').forEach(e=>e.dispose());
  await io.write(`${OUT}/${j.out}.glb`,doc);
  const sz=fs.statSync(`${OUT}/${j.out}.glb`).size;
  console.log(j.out,'size(m)',size.map(v=>(v*s).toFixed(3)).join(' x '),(sz/1048576).toFixed(1)+'MB');
}
