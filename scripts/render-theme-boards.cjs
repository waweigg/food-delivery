// Code-native UI reference artwork, not screenshots of running apps.
// npm install --prefix ../../work/theme-renderer @resvg/resvg-js
// node scripts/render-theme-boards.cjs ../../work/theme-renderer/node_modules/@resvg/resvg-js
const fs = require('node:fs');
const path = require('node:path');
const {Resvg} = require(process.argv[2] ? path.resolve(process.argv[2]) : '@resvg/resvg-js');
const root = path.resolve(__dirname, '..');
const html = fs.readFileSync(path.join(root, 'docs/brand/color-reference.html'), 'utf8');
const palettes = JSON.parse(html.match(/<script id="theme-data" type="application\/json">([\s\S]*?)<\/script>/)[1]);
const out = path.join(root, 'docs/brand/previews');
fs.mkdirSync(out, {recursive: true});
const photo = 'data:image/png;base64,' + fs.readFileSync(path.join(root, 'apps/mobile/assets/food/malabar-biriyani.png')).toString('base64');
const fontFiles = ['segoeui.ttf', 'segoeuib.ttf'].map(file => path.join(process.env.WINDIR || 'C:/Windows', 'Fonts', file)).filter(file => fs.existsSync(file));
const font = fontFiles.length ? {loadSystemFonts:false, fontFiles, defaultFontFamily:'Segoe UI'} : {loadSystemFonts:true, defaultFontFamily:'Arial'};
const escape = value => String(value).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('"', '&quot;');
const text = (x,y,label,size=16,color='#202B36',weight=400,extra='') => `<text x="${x}" y="${y}" font-size="${size}" fill="${color}" font-weight="${weight}" ${extra}>${escape(label)}</text>`;
const rect = (x,y,w,h,color,r=18,stroke='none') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${color}" stroke="${stroke}"/>`;
const line = (x,y,x2,y2,color,width=1) => `<path d="M${x} ${y}L${x2} ${y2}" fill="none" stroke="${color}" stroke-width="${width}"/>`;
const descriptions = {ember:'Warm orange / cream / charcoal',lagoon:'Deep teal / mint / forest',indigo:'Rich indigo / lavender / ink',coral:'Berry coral / blush / plum',cobalt:'Royal blue / sky / midnight',saffron:'Golden ochre / vanilla / espresso'};
const center = 'text-anchor="middle"';
function phone(t, mode, role, x) {
  const title = role === 'customer' ? 'waweigg' : role === 'restaurant' ? 'waweigg Restaurant' : 'waweigg Delivery';
  const pill = (px,py,w,label,active=true) => rect(px,py,w,34,active?t.tint:t.surface,17,t.line)+text(px+w/2,py+22,label,13,active?t.primary:t.muted,650,center);
  const button = (label,detail='') => rect(20,748,380,62,t.primary,18)+text(210,786,label,17,t.onprimary,700,center)+(detail?text(210,840,detail,13,t.muted,400,center):'');
  const step = (y,label,detail,n) => rect(38,y,42,42,t.tint,14)+text(59,y+27,n,16,t.primary,750,center)+text(94,y+17,label,15,t.text,700)+text(94,y+40,detail,14,t.muted);
  let body = '';
  if (role === 'customer') {
    body += rect(20,112,380,74,t.surface,20,t.line)+text(40,140,'DELIVERING TO',11,t.primary,750)+text(40,167,'Malappuram demo area',17,t.text,600)+text(372,158,'⌄',23,t.muted);
    body += rect(20,204,380,48,t.surface,15,t.line)+text(40,234,'Search restaurants or dishes',15,t.muted);
    body += text(20,296,'Good food. A little closer.',27,t.text,750)+text(20,324,'Explore the flavours around you.',15,t.muted);
    body += pill(20,346,146,'All restaurants')+pill(176,346,112,'Open now',false);
    body += rect(20,402,380,306,t.surface,22,t.line);
    body += `<defs><clipPath id="food-${mode}"><rect x="21" y="403" width="378" height="160" rx="20"/></clipPath></defs><image href="${photo}" x="20" y="390" width="380" height="230" preserveAspectRatio="xMidYMid slice" clip-path="url(#food-${mode})"/>`;
    body += text(40,593,'Malabar Biriyani House',22,t.text,700)+text(40,620,'Kerala cuisine · Sample restaurant',14,t.muted)+pill(40,645,102,'Open now')+text(370,670,'→',25,t.primary,600);
    body += button('View basket · INR 210.00','1 chicken biriyani + INR 30 delivery');
    body += rect(0,858,420,38,t.surface,0)+text(65,882,'Explore',12,t.primary,750,center)+text(165,882,'Saved',12,t.muted,500,center)+text(260,882,'Basket',12,t.muted,500,center)+text(360,882,'Account',12,t.muted,500,center);
  } else if (role === 'restaurant') {
    body += rect(20,112,380,148,t.tint,22)+text(40,142,'LIVE KITCHEN',11,t.primary,750)+text(40,181,'Every order,',28,t.text,750)+text(40,216,'made with care.',28,t.text,750)+text(40,244,'Malabar Biriyani House · Demo',14,t.muted);
    body += pill(20,284,104,'New',false)+pill(134,284,132,'Preparing')+pill(276,284,124,'Ready',false);
    body += rect(20,346,380,360,t.surface,22,t.line)+text(40,382,'Order 12345678',24,t.text,750)+text(40,412,'Paid · INR 210.00',16,t.muted)+line(40,433,380,433,t.line);
    body += text(40,467,'1 × Chicken dum biriyani',18,t.text,650)+text(40,494,'Sample order · Malappuram',14,t.muted);
    body += step(523,'Accepted','Order confirmed','✓')+step(581,'Preparing','Your kitchen is working on it','2')+step(639,'Ready for pickup','Pack and hand over to the rider','3');
    body += button('Ready for pickup','Mark ready only when the food is packed');
    body += text(210,882,'KITCHEN WORKSPACE',11,t.muted,700,center);
  } else {
    body += rect(20,112,380,148,t.tint,22)+text(40,142,'YOUR DELIVERY WORKSPACE',11,t.primary,750)+text(40,181,'Keep good',28,t.text,750)+text(40,216,'food moving.',28,t.text,750)+text(40,244,'Pickup, handover and a happy customer.',14,t.muted);
    body += text(20,304,'Active delivery',25,t.text,750)+text(20,331,'Your next stop, clearly laid out.',15,t.muted);
    body += rect(20,354,380,352,t.surface,22,t.line)+pill(40,375,160,'Ready for pickup')+text(40,449,'Order 12345678',24,t.text,750);
    body += step(475,'Pickup','Malabar Biriyani House · Demo','1');
    body += line(59,529,59,562,t.line,3);
    body += step(565,'Deliver to','Demo home, Malappuram','2');
    body += line(40,630,380,630,t.line)+text(40,662,'Paid order',15,t.muted)+text(380,662,'INR 210.00',18,t.text,750,'text-anchor="end"');
    body += button('Confirm pickup','Confirm only after collecting the food');
    body += text(210,882,'DELIVERY WORKSPACE',11,t.muted,700,center);
  }
  return text(x+220,143,mode.toUpperCase()+' MODE',14,'#58616D',750,center)+rect(x,160,440,920,'#202B36',38)+rect(x+8,168,424,904,t.bg,32)+`<g transform="translate(${x+10},170)">`+text(23,28,'9:41',12,t.text,650)+text(397,28,'▰ ▰ ▰',11,t.text,500,'text-anchor="end"')+text(20,79,title,role==='customer'?30:24,t.text,800)+line(20,94,400,94,t.line)+body+'</g>';
}
if (!process.argv.includes('--overview-only')) {
for (const [id,palette] of Object.entries(palettes)) {
  for (const role of ['customer','restaurant','delivery']) {
    let svg = `<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1200" height="1300" viewBox="0 0 1200 1300"><rect width="1200" height="1300" fill="#F0EFEB"/><g font-family="Segoe UI, Arial, sans-serif">`;
    svg += text(64,55,`${palette.name} / ${role[0].toUpperCase()+role.slice(1)}`,34,'#202B36',800)+text(64,91,descriptions[id],17,'#58616D');
    svg += text(1136,55,id==='ember'?'CURRENT THEME':'COLOR PROPOSAL',11,'#58616D',750,'text-anchor="end"');
    svg += phone(palette.light,'light',role,90)+phone(palette.dark,'dark',role,670);
    for (const [mode,x] of [['light',100],['dark',680]]) {
      const t=palette[mode];
      for (const [i,[key,label]] of [['primary','Primary'],['bg','Background'],['text','Text']].entries()) {
        const sx=x+i*140;svg+=rect(sx,1112,120,36,t[key],10,'#C9C5BC')+text(sx,1173,label,12,'#58616D',600)+text(sx,1195,t[key],14,'#202B36',700);
      }
    }
    svg+=text(64,1250,'waweigg · Design reference · Fictional sample content · Light and dark use identical layouts',13,'#58616D')+'</g></svg>';
    const png=new Resvg(svg,{font}).render().asPng();
    fs.writeFileSync(path.join(out,`${id}-${role}.png`),png);
  }
}
}
// A compact side-by-side contact sheet for quick partner comparison.
const ids = Object.keys(palettes);
let overview = `<svg xmlns="http://www.w3.org/2000/svg" width="2400" height="${Math.ceil(ids.length/2)*1300}" viewBox="0 0 2400 ${Math.ceil(ids.length/2)*1300}">`;
for (const [i,id] of ids.entries()) {
  const board = fs.readFileSync(path.join(out, `${id}-customer.png`)).toString('base64');
  overview += `<image href="data:image/png;base64,${board}" x="${i%2*1200}" y="${Math.floor(i/2)*1300}" width="1200" height="1300"/>`;
}
overview += '</svg>';
fs.writeFileSync(path.join(out, 'all-themes-customer.png'), new Resvg(overview).render().asPng());
console.log(`Exported ${Object.keys(palettes).length*3} comparison boards to docs/brand/previews.`);
