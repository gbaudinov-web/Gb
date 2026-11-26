const { chromium } = require('playwright'); const fs=require('fs');
const dir=process.argv[2], out=process.argv[3];
const tpl=fs.readFileSync(dir+'/icon.html','utf8');
(async()=>{
 const b=await chromium.launch(); const p=await b.newPage({viewport:{width:1024,height:1024},deviceScaleFactor:1});
 async function shot(scale, bg, file){
   let h=tpl.replace('SCALE',scale); if(!bg) h=h.replace('<rect id="bgrect"','<rect id="bgrect" visibility="hidden"');
   await p.setContent(h,{waitUntil:'networkidle'}); await p.evaluate(()=>document.fonts.ready);
   await p.waitForTimeout(500);
   await p.locator('#s').screenshot({path:file, omitBackground:!bg});
 }
 await shot('1.1', true, out+'/icon.png');
 await shot('0.68', false, out+'/icon_foreground.png');
 console.log(await p.evaluate(()=>[...document.fonts].map(f=>f.family+':'+f.status).join(', ')));
 await b.close();
})();
