#!/usr/bin/env node
// SPDX-License-Identifier: CC0-1.0
// B3D format: https://docs.luanti.org/for-creators/models/b3d-spec/
function build(){
const parts=[],bones={body:[0,0,0],head:[0,5.1,2.5],tail:[0,5,-3.5],fl:[-1.15,3.55,2.1],fr:[1.15,3.55,2.1],bl:[-1.12,3.55,-2.25],br:[1.12,3.55,-2.25]};
const names=["fur","back","light","cream","dark","nose","inner","eye","mark","band","gold"];
const colors=["546575","374652","748696","c1d1d3","35434e","202b35","a7afb8","9afff2","559baf","546575","7ed4d9"];
function box(n,b,x,y,z,w,h,d,col,top){const x0=x-w/2,x1=x+w/2,z0=z-d/2,z1=z+d/2;let [tx,tz,tw,td]=top||[x,z,w,d];parts.push({n,b,col,vs:[[x0,y,z0],[x1,y,z0],[tx+tw/2,y+h,tz-td/2],[tx-tw/2,y+h,tz-td/2],[x0,y,z1],[x1,y,z1],[tx+tw/2,y+h,tz+td/2],[tx-tw/2,y+h,tz+td/2]]})}
const B=box;
B("torso","body",0,3.0,-.55,3.2,2.8,6.1,"fur",[0,-.5,2.9,5.9]);
B("saddle","body",0,5.45,-.78,2.95,.55,5.15,"back",[0,-.7,2.55,4.7]);
B("belly","body",0,2.84,-.53,2.58,.65,5.4,"cream");
B("chest","body",0,3.03,2.05,3.55,3.0,2.6,"light",[0,2.32,3.05,2.25]);
B("ruff_front","body",0,3.1,3.25,2.75,2.45,1.03,"cream",[0,3.2,3.2,1.0]);
B("haunch","body",0,3.03,-3.03,3.3,2.45,1.95,"fur",[0,-2.8,2.8,1.9]);
for(const s of [-1,1]){
 B("ruff_side","body",s*1.52,3.32,2.47,.83,2.47,2.0,"light",[s*1.48,2.32,.62,1.65]);
 B("ruff_tip","body",s*1.72,3.04,1.95,.62,.95,1.36,"cream",[s*1.61,2.07,.75,1.43]);
 B("shoulder_mark","body",s*1.94,4.57,2.23,.11,.22,.85,"mark");
 B("shoulder_mark","body",s*1.93,4.27,2.54,.12,.52,.19,"mark");
 B("flank_mark","body",s*1.61,4.13,-.65,.1,.24,1.4,"mark");
 B("flank_mark","body",s*1.61,3.8,-1.2,.1,.55,.23,"mark");
 B("flank_mark","body",s*1.61,3.8,-.92,.1,.18,.75,"mark");
}
B("neck","head",0,5.05,2.85,2.5,1.8,2.2,"fur",[0,3.22,2.35,1.9]);
B("head","head",0,5.55,3.72,3.02,2.25,2.6,"fur",[0,3.65,2.8,2.5]);
B("forehead","head",0,7.12,3.7,2.67,.7,2.25,"back");
B("muzzle","head",0,5.53,5.4,2.1,1.3,2.0,"light",[0,5.36,1.95,1.85]);
B("jaw","head",0,5.35,5.2,1.9,.52,1.95,"cream");
B("nose","head",0,6.11,6.39,1.1,.53,.24,"nose");
B("blaze","head",0,6.89,4.97,.42,.54,.11,"mark");
for(const s of [-1,1]){
 B("cheek","head",s*1.36,5.6,4.17,.7,1.04,1.43,"cream",[s*1.42,4.07,.77,1.3]);
 B("eye_socket","head",s*1.02,6.65,5.035,.76,.55,.15,"dark");
 B("eye","head",s*1.02,6.73,5.13,.56,.36,.1,"eye");
 B("eye_side","head",s*1.52,6.73,4.63,.12,.36,.48,"eye");
 B("brow","head",s*1.04,7.13,4.98,.88,.24,.25,"back");
 B("ear","head",s*.99,7.46,3.12,1.12,1.66,1.19,"back",[s*1.26,2.99,.38,.48]);
 B("ear_inner","head",s*1.04,7.75,3.72,.63,1.14,.15,"inner",[s*1.21,3.24,.2,.12]);
}
B("neck_band","body",0,5.15,2.64,2.9,.29,2.15,"band");
B("band_front","body",0,5.03,3.76,1.35,.35,.24,"band");
B("medallion","body",0,4.69,3.88,.45,.48,.18,"gold");
for(const [id,x,z] of [["fl",-1.15,2.1],["fr",1.15,2.1],["bl",-1.12,-2.25],["br",1.12,-2.25]]){
 B("upper_leg",id,x,1.65,z,1.07,2.24,1.25,"fur",[x,z,1.26,1.46]);
 B("lower_leg",id,x,.53,z,.83,1.35,.92,"dark",[x,z,.95,1.08]);
 B("paw",id,x,0,z+.22,1.13,.7,1.44,"light");
 for(const dx of [-.24,.24])B("toe",id,x+dx,.12,z+.96,.15,.23,.09,"dark");
}
B("tail_root","tail",0,4.52,-3.83,1.35,1.0,1.55,"fur",[0,-4.02,1.4,1.68]);
B("tail_mid","tail",0,3.8,-5.13,1.65,1.7,1.96,"back",[0,-4.64,1.52,1.89]);
B("tail_fluff","tail",0,3.22,-6.03,1.62,1.52,1.92,"light",[0,-5.57,1.68,1.9]);
B("tail_tip","tail",0,2.88,-6.83,1.16,1.04,1.28,"cream",[0,-6.53,1.47,1.51]);
const faces=[[0,3,2,1],[4,5,6,7],[0,1,5,4],[3,7,6,2],[0,4,7,3],[1,2,6,5]];
const A="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
function b64(a){let s="";for(let i=0;i<a.length;i+=3){let v=(a[i]<<16)|((a[i+1]||0)<<8)|(a[i+2]||0);s+=A[(v>>18)&63]+A[(v>>12)&63]+(i+1<a.length?A[(v>>6)&63]:"=")+(i+2<a.length?A[v&63]:"=")}return s}
function str(s){return Array.from(s,c=>c.charCodeAt(0))}
function I(n){return [n&255,(n>>>8)&255,(n>>>16)&255,(n>>>24)&255]}
function F(n){const a=new ArrayBuffer(4);new DataView(a).setFloat32(0,n,true);return Array.from(new Uint8Array(a))}
const cat=(...a)=>a.flat();const fs=(...ns)=>ns.flatMap(F);const is=(...ns)=>ns.flatMap(I);
function chunk(tag,a){return cat(str(tag),I(a.length),a)}
function node(n,p,children){return chunk("NODE",cat(str(n),[0],fs(...p,1,1,1,1,0,0,0),children))}
const vertices=[],triangles=[],weights={};for(const n of Object.keys(bones))weights[n]=[];
for(const p of parts){const idx=names.indexOf(p.col),u=(idx%8*8+4)/64,v=(Math.floor(idx/8)*8+4)/64;for(const face of faces){let k=vertices.length/5;for(const i of face){vertices.push(...p.vs[i],u,v);weights[p.b].push(k+face.indexOf(i))}triangles.push(k,k+1,k+2,k,k+2,k+3)}}
const mesh=chunk("MESH",cat(I(0),chunk("VRTS",cat(is(0,1,2),vertices.flatMap(F))),chunk("TRIS",cat(I(0),triangles.flatMap(I)))));
function rot(axis,angle){const r=angle*Math.PI/360;return [Math.cos(r),...(axis==="x"?[Math.sin(r),0,0]:[0,Math.sin(r),0])]}
const frames=[0,1,11,21,31,41,42,45,46,56,66];
function animation(n){const leg=["fl","fr","bl","br"].includes(n),phase=n==="fl"||n==="br"?1:-1;return frames.flatMap(frame=>{let a=0,axis="x";if(frame>=1&&frame<=41){let t=(frame-1)/40*2*Math.PI;if(leg)a=phase*Math.sin(t)*24;else if(n==="head")a=Math.sin(t*2)*3;else if(n==="tail"){a=Math.sin(t)*12;axis="y"}}if(frame===45){if(n==="bl"||n==="br")a=-36;if(n==="tail")a=-18;if(n==="body")a=0}if(frame>=46&&n==="head")a=frame===56?-13:0;return cat(I(frame),fs(...rot(axis,a)))})}
const nodes=Object.keys(bones).map(n=>node(n,bones[n],cat(chunk("BONE",weights[n].flatMap(i=>cat(I(i),F(1)))),chunk("KEYS",cat(I(4),animation(n))))));
const texs=chunk("TEXS",cat(str("project_spirit_wolf.png"),[0],is(1,2),fs(0,0,1,1,0)));
const brus=chunk("BRUS",cat(I(1),str("fur"),[0],fs(1,1,1,1,0),is(1,0,0)));
const b3d=chunk("BB3D",cat(I(1),texs,brus,node("wolf",[0,0,0],cat(mesh,chunk("ANIM",cat(is(0,66),F(30))),...nodes))));
function be(n){return I(n).reverse()}
function crc(a){let c=0xffffffff;for(const b of a){c^=b;for(let j=0;j<8;j++)c=(c>>>1)^((c&1)?0xedb88320:0)}return (c^0xffffffff)>>>0}
function pc(n,a){let d=cat(str(n),a);return cat(be(a.length),d,be(crc(d)))}
function png(palette){let raw=[];for(let y=0;y<64;y++){raw.push(0);for(let x=0;x<64;x++){let h=palette[Math.floor(x/8)+8*Math.floor(y/8)]||palette[0];for(let i=0;i<6;i+=2)raw.push(parseInt(h.slice(i,i+2),16))}}let s1=1,s2=0;for(let n of raw){s1=(s1+n)%65521;s2=(s2+s1)%65521}let k=raw.length;let z=cat([0x78,1,1,k&255,k>>>8,(~k)&255,((~k)>>>8)&255],raw,be((s2<<16)|s1));return cat([137,80,78,71,13,10,26,10],pc("IHDR",cat(be(64),be(64),[8,2,0,0,0])),pc("IDAT",z),pc("IEND",[]))}
let tame=colors.slice();tame[9]="435e68";tame[10]="d7ad64";
// SVG model preview: projected actual rest pose, using face normals for shading.
function preview(){let out='<svg xmlns="http://www.w3.org/2000/svg" width="900" height="490" viewBox="0 0 900 490"><rect width="900" height="490" fill="#e9edf2"/>';for(let i=0;i<2;i++){const a=i===0?.78:-.95,c=Math.cos(a),s=Math.sin(a),el=.24,cam=[s*Math.cos(el),Math.sin(el),c*Math.cos(el)],right=[c,0,-s],up=[-s*Math.sin(el),Math.cos(el),-c*Math.sin(el)],dot=(a,b)=>a.reduce((r,x,j)=>r+x*b[j],0),project=v=>[225+450*i+dot(v,right)*28,400-dot(v,up)*28,dot(v,cam)];let polys=[];for(const p of parts)for(let f=0;f<6;f++){let v=faces[f].map(j=>p.vs[j]),u=v[1].map((x,j)=>x-v[0][j]),w=v[2].map((x,j)=>x-v[0][j]),n=[u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0]];if(dot(n,cam)<=0)continue;const q=v.map(project),h=(i?tame:colors)[names.indexOf(p.col)],shade=[.83,1,.64,1.14,.83,.94][f],rgb=[0,2,4].map(j=>Math.min(255,Math.round(parseInt(h.slice(j,j+2),16)*shade)));polys.push({z:q.reduce((t,x)=>t+x[2],0)/4,s:'<polygon points="'+q.map(x=>x.slice(0,2).map(n=>n.toFixed(2)).join(",")).join(" ")+'" fill="rgb('+rgb.join(",")+')" stroke="rgb('+rgb.join(",")+')" stroke-width=".35"/>'})}out+='<ellipse cx="'+(225+450*i)+'" cy="411" rx="172" ry="20" fill="#bdc6d0"/>'+polys.sort((a,b)=>a.z-b.z).map(x=>x.s).join("")+'<text x="'+(225+450*i)+'" y="455" text-anchor="middle" font-family="sans-serif" font-size="20" fill="#273441">'+(i?"Domesticado":"Selvagem")+'</text>'}return out+"</svg>"}
return {b3d,normal:png(colors),tame:png(tame),svg:preview(),b64,parts:parts.length,vertices:vertices.length/5,weighted:Object.values(weights).reduce((n,v)=>n+v.length,0),triangles:triangles.length/3}
}
const fs=require('node:fs');const a=build();const b='game/mods/project_world/';
fs.writeFileSync(b+'models/project_spirit_wolf.b3d',Buffer.from(a.b3d));fs.writeFileSync(b+'textures/project_spirit_wolf.png',Buffer.from(a.normal));fs.writeFileSync(b+'textures/project_spirit_wolf_tame.png',Buffer.from(a.tame));fs.writeFileSync('docs/spirit-wolf-preview.svg',a.svg);
