// SPDX-License-Identifier: GPL-3.0-or-later
// Rebuild the original dragon assets with Node.js, no external packages.
const fs = require("node:fs");
const path = require("node:path");
function generateDragon(){
  const bytes=(s)=>Array.from(s,c=>c.charCodeAt(0));
  const zstr=s=>[...bytes(s),0];
  const int=n=>[n&255,(n>>>8)&255,(n>>>16)&255,(n>>>24)&255];
  const float=n=>{const a=new ArrayBuffer(4);new DataView(a).setFloat32(0,n,true);return Array.from(new Uint8Array(a));};
  const fs=a=>a.flatMap(float);
  const cat=(...a)=>a.flat();
  const chunk=(name,data)=>cat(bytes(name),int(data.length),data);
  const v=[],tri=[],bones={body:{pivot:[0,0,0],verts:[]}};
  const add=(a,b)=>a.map((x,i)=>x+b[i]),sub=(a,b)=>a.map((x,i)=>x-b[i]),mul=(a,s)=>a.map(x=>x*s);
  const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const unit=a=>mul(a,1/(Math.hypot(...a)||1));
  const bone=(n,p)=>{bones[n]={pivot:p,verts:[]};return n};
  function face(points,col,bn){
    const normal=unit(cross(sub(points[1],points[0]),sub(points[2],points[0])));
    const start=v.length;
    for(const p of points){bones[bn].verts.push(v.length);v.push([...mul(p,10),...normal,(col+.5)/8,.5]);}
    for(let i=1;i<points.length-1;i++)tri.push(start,start+i,start+i+1);
  }
  function solid(c,u,w,t,col,bn){
    const p=(i,j,k)=>add(c,add(mul(u,i),add(mul(w,j),mul(t,k))));
    const a=p(-1,-1,-1),b=p(1,-1,-1),d=p(-1,1,-1),e=p(-1,-1,1),f=p(1,-1,1),g=p(1,1,-1),h=p(-1,1,1),i=p(1,1,1);
    [[a,d,g,b],[e,f,i,h],[a,e,h,d],[b,g,i,f],[a,b,f,e],[d,h,i,g]].forEach((q,k)=>face(q,col,bn));
  }
  function box(c,s,col,bn="body"){solid(c,[s[0]/2,0,0],[0,s[1]/2,0],[0,0,s[2]/2],col,bn)}
  function beam(a,b,w,h,col,bn="body"){
    let z=unit(sub(b,a)), x=unit(cross([0,1,0],z));
    if(Math.hypot(...x)<.01)x=[1,0,0];
    let y=unit(cross(z,x));
    solid(mul(add(a,b),.5),mul(x,w/2),mul(y,h/2),mul(sub(b,a),.5),col,bn);
  }
  // Long horse-like torso, narrow neck and deliberately compact head.
  box([0,.25,0],[.78,.86,1.72],0);
  box([0,.13,.08],[.60,.48,1.55],1);
  box([0,.62,-.04],[.52,.20,1.40],2);
  box([0,.33,.70],[.75,.73,.48],0);
  beam([0,.45,.65],[0,.90,1.03],.39,.41,0);
  box([0,.98,1.14],[.47,.42,.53],0);
  box([0,.86,1.46],[.36,.25,.38],1);
  box([0,.75,1.37],[.34,.10,.40],2);
  for(const s of [-1,1]){
    box([s*.237,1.03,1.23],[.025,.10,.14],3);
    box([s*.253,1.03,1.25],[.012,.09,.05],4);
    beam([s*.16,1.13,1.02],[s*.24,1.40,.78],.11,.13,5);
    beam([s*.22,.96,1.01],[s*.32,1.04,.83],.13,.10,2);
    for(const f of [-1,1]){
      const z=f*.57, n=bone("leg_"+(s<0?"L":"R")+(f<0?"B":"F"),[s*.31,.16,z]);
      box([s*.33,-.09,z],[.25,.49,.29],0,n);
      beam([s*.33,-.25,z],[s*.35,-.53,z+.08*f],.17,.18,2,n);
      box([s*.35,-.61,z+.09*f],[.25,.17,.34],5,n);
      for(const off of [-.07,.07])box([s*.35+off,-.63,z+.24+.09*f],[.065,.075,.13],6,n);
    }
    const root=[s*.34,.62,.29], elbow=[s*1.58,.78,.72], tip=[s*3.48,.72,-.22],
      rear=[s*2.43,.62,-1.35],inner=[s*1.25,.58,-1.02],tail=[s*.43,.48,-.64];
    const n=bone(s<0?"wing_L":"wing_R",root);
    // Each wing has a raised leading arm, fingers and a thin two-sided membrane.
    beam(root,elbow,.17,.19,0,n);
    beam(elbow,tip,.13,.12,2,n);
    beam(elbow,rear,.085,.085,2,n);
    beam(elbow,inner,.075,.075,2,n);
    beam(root,tail,.095,.10,2,n);
    for(const p of [[root,elbow,inner],[elbow,tip,rear],[elbow,rear,inner],[root,inner,tail]]){
      face(p,7,n);face([...p].reverse(),7,n);
    }
    beam(tip,[s*3.60,.70,-.36],.06,.06,5,n);
  }
  const tn=bone("tail",[0,.29,-.77]);
  const tp=[[0,.30,-.77],[0,.25,-1.18],[0,.17,-1.62],[0,.14,-2.03],[0,.25,-2.38]];
  for(let j=0;j<tp.length-1;j++)beam(tp[j],tp[j+1],.34-j*.075,.31-j*.07,j%2?2:0,tn);
  for(const z of [-.65,-.35,-.05,.25,.55])box([0,.76,z],[.13,.15,.17],5);
  function quat(axis,degrees){const a=degrees*Math.PI/360;return [Math.cos(a),...axis.map(x=>x*Math.sin(a))]}
  function node(n,p,body){return chunk("NODE",cat(zstr(n),fs(mul(p,10)),fs([1,1,1]),fs([1,0,0,0]),body))}
  const frames=49;
  function angle(n,f){
    const wing=n.startsWith("wing"), leg=n.startsWith("leg"), side=n.includes("_L")?-1:1;
    if(wing){
      if(f<=25)return quat([0,0,1],side*(20+38*Math.sin((f-1)/24*2*Math.PI)));
      // Fold large wings up along the body during the two ground animations.
      return quat([0,0,1],side*78);
    }
    if(leg){
      if(f<=25)return quat([1,0,0],n.endsWith("F")?-22:28);
      if(f<=27)return quat([1,0,0],0);
      const diagonal=(n.includes("_L")===n.endsWith("F"))?1:-1;
      return quat([1,0,0],diagonal*23*Math.sin((f-28)/20*2*Math.PI));
    }
    if(n==="tail")return quat([0,1,0],f<=25?9*Math.sin((f-1)/24*2*Math.PI):4*Math.sin((f-28)/20*2*Math.PI));
    return [1,0,0,0];
  }
  const verts=chunk("VRTS",cat(int(1),int(1),int(2),v.flatMap(fs)));
  const tris=chunk("TRIS",cat(int(0),tri.flatMap(int)));
  const mesh=chunk("MESH",cat(int(0),verts,tris));
  const anim=chunk("ANIM",cat(int(0),int(frames),float(24)));
  const children=Object.entries(bones).map(([n,b])=>{
    const weights=chunk("BONE",b.verts.flatMap(i=>cat(int(i),float(1))));
    const keys=chunk("KEYS",cat(int(4),Array.from({length:frames},(_,i)=>cat(int(i+1),fs(angle(n,i+1)))).flat()));
    return node(n,b.pivot,cat(weights,keys));
  });
  const tex=chunk("TEXS",cat(zstr("project_dragon.png"),int(1),int(2),fs([0,0,1,1,0])));
  const brush=chunk("BRUS",cat(int(1),zstr("Dragon"),fs([1,1,1,1,0]),int(1),int(0),int(0)));
  const model=chunk("BB3D",cat(int(1),tex,brush,node("dragon",[0,0,0],cat(mesh,anim,...children))));
  // Small original pixel texture atlas (8 swatches), PNG with stored deflate.
  const colors=[[72,111,63],[142,152,89],[48,78,48],[230,179,60],[20,23,19],[81,66,47],[194,184,142],[131,91,61]];
  const be=n=>int(n).reverse(), raw=[];
  const w=64,h=16;
  for(let y=0;y<h;y++){raw.push(0);for(let x=0;x<w;x++){const col=colors[Math.floor(x/8)],noise=((x*17+y*11+x*y)%5-2)*3;raw.push(...col.map(c=>Math.max(0,Math.min(255,c+noise))));}}
  const crc=a=>{let n=0xffffffff;for(const b of a){n^=b;for(let j=0;j<8;j++)n=(n>>>1)^((n&1)?0xedb88320:0)}return (n^0xffffffff)>>>0};
  function pngchunk(n,d){const k=cat(bytes(n),d);return cat(be(d.length),k,be(crc(k)))}
  let a=1,bb=0;for(const x of raw){a=(a+x)%65521;bb=(bb+a)%65521}
  const l=raw.length,z=cat([0x78,0x01,1,l&255,l>>>8,(~l)&255,((~l)>>>8)&255],raw,be((bb<<16)|a));
  const png=cat([137,80,78,71,13,10,26,10],pngchunk("IHDR",cat(be(w),be(h),[8,2,0,0,0])),pngchunk("IDAT",z),pngchunk("IEND",[]));
  const bounds=[0,1,2].map(j=>[Math.min(...v.map(a=>a[j]))/10,Math.max(...v.map(a=>a[j]))/10]);
  if(bounds[0][1]-bounds[0][0]<6.8||bounds[0][1]-bounds[0][0]>7.4||v.length>2000||Object.keys(bones).length!==8)throw Error("model specification");
  return {model,png,stats:{vertices:v.length,triangles:tri.length/3,bones:Object.keys(bones),bounds,frames}};
}
const r=generateDragon();
const root=path.join(__dirname,"..","game","mods","project_world");
for(const [file,data] of [["models/project_dragon.b3d",r.model],["textures/project_dragon.png",r.png]]){
 const dest=path.join(root,file);const buf=Buffer.from(data);
 if(process.argv.includes("--check")){if(!fs.readFileSync(dest).equals(buf))throw Error("Asset mismatch: "+file);}
 else{fs.mkdirSync(path.dirname(dest),{recursive:true});fs.writeFileSync(dest,buf);}
}
console.log(JSON.stringify(r.stats));
