// Every icon the face draws, at the exact size for each screen, from the drawings in the icons folders.
// node icons.js <app folder> <folder with node_modules>
// Then run solar.py, which snaps the solar icons to the 64 colours those screens have.
const fs=require('fs'),path=require('path');const [,,app,mods]=process.argv;
const {Resvg}=require(path.join(mods,'node_modules','@resvg','resvg-js'));
// The pictures that fill up (the watch battery and Body Battery) come as an empty and a full drawing, shared by every screen.
const fills=/^(body|bat|low|chg)_(full|empty)$/;
const r=u=>Math.floor(u+.5),top=/^(bell|bat|low|chg)/,sky=/^wx_/;
const SOLAR={'#ff5148':'#ff5555','#4fd685':'#55ff55','#4d4d4d':'#555555','#7d2a25':'#550000','#23573a':'#005500'};
const recolour=g=>g.replace(/#[0-9a-f]{6}/g,c=>SOLAR[c]||c);
const pick=(dir,n)=>{const f=path.join(__dirname,dir,n+'.svg');return fs.existsSync(f)?fs.readFileSync(f,'utf8'):null};
const names=fs.readdirSync(path.join(__dirname,'icons')).map(f=>f.replace('.svg','')).sort();
// Folder, scale against the 454 design, and whether it is a 64-colour solar screen.
const SCREENS=[...[466,454,416,390,360].map(w=>[`round-${w}x${w}`,w/454,false]),...[280,260,240,218].map(w=>[`round-${w}x${w}`,w/454,true]),['rectangle-448x486',1.04,false],['rectangle-320x360',.74,false]];
for(const [q,k,solar] of SCREENS){const d=path.join(app,'resources-'+q,'drawables');fs.rmSync(d,{recursive:true,force:true});fs.mkdirSync(d,{recursive:true});let xml='<drawables>\n';
 const put=(id,n,z)=>{const g=!solar?pick('icons',n):fills.test(n)?recolour(pick('icons',n)):(z<=24&&pick('icons-solar-small',n))||pick('icons-solar',n);
  fs.writeFileSync(path.join(d,id+'.png'),new Resvg(g,{fitTo:{mode:'width',value:z}}).render().asPng());xml+=`  <bitmap id="${id}" filename="${id}.png" ${solar?'dithering="none"':'packingFormat="png"'}/>\n`};
 for(const n of names){put(n,n,r((top.test(n)?38:39)*k));if(!top.test(n)&&!sky.test(n))put('s_'+n,n,r(33*39/37*k))}
 fs.writeFileSync(path.join(d,'drawables.xml'),xml+'</drawables>\n')}
