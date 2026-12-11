#!/usr/bin/env node
// SPDX-License-Identifier: CC0-1.0
// Run from repository root: node scripts/generate-spirit-foxes.cjs
const fs=require('node:fs');
const base='game/mods/project_world/';
function build(){
const variants=[
{hair:"b85d24",light:"d17c37",dark:"8c401d",fur:"bd662d",cream:"f0dfc7",skin:"e6b28b",robe:"17545a",robeLight:"267075",robeDark:"153c44",pants:"42312f",eye:"7dfff2",gold:"cda14d",obi:"853c35",flower:"f4dfaf"},
{hair:"e6dcd2",light:"faf0e6",dark:"b8aaa4",fur:"e8e1d6",cream:"fff5e8",skin:"edc09c",robe:"573474",robeLight:"70488d",robeDark:"3c2557",pants:"352942",eye:"79ceff",gold:"d5ab58",obi:"67438a",flower:"9563bf"},
{hair:"453345",light:"60495d",dark:"302535",fur:"49374c",cream:"cdc1d6",skin:"c58d66",robe:"8c3038",robeLight:"ab4345",robeDark:"63242e",pants:"352b3e",eye:"ffd46b",gold:"d6a04d",obi:"562a37",flower:"b74340"},
{hair:"b89c70",light:"d6bd92",dark:"907451",fur:"b89a6d",cream:"eee2c9",skin:"edbc91",robe:"465e3c",robeLight:"5c754b",robeDark:"34482e",pants:"403b30",eye:"8effcf",gold:"d0a455",obi:"835235",flower:"f0e1ba"}];
const names=["hair","light","dark","fur","cream","skin","robe","robeLight","robeDark","pants","eye","gold","obi","flower","boot","nose","shadeSkin","innerEar","eyeDark","goldLight"];
function rgb(h){return [0,2,4].map(i=>parseInt(h.slice(i,i+2),16))}
function palette(v){return names.map(n=>rgb(v[n]||({boot:"26222b",nose:"30242b",shadeSkin:"bd8968",innerEar:"e2b8ab",eyeDark:"342834",goldLight:"f5d997"})[n]))}
function model(){return {parts:[],add(n,lo,hi,col,top=null,faces=null){let [x,y,z]=lo,[X,Y,Z]=hi;let t=top||[x,z,X,Z];this.parts.push({n,col,faces,vs:[[x,y,z],[X,y,z],[t[2],Y,t[1]],[t[0],Y,t[1]],[x,y,Z],[X,y,Z],[t[2],Y,t[3]],[t[0],Y,t[3]]]});},block(n,x,y,z,w,h,d,col){this.add(n,[x-w/2,y,z-d/2],[x+w/2,y+h,z+d/2],col)},taper(n,x,y,z,w,h,d,tx,tz,tw,td,col){this.add(n,[x-w/2,y,z-d/2],[x+w/2,y+h,z+d/2],col,[tx-tw/2,tz-td/2,tx+tw/2,tz+td/2])}}}
function human(i){
let m=model(),B=(...a)=>m.block(...a),T=(...a)=>m.taper(...a);
// Human silhouette: boots, dark trousers, wrap robe, open lower panels and belt.
for(const s of [-1,1]){
 B("boot_"+s,s*.95,0,-.3,1.78,1.35,2.75,"boot");
 B("trouser_"+s,s*.93,1.32,0,1.7,5.3,1.85,"pants");
}
T("robe_back",0,2.2,.48,5.05,5.6,2.25,0,.28,3.52,1.9,"robeDark");
for(const s of [-1,1]){
 T("skirt_panel_"+s,s*1.48,2.35,-.88,1.68,5.15,.65,s*.91,-.94,1.6,.62,"robe");
 T("hem_"+s,s*1.5,2.18,-.89,1.73,.35,.76,s*1.47,-.89,1.7,.76,"gold");
 T("vertical_trim_"+s,s*.69,2.52,-1.28,.24,4.95,.16,s*.14,-1.27,.24,.16,"gold");
 B("embroidery_"+s,s*1.58,3.25,-1.25,.45,.24,.13,"goldLight");
 B("embroidery_stem_"+s,s*1.58,3.49,-1.25,.18,.46,.13,"goldLight");
 B("embroidery_leaf_"+s,s*1.82,3.62,-1.25,.35,.19,.13,"goldLight");
 // Visible pixel motifs on the front of each robe panel.
 const x=s*1.55;
 if(i===0){
  B("cloud_line",x,3.03,-1.29,.85,.14,.10,"gold");
  B("cloud_line",x+s*.36,3.03,-1.29,.14,.52,.10,"gold");
  B("cloud_line",x+s*.15,3.43,-1.29,.46,.14,.10,"gold");
 } else if(i===1){
  for(const [dx,dy] of [[-.26,0],[.26,0],[0,.26],[0,-.26]])
   B("petal_pattern",x+dx,3.23+dy,-1.29,.23,.23,.10,"cream");
  B("flower_pattern_center",x,3.23,-1.35,.20,.20,.10,"gold");
 } else {
  B("leaf_stem",x,3.04,-1.29,.15,.68,.11,"gold");
  B("leaf_pattern",x-.24,3.28,-1.29,.40,.18,.11,"goldLight");
  B("leaf_pattern",x+.24,3.51,-1.29,.40,.18,.11,"goldLight");
 }
}
T("torso",0,7.4,0,3.6,4.55,2.35,0,0,3.55,2.1,"robe");
B("inner_collar",0,10.6,-1.11,1.13,1.52,.28,"robeDark");
B("left_lapel",-.65,10.25,-1.28,.44,1.79,.22,"robeLight");
B("right_lapel",.65,10.25,-1.28,.44,1.79,.22,"robeLight");
B("neck",0,11.8,0,1.4,.8,1.45,"skin");
B("obi",0,7.15,0,3.93,.85,2.52,"obi");
B("obi_gold",0,7.52,-1.33,3.95,.35,.22,"gold");
B("buckle",0,7.4,-1.57,.82,.61,.28,"goldLight");
B("buckle_inset",0,7.56,-1.75,.38,.3,.12,"obi");
B("tassel",.22,6.2,-1.47,.17,1.22,.22,"gold");
B("tassel_end",.22,5.8,-1.47,.35,.44,.35,"goldLight");
// Obi wraps, collar overlays and pleats create distinct cloth layers.
for(const s of [-1,1]){
 T("lapel_binding_"+s,s*.8,10.15,-1.43,.17,1.72,.12,s*.98,-1.34,.17,.12,"cream");
 T("robe_pleat_"+s,s*2.10,2.58,-.80,.28,4.6,.67,s*1.64,-.83,.22,.46,"robeLight");
 T("inner_panel_"+s,s*.54,1.91,-.76,.54,5.2,.35,s*.38,-.80,.46,.33,"robeDark");
 B("inner_hem_"+s,s*.53,1.83,-.81,.55,.22,.34,"gold");
 B("obi_loop_"+s,s*.63,7.52,-1.53,.58,.43,.26,"gold");
 B("obi_loop_inset_"+s,s*.63,7.62,-1.71,.29,.23,.10,"obi");
 B("obi_ribbon_"+s,s*.42,6.7,-1.40,.23,.65,.18,"gold");
}
B("pendant_frame",0,9.69,-1.37,.82,.78,.21,"gold");
B("pendant_chain",0,10.3,-1.28,.17,.55,.14,"gold");
B("spirit_pendant",0,9.75,-1.54,.60,.60,.21,"eye");
// Flared sleeves; hands remain visible below the cuffs.
for(const s of [-1,1]){
 T("sleeve_"+s,s*2.79,6.8,-.03,2.02,4.85,2.05,s*2.16,0,1.28,1.57,"robe");
 T("sleeve_gold_"+s,s*2.79,6.8,-.03,2.08,.43,2.1,s*2.73,-.03,2.02,2.05,"gold");
 T("cuff_"+s,s*2.87,6.38,-.03,2.08,.46,2.08,s*2.79,-.03,2.08,2.08,"cream");
 B("hand_"+s,s*2.88,5.97,-.05,1.15,.48,1.1,"skin");
 B("sleeve_design_"+s,s*2.63,7.8,-1.08,.45,.26,.15,"goldLight");
 T("sleeve_outer_fold_"+s,s*3.42,6.89,-.08,.36,3.22,1.90,s*2.71,-.05,.24,1.6,"robeDark");
 T("sleeve_inner_fold_"+s,s*2.23,7.17,-.97,.22,2.83,.17,s*1.93,-.80,.20,.17,"robeLight");
 B("cuff_border_"+s,s*2.85,6.49,-1.10,1.98,.16,.11,"gold");
 for(const [dx,dy] of [[-.25,0],[.25,0],[0,.24],[0,-.24]]){
  B("sleeve_flower_"+s,s*2.67+dx,8.15+dy,-1.10,.22,.21,.15,"cream");
 }
 B("sleeve_flower_center_"+s,s*2.67,8.15,-1.20,.18,.18,.08,"gold");
}
// Square face and deliberate pixel-like eye geometry, hair wraps sides and back.
B("head",0,12.05,-.04,4.3,4.04,3.72,"skin");
// Fine facial detail sits on the face rather than changing its proportions.
for(const s of [-1,1]){
 B("cheek_blush_"+s,s*1.54,13.05,-1.915,.41,.18,.05,"innerEar");
 B("upper_lash_"+s,s*1.04,14.28,-2.13,.84,.13,.13,"eyeDark");
 B("outer_lash_"+s,s*1.4,14.15,-2.13,.14,.22,.13,"eyeDark");
}
B("little_mouth",0,12.64,-1.93,.30,.09,.045,"shadeSkin");
B("hair_back",0,12.1,1.43,4.52,4.55,1.38,"hair");
T("hair_crown",0,15.63,.03,4.75,1.02,4.12,0,.12,4.22,3.68,"hair");
B("hair_top_highlight",-.22,16.56,.14,3.65,.22,2.9,"light");
for(const s of [-1,1]){
 B("eye_outline_"+s,s*1.04,13.54,-1.94,.72,.79,.12,"eyeDark");
 B("eye_"+s,s*1.04,13.64,-2.03,.56,.65,.12,"eye");
 B("eye_glint_"+s,s*1.04-.12,14.07,-2.12,.16,.18,.06,"cream");
 B("brow_"+s,s*1.04,14.47,-1.99,.81,.15,.10,"dark");
 T("temple_"+s,s*2.09,13.12,-.58,.66,3.12,1.85,s*2.05,-.53,.83,2.06,"hair");
 T("side_lock_"+s,s*1.88,10.4,-1.17,.62,3.05,.74,s*2.02,-1.16,.73,.9,"hair");
 B("side_lock_glint_"+s,s*1.84,10.65,-1.58,.23,2.38,.10,"light");
 T("back_lock_"+s,s*1.48,8.9,2.28,.84,4.85,1.12,s*1.64,1.89,1.07,1.21,"hair");
 T("back_tip_"+s,s*1.55,7.95,2.72,.56,1.22,.75,s*1.48,2.28,.84,1.08,"dark");
}
T("back_middle",0,8.5,2.33,2.35,5.65,1.05,0,1.9,2.8,1.35,"hair");
for(const [x,y,h,w] of [[-1.43,14.85,1.12,1.1],[-.42,14.7,1.45,1.02],[.58,15.12,.94,1.05],[1.52,14.92,1.04,.87]]){
 B("fringe",x,y,-1.86,w,h,.67,"hair");
 B("fringe_highlight",x-.06,y+h-.19,-2.25,w*.77,.19,.08,"light");
}
// Layered locks follow the silhouette, with highlights on exposed ridges.
for(const s of [-1,1]){
 T("outer_hair_wave_"+s,s*2.22,11.35,.78,.66,3.6,1.04,s*2.33,.38,.83,1.26,"hair");
 T("outer_hair_ridge_"+s,s*2.49,12.25,.65,.18,2.7,.68,s*2.66,.38,.20,.9,"light");
 T("long_back_wave_"+s,s*1.94,7.55,2.82,.84,3.1,1.02,s*1.72,2.29,1.02,1.17,"hair");
 T("lower_wave_"+s,s*2.2,6.9,3.08,.48,.85,.74,s*1.94,2.82,.84,1.02,"dark");
 T("back_ridge_"+s,s*1.63,9.15,2.99,.27,4.65,.3,s*1.64,2.52,.35,.3,"light");
 T("front_lock_tip_"+s,s*1.97,9.54,-1.1,.42,1.05,.58,s*1.88,-1.17,.62,.74,"dark");
 B("fringe_shadow_"+s,s*1.33,14.76,-2.12,.44,.17,.16,"dark");
}
for(const [x,y,w,h] of [[-1.62,15.71,.67,.42],[-.82,15.73,.76,.68],[.09,15.73,.69,.55],[.94,15.76,.68,.58],[1.65,15.81,.55,.42]]){
 T("crown_layer",x,y,-1.58,w,h,1.2,x*.92,-1.29,w*.83,.95,"light");
}
if(i===2){B("hair_bun",0,16.27,1.12,2.35,1.05,2.15,"dark");B("bun_ribbon",0,16.68,1.12,2.42,.22,2.19,"gold");}
if(i===1)T("side_braid",-2.15,9.4,.6,.58,2.6,.71,-2.18,.32,.68,.82,"light");
if(i===3)T("side_braid",2.15,9.4,.6,.58,2.6,.71,2.18,.32,.68,.82,"light");
if(i===1||i===3) B("hair_ribbon",1.95,15.46,.7,.6,.7,1.38,"obi");
// Tall outward-tipped ears, pink/cream inner panels and dark tips.
for(const s of [-1,1]){
 T("ear_"+s,s*1.55,16.1,.12,1.33,2.2,1.46,s*2.28,.12,.46,.58,"hair");
 T("ear_inner_"+s,s*1.63,16.34,-.59,.72,1.59,.15,s*2.12,-.24,.23,.11,"innerEar");
 T("ear_tip_"+s,s*2.21,17.85,.12,.7,.49,.79,s*2.36,.12,.32,.42,"dark");
}
// Small flower-shaped ornament on side of hair, and tassel.
const hx=-2.1,hy=15.18,hz=-1.24;
B("flower_center",hx,hy,hz-.34,.31,.35,.23,"goldLight");
for(const [dx,dy] of [[-.37,0],[.37,0],[0,.36],[0,-.36]])B("petal",hx+dx,hy+dy,hz-.23,.37,.38,.24,"flower");
B("hair_tassel",hx-.26,13.83,hz-.17,.14,1.0,.16,"gold");
B("ornament_back",hx,hy,hz-.05,.94,.91,.19,"obi");
for(const [dx,dy] of [[-.23,.23],[.23,.23],[-.23,-.23],[.23,-.23]])
 B("flower_inner",hx+dx,hy+dy,hz-.43,.23,.24,.12,"cream");
B("tassel_bead",hx-.26,14.35,hz-.28,.24,.28,.24,"goldLight");
B("second_tassel",hx+.13,14.01,hz-.17,.13,.78,.16,"gold");
B("second_tassel_end",hx+.13,13.82,hz-.19,.22,.21,.22,"flower");
// One big angular tail, clearly separate from hair. Segmented silhouette.
// Continuous, broad fox tail with layered angular fur, no extra tails.
T("tail_root",.32,6.45,2.25,1.38,1.55,1.54,.64,3.2,2.05,2.14,"fur");
T("tail_middle",.64,7.95,3.2,2.05,1.48,2.14,1.95,3.88,2.85,2.65,"fur");
T("tail_lower_fluff",1.95,9.36,3.88,2.85,1.35,2.65,2.86,4.0,3.05,2.70,"fur");
T("tail_fluff",2.86,10.65,4.0,3.05,1.32,2.70,3.38,4.0,2.44,2.23,"cream");
T("tail_tip",3.38,11.92,4.0,2.44,1.26,2.23,3.70,3.64,.70,.78,"cream");
T("tail_fur_ridge",2.44,9.63,2.77,.84,1.03,.40,2.84,2.7,.90,.45,"light");
T("tail_tip_ridge",3.38,11.0,2.79,.88,1.14,.43,3.51,2.96,.55,.33,"cream");
return m}
function fox(){
let m=model(),B=(...a)=>m.block(...a),T=(...a)=>m.taper(...a);
for(const s of [-1,1])for(const z of [-2.25,2.38]){
 B("leg",s*1.02,.48,z,1.03,2.25,1.1,"dark");
 B("paw",s*1.02,0,z-.17,1.15,.65,1.38,"boot");
}
T("body",0,2.32,.17,3.02,2.55,5.9,0,.17,2.76,5.66,"fur");
B("belly",0,2.3,.02,2.77,.6,5.65,"cream");
B("chest",0,2.55,-2.6,2.73,1.58,1.15,"cream");
B("head",0,3.03,-3.22,3.09,2.89,2.66,"fur");
B("muzzle",0,3.05,-5.05,2.17,1.01,1.6,"cream");
B("nose",0,3.36,-5.91,.93,.49,.18,"nose");
B("chin",0,2.96,-4.35,1.84,.36,1.15,"cream");
for(const s of [-1,1]){
 B("eye_border",s*.91,4.24,-4.59,.75,.78,.17,"eyeDark");
 B("eye",s*.91,4.32,-4.7,.59,.59,.14,"eye");
 T("ear",s*.98,5.67,-3.17,1.23,2.04,1.1,s*1.29,-3.05,.38,.45,"fur");
 T("inner_ear",s*.99,5.91,-3.72,.73,1.47,.15,s*1.23,-3.34,.22,.13,"innerEar");
 T("ear_tip",s*1.25,7.31,-3.07,.58,.39,.66,s*1.32,-3.05,.31,.37,"dark");
 B("cheek",s*1.38,3.2,-3.9,.36,.82,1.22,"cream");
 // The side markings and collar echo the humanoid colors.
 B("mark_"+s,s*1.52,3.44,.48,.10,.24,1.36,"cream");
 B("mark_"+s,s*1.52,3.68,1.04,.10,.6,.24,"cream");
 B("mark_"+s,s*1.52,4.14,.54,.10,.24,1.16,"cream");
}
B("collar",0,3.2,-2.43,3.16,.47,.54,"obi");
B("collar_medallion",0,3.08,-2.78,.48,.51,.24,"gold");
B("collar_gem",0,3.18,-2.95,.29,.29,.10,"eye");
B("collar_tassel",0,2.59,-2.82,.16,.52,.15,"gold");
B("collar_tassel_end",0,2.48,-2.82,.25,.20,.23,"goldLight");
for(const s of [-1,1]){
 B("side_eye",s*1.55,4.36,-3.94,.12,.54,.44,"eye");
 B("side_eye_rim",s*1.56,4.91,-3.94,.13,.12,.56,"dark");
 T("chest_tuft",s*.92,2.63,-2.98,.66,.85,.49,s*1.12,-2.87,.43,.41,"cream");
 B("upper_fur_ridge",s*.67,4.82,.42,.76,.20,3.7,"light");
 for(const z of [-2.25,2.38])
  B("paw_toes",s*1.02,.12,z-.91,.76,.21,.09,"dark");
 B("side_spirit_dot",s*1.55,3.83,-.42,.10,.20,.22,"eye");
}
T("tail_root",0,3.05,3.46,1.52,1.03,1.61,0,4.22,1.98,2.08,"fur");
T("tail_middle",0,4.0,4.22,1.98,1.13,2.08,0,5.67,2.73,2.78,"fur");
T("tail_broad",0,5.08,5.67,2.73,1.0,2.78,0,6.50,2.75,2.58,"fur");
T("tail_fluff",0,6.03,6.50,2.75,.92,2.58,0,6.99,2.06,1.86,"cream");
T("tail_tip",0,6.9,6.99,2.06,.56,1.86,0,7.13,.62,.70,"cream");
for(const s of [-1,1])T("tail_fur_layer",s*1.02,5.0,5.8,.77,.94,1.45,s*1.15,6.30,.61,1.2,"light");
return m}
const faceIndices=[[0,3,2,1],[4,5,6,7],[0,1,5,4],[3,7,6,2],[0,4,7,3],[1,2,6,5]];
function obj(m){let s="# SPDX-License-Identifier: CC0-1.0\n# Spiritual fox - reference-based geometry. Front = -Z; 10 units per node.\n",v=0,u=0;for(const p of m.parts){s+="g "+p.n.replace(/[^A-Za-z0-9_-]/g,"_")+"\n";for(const q of p.vs)s+="v "+q.map(a=>+a.toFixed(4)).join(" ")+"\n";for(const f of faceIndices){let idx=names.indexOf(p.col),x=idx%8,y=Math.floor(idx/8);if(idx<0)throw Error(p.col);const L=(x*8+1.5)/64,R=(x*8+6.5)/64,T=1-(y*8+1.5)/64,B=1-(y*8+6.5)/64;for(const q of [[L,B],[L,T],[R,T],[R,B]])s+="vt "+q.map(a=>+a.toFixed(6)).join(" ")+"\n";s+="f "+f.map((a,i)=>(v+a+1)+"/"+(u+i+1)).join(" ")+"\n";u+=4}v+=8}return s}
const alpha="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
function b64(a){let s="";for(let i=0;i<a.length;i+=3){let v=(a[i]<<16)|((a[i+1]||0)<<8)|(a[i+2]||0);s+=alpha[(v>>18)&63]+alpha[(v>>12)&63]+(i+1<a.length?alpha[(v>>6)&63]:"=")+(i+2<a.length?alpha[v&63]:"=")}return s}
function be(n){return [(n>>>24)&255,(n>>>16)&255,(n>>>8)&255,n&255]}
function crc(a){let c=0xffffffff;for(let b of a){c^=b;for(let j=0;j<8;j++)c=(c>>>1)^((c&1)?0xedb88320:0)}return (c^0xffffffff)>>>0}
function chunk(n,a){let t=Array.from(n,c=>c.charCodeAt(0)),d=t.concat(Array.from(a));return be(a.length).concat(d,be(crc(d)))}
function zlib(raw){let out=[0x78,0x01],s1=1,s2=0;for(let i=0;i<raw.length;i+=65535){let k=Math.min(65535,raw.length-i),inv=(~k)&65535;out.push(i+k===raw.length?1:0,k&255,k>>8,inv&255,inv>>8);for(let j=i;j<i+k;j++){const a=raw[j];out.push(a);s1=(s1+a)%65521;s2=(s2+s1)%65521}}out.push(...be((s2<<16)|s1));return out}
function png(w,h,bytes){let raw=[];for(let y=0;y<h;y++){raw.push(0);for(let x=0;x<w*3;x++)raw.push(bytes[y*w*3+x])}return [137,80,78,71,13,10,26,10].concat(chunk("IHDR",be(w).concat(be(h),[8,2,0,0,0])),chunk("IDAT",zlib(raw)),chunk("IEND",[]))}
function tex(v){let p=palette(v),a=[];for(let y=0;y<64;y++)for(let x=0;x<64;x++){let i=Math.floor(x/8)+8*Math.floor(y/8),c=p[i]||p[0];let delta=[0,0,2,-2][((x>>1)+(y>>1)*3)%4];if(["eye","skin","eyeDark","nose"].includes(names[i]))delta=0;a.push(...c.map(n=>Math.max(0,Math.min(255,n+delta))))}return png(64,64,a)}
const hs=variants.map((_,i)=>human(i)),fm=fox();
// Same geometry as the exported OBJ; rasterize a shaded orthographic preview.
function preview(){const W=960,H=768,pix=new Uint8Array(W*H*3),depth=new Float32Array(W*H).fill(-1e10);function fill(x,y,c){if(x<0||x>=W||y<0||y>=H)return;let k=(y*W+x)*3;pix[k]=c[0];pix[k+1]=c[1];pix[k+2]=c[2]}
for(let y=0;y<H;y++)for(let x=0;x<W;x++){let xx=x%480,yy=y%384;fill(x,y,(xx<4||yy<4||xx>475||yy>379)?[165,174,187]:[230,234,240])}
function draw(m,v,cx,cy,scale){let p=palette(v),az=.51,el=.18;let right=[Math.cos(az),0,Math.sin(az)],cam=[Math.sin(az)*Math.cos(el),Math.sin(el),-Math.cos(az)*Math.cos(el)],up=[-Math.sin(az)*Math.sin(el),Math.cos(el),Math.cos(az)*Math.sin(el)];function dot(a,b){return a.reduce((s,n,i)=>s+n*b[i],0)}function proj(q){return [cx+dot(q,right)*scale,cy-dot(q,up)*scale,dot(q,cam)]}
function tri(a,b,c,col){let minX=Math.max(0,Math.floor(Math.min(a[0],b[0],c[0]))),maxX=Math.min(W-1,Math.ceil(Math.max(a[0],b[0],c[0]))),minY=Math.max(0,Math.floor(Math.min(a[1],b[1],c[1]))),maxY=Math.min(H-1,Math.ceil(Math.max(a[1],b[1],c[1])));let den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1]);if(Math.abs(den)<1e-8)return;for(let y=minY;y<=maxY;y++)for(let x=minX;x<=maxX;x++){let u=((b[1]-c[1])*(x+.5-c[0])+(c[0]-b[0])*(y+.5-c[1]))/den,w=((c[1]-a[1])*(x+.5-c[0])+(a[0]-c[0])*(y+.5-c[1]))/den,t=1-u-w;if(u<0||w<0||t<0)continue;let z=u*a[2]+w*b[2]+t*c[2],k=y*W+x;if(z>=depth[k]){depth[k]=z;fill(x,y,col)}}}
for(let y=Math.floor(cy-9);y<=cy+9;y++)for(let x=Math.floor(cx-scale*4.7);x<=cx+scale*4.7;x++){if(((x-cx)/(scale*4.7))**2+((y-cy)/9)**2<1)fill(x,y,[190,196,207])}
for(const part of m.parts){let vs=part.vs.map(proj),col=p[names.indexOf(part.col)];for(let f=0;f<6;f++){let a=faceIndices[f],shade=[1,.70,.61,1.13,.78,.91][f];if(part.col==="eye")shade=1;let c=col.map(n=>Math.min(255,Math.round(n*shade)));tri(vs[a[0]],vs[a[1]],vs[a[2]],c);tri(vs[a[0]],vs[a[2]],vs[a[3]],c)}}}
for(let i=0;i<4;i++){let x=i%2*480,y=Math.floor(i/2)*384;draw(hs[i],variants[i],x+142,y+343,16.65);draw(fm,variants[i],x+354,y+337,15.6)}return png(W,H,pix)}
return {human:hs.map(obj),fox:obj(fm),textures:variants.map(tex),preview:preview(),b64,counts:hs.map(x=>x.parts.length).concat(fm.parts.length)}
}
const a=build();
a.human.forEach((s,i)=>fs.writeFileSync(base+'models/project_spirit_human_'+(i+1)+'.obj',s));
fs.writeFileSync(base+'models/project_spirit_fox_refined.obj',a.fox);
a.textures.forEach((p,i)=>fs.writeFileSync(base+'textures/project_spirit_fox_variant_'+(i+1)+'.png',Buffer.from(p)));
fs.writeFileSync('docs/spiritual-fox-preview.png',Buffer.from(a.preview));
