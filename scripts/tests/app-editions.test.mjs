import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {runInNewContext} from 'node:vm';

const read = path => readFileSync(new URL('../../' + path, import.meta.url), 'utf8');
const flavors = ['customer', 'restaurant', 'delivery'];
const project = read('apps/mobile/ios/Runner.xcodeproj/project.pbxproj');
const section = project.split('/* Begin XCBuildConfiguration section */')[1].split('/* End XCBuildConfiguration section */')[0];
const configs = [...section.matchAll(/([A-F0-9]{24}) \/\* ([\w-]+) \*\/ = \{/g)];
assert.equal(configs.length, 36);
assert.equal(new Set(configs.map(m => m[1])).size, 36);
for (const flavor of flavors) {
  const scheme = read(`apps/mobile/ios/Runner.xcodeproj/xcshareddata/xcschemes/${flavor}.xcscheme`);
  for (const mode of ['Debug', 'Profile', 'Release']) {
    assert(scheme.includes(`buildConfiguration = "${mode}-${flavor}"`));
    assert.equal(configs.filter(m => m[2] === `${mode}-${flavor}`).length, 3);
  }
  const suffix = flavor === 'customer' ? '' : '.' + flavor;
  assert(project.includes(`PRODUCT_BUNDLE_IDENTIFIER = com.example.foodDelivery${suffix};`));
  assert(read('apps/mobile/android/app/build.gradle.kts').includes(`create("${flavor}")`));
}
assert(read('apps/mobile/android/app/src/main/AndroidManifest.xml').includes('android:label="@string/app_name"'));

const html = read('docs/brand/color-reference.html');
const paletteJson = html.match(/<script id="theme-data" type="application\/json">([\s\S]*?)<\/script>/)[1];
const palettes = JSON.parse(paletteJson);
function luminance(hex) {
  const channels = hex.slice(1).match(/../g).map(v => parseInt(v, 16) / 255).map(v => v <= .04045 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4);
  return channels[0] * .2126 + channels[1] * .7152 + channels[2] * .0722;
}
for (const palette of Object.values(palettes)) {
  for (const mode of ['light', 'dark']) {
    const t = palette[mode];
    for (const [a, b] of [['primary', 'onprimary'], ['primary', 'tint'], ['text', 'bg'], ['text', 'surface'], ['muted', 'bg'], ['muted', 'surface'], ['muted', 'tint']]) {
      const x = luminance(t[a]), y = luminance(t[b]);
      assert((Math.max(x, y) + .05) / (Math.min(x, y) + .05) >= 4.5, `${palette.name}/${mode}: ${a} on ${b} contrast`);
    }
  }
}
// Exercise every partner-reference control without a network or browser dependency.
const elements = {'theme-data': {textContent: paletteJson}, previews: {innerHTML: ''}, 'board-download': {href: ''}};
const buttons = (attribute, values) => values.map(value => ({dataset: {[attribute]: value},
  addEventListener(_, handler) { this.click = handler; }, setAttribute(key, val) { this[key] = val; }}));
const paletteButtons = buttons('palette', Object.keys(palettes)), roleButtons = buttons('role', flavors);
const document = {getElementById: id => elements[id], querySelectorAll: selector => selector === '[data-palette]' ? paletteButtons : roleButtons};
const script = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)][0][1];
runInNewContext(script, {document});
for (const palette of paletteButtons) {
  palette.click();
  for (const role of roleButtons) {
    role.click();
    assert.equal(elements['board-download'].href, `previews/${palette.dataset.palette}-${role.dataset.role}.png`);
    assert(elements.previews.innerHTML.includes(`${palettes[palette.dataset.palette].name} / light`));
    assert(elements.previews.innerHTML.includes(`${palettes[palette.dataset.palette].name} / dark`));
    assert(elements.previews.innerHTML.includes({customer:'View basket',restaurant:'Ready for pickup',delivery:'Confirm pickup'}[role.dataset.role]));
  }
}
for (const palette of Object.keys(palettes)) {
  assert(html.includes(`data-palette="${palette}"`));
  for (const role of flavors) {
    const png = readFileSync(new URL(`../../docs/brand/previews/${palette}-${role}.png`, import.meta.url));
    assert.equal(png.subarray(1,4).toString(), 'PNG');
    assert.equal(png.readUInt32BE(16), 1200);
    assert.equal(png.readUInt32BE(20), 1300);
  }
}
console.log(`App configurations, PNG exports, all palette contrast pairs and all ${Object.keys(palettes).length * flavors.length} reference interactions passed.`);
