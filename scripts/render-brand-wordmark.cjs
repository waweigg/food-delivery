// Render code-native typography for the Android/iOS launcher assets.
// Optional arguments: path to @resvg/resvg-js, path to a font file.
const fs = require('node:fs');
const path = require('node:path');
const {Resvg} = require(process.argv[2] ? path.resolve(process.argv[2]) : '@resvg/resvg-js');
const directory = path.resolve(__dirname, '../apps/mobile/assets/branding');
const fontFile = process.argv[3] ? path.resolve(process.argv[3]) : null;
if (fontFile && !fs.existsSync(fontFile)) throw new Error('Font file not found: ' + fontFile);
const svg = fs.readFileSync(path.join(directory, 'wordmark.svg'), 'utf8');
const renderer = new Resvg(svg, {
  font: {
    loadSystemFonts: !fontFile,
    fontFiles: fontFile ? [fontFile] : [],
    defaultFontFamily: 'Roboto',
  },
});
const rendered = renderer.render();
if (!rendered.pixels.some((value, index) => index % 4 === 0 && value > 127)) {
  throw new Error('The brand text did not render. Supply a valid font file.');
}
fs.writeFileSync(path.join(directory, 'wordmark.png'), rendered.asPng());
console.log('Rendered the text-only waweigg launcher asset.');
