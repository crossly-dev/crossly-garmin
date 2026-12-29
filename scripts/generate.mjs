#!/usr/bin/env node
// Generates everything that is derived from devices.json and brand/icon-512.png:
//   resources/drawables/launcher_icon.png      the fallback launcher icon (largest size)
//   resources-icons/icon-<n>/...               one launcher icon per size the supported watches ask for
//   store/icon-500.png                         the Connect IQ Store listing icon
//   monkey.jungle, monkey.test.jungle, monkey.demo.jungle   map every device to the icon folder of its size
//   manifest.xml                               the <iq:products> list (between the markers)
// Zero dependencies (Node 18+, built-in zlib only). Run: node scripts/generate.mjs
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { inflateSync, deflateSync, crc32 } from 'node:zlib';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const devices = JSON.parse(readFileSync(join(root, 'devices.json'), 'utf8'));

/** Decodes an 8-bit, non-interlaced PNG (palette, RGB or RGBA) to straight RGBA. */
function decodePng(buffer) {
  let offset = 8;
  let header = null;
  let palette = null;
  let transparency = null;
  const data = [];
  while (offset < buffer.length) {
    const length = buffer.readUInt32BE(offset);
    const type = buffer.toString('latin1', offset + 4, offset + 8);
    const body = buffer.subarray(offset + 8, offset + 8 + length);
    if (type === 'IHDR') {
      header = { width: body.readUInt32BE(0), height: body.readUInt32BE(4), depth: body[8], color: body[9], interlace: body[12] };
    } else if (type === 'PLTE') palette = body;
    else if (type === 'tRNS') transparency = body;
    else if (type === 'IDAT') data.push(body);
    offset += 12 + length;
  }
  const channels = { 2: 3, 3: 1, 6: 4 }[header.color];
  if (header.depth !== 8 || header.interlace !== 0 || !channels) throw new Error('Unsupported PNG: need 8-bit, non-interlaced, palette/RGB/RGBA');
  const { width, height } = header;
  const raw = inflateSync(Buffer.concat(data));
  const stride = width * channels;
  const pixels = Buffer.alloc(stride * height);
  for (let y = 0; y < height; y++) {
    const filter = raw[y * (stride + 1)];
    for (let x = 0; x < stride; x++) {
      const value = raw[y * (stride + 1) + 1 + x];
      const left = x >= channels ? pixels[y * stride + x - channels] : 0;
      const up = y > 0 ? pixels[(y - 1) * stride + x] : 0;
      const upLeft = x >= channels && y > 0 ? pixels[(y - 1) * stride + x - channels] : 0;
      let predicted = 0;
      if (filter === 1) predicted = left;
      else if (filter === 2) predicted = up;
      else if (filter === 3) predicted = (left + up) >> 1;
      else if (filter === 4) {
        const p = left + up - upLeft;
        const pa = Math.abs(p - left);
        const pb = Math.abs(p - up);
        const pc = Math.abs(p - upLeft);
        predicted = pa <= pb && pa <= pc ? left : pb <= pc ? up : upLeft;
      }
      pixels[y * stride + x] = (value + predicted) & 255;
    }
  }
  const rgba = Buffer.alloc(width * height * 4);
  for (let i = 0; i < width * height; i++) {
    if (channels === 1) {
      const index = pixels[i];
      rgba[i * 4] = palette[index * 3];
      rgba[i * 4 + 1] = palette[index * 3 + 1];
      rgba[i * 4 + 2] = palette[index * 3 + 2];
      rgba[i * 4 + 3] = transparency && index < transparency.length ? transparency[index] : 255;
    } else {
      rgba[i * 4] = pixels[i * channels];
      rgba[i * 4 + 1] = pixels[i * channels + 1];
      rgba[i * 4 + 2] = pixels[i * channels + 2];
      rgba[i * 4 + 3] = channels === 4 ? pixels[i * channels + 3] : 255;
    }
  }
  return { width, height, rgba };
}

/** Area-average downscale to size x size, on premultiplied alpha so transparent corners do not darken the edge. */
function resize(image, size) {
  const out = Buffer.alloc(size * size * 4);
  const scale = image.width / size;
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const x0 = x * scale, x1 = (x + 1) * scale, y0 = y * scale, y1 = (y + 1) * scale;
      let r = 0, g = 0, b = 0, a = 0, area = 0;
      for (let sy = Math.floor(y0); sy < Math.ceil(y1); sy++) {
        const wy = Math.min(sy + 1, y1) - Math.max(sy, y0);
        for (let sx = Math.floor(x0); sx < Math.ceil(x1); sx++) {
          const weight = wy * (Math.min(sx + 1, x1) - Math.max(sx, x0));
          const i = (sy * image.width + sx) * 4;
          const alpha = image.rgba[i + 3] / 255;
          r += image.rgba[i] * alpha * weight;
          g += image.rgba[i + 1] * alpha * weight;
          b += image.rgba[i + 2] * alpha * weight;
          a += alpha * weight;
          area += weight;
        }
      }
      const o = (y * size + x) * 4;
      out[o] = a > 0 ? Math.round(r / a) : 0;
      out[o + 1] = a > 0 ? Math.round(g / a) : 0;
      out[o + 2] = a > 0 ? Math.round(b / a) : 0;
      out[o + 3] = Math.round((a / area) * 255);
    }
  }
  return { width: size, height: size, rgba: out };
}

/**
 * The brand icon is a dark rounded square on an opaque white canvas. A watch draws launcher icons on black, so the
 * white outside the square (found by flood fill from the four corners) is turned black. The soft edge pixels are
 * re-blended: as much navy as they had, over black instead of over white.
 */
function matteToBlack(image) {
  const { width, height, rgba } = image;
  const light = (i) => Math.max(rgba[i * 4], rgba[i * 4 + 1], rgba[i * 4 + 2]) > 60;
  const body = [rgba[(width >> 1) * 4 + (height >> 3) * width * 4], rgba[(width >> 1) * 4 + (height >> 3) * width * 4 + 1], rgba[(width >> 1) * 4 + (height >> 3) * width * 4 + 2]];
  const seen = new Uint8Array(width * height);
  const stack = [0, width - 1, (height - 1) * width, height * width - 1];
  while (stack.length) {
    const i = stack.pop();
    if (seen[i] || !light(i)) continue;
    seen[i] = 1;
    const x = i % width;
    if (x > 0) stack.push(i - 1);
    if (x < width - 1) stack.push(i + 1);
    if (i >= width) stack.push(i - width);
    if (i < width * (height - 1)) stack.push(i + width);
    const whiteness = (rgba[i * 4] - body[0]) / (255 - body[0]);
    const keep = Math.max(0, Math.min(1, 1 - whiteness));
    rgba[i * 4] = Math.round(body[0] * keep);
    rgba[i * 4 + 1] = Math.round(body[1] * keep);
    rgba[i * 4 + 2] = Math.round(body[2] * keep);
    rgba[i * 4 + 3] = 255;
  }
  return image;
}

function chunk(type, body) {
  const head = Buffer.alloc(8);
  head.writeUInt32BE(body.length, 0);
  head.write(type, 4, 'latin1');
  const tail = Buffer.alloc(4);
  tail.writeUInt32BE(crc32(Buffer.concat([head.subarray(4), body])) >>> 0, 0);
  return Buffer.concat([head, body, tail]);
}

function encodePng(image) {
  const header = Buffer.alloc(13);
  header.writeUInt32BE(image.width, 0);
  header.writeUInt32BE(image.height, 4);
  header[8] = 8;
  header[9] = 6;
  const stride = image.width * 4;
  const raw = Buffer.alloc((stride + 1) * image.height);
  for (let y = 0; y < image.height; y++) image.rgba.copy(raw, y * (stride + 1) + 1, y * stride, (y + 1) * stride);
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk('IHDR', header),
    chunk('IDAT', deflateSync(raw, { level: 9 })),
    chunk('IEND', Buffer.alloc(0)),
  ]);
}

function write(path, content) {
  mkdirSync(dirname(join(root, path)), { recursive: true });
  writeFileSync(join(root, path), content);
}

const original = decodePng(readFileSync(join(root, 'brand/icon-512.png')));
// The store icon keeps the original canvas; the launcher icons get the black one.
const source = matteToBlack({ ...original, rgba: Buffer.from(original.rgba) });
const sizes = [...new Set(devices.map((device) => device.icon))].sort((a, b) => a - b);
const largest = sizes[sizes.length - 1];
const drawables = '<drawables>\n    <bitmap id="LauncherIcon" filename="launcher_icon.png" />\n</drawables>\n';

for (const size of sizes) {
  write(`resources-icons/icon-${size}/launcher_icon.png`, encodePng(resize(source, size)));
  write(`resources-icons/icon-${size}/drawables.xml`, drawables);
}
write('resources/drawables/launcher_icon.png', encodePng(resize(source, largest)));
write('resources/drawables/drawables.xml', drawables);
write('store/icon-500.png', encodePng(resize(original, 500)));

function jungle(note, sourcePath, exclude) {
  return [
    '# Generated by scripts/generate.mjs from devices.json. Do not edit by hand.',
    `# ${note}`,
    'project.manifest = manifest.xml',
    '',
    `base.sourcePath = ${sourcePath}`,
    'base.resourcePath = resources',
    ...(exclude ? [`base.excludeAnnotations = ${exclude}`] : []),
    '',
    '# Each watch gets the launcher icon drawn at exactly the size it asks for.',
    ...devices.map((device) => `${device.id}.resourcePath = $(${device.id}.resourcePath);resources-icons/icon-${device.icon}`),
    '',
  ].join('\n');
}
write('monkey.jungle', jungle('The app as it ships.', 'source', null));
write('monkey.test.jungle', jungle('The app plus the unit tests (tests/). Build with monkeyc -t.', 'source;tests', null));
write('monkey.demo.jungle', jungle('Demo build: sample data instead of the network, for screenshots. Never ship this build.', 'source;demo', 'live'));

const manifestPath = join(root, 'manifest.xml');
const manifest = readFileSync(manifestPath, 'utf8');
const products = devices.map((device) => `            <iq:product id="${device.id}"/>`).join('\n');
const next = manifest.replace(/(<iq:products>)[\s\S]*?(\s*<\/iq:products>)/, `$1\n${products}$2`);
writeFileSync(manifestPath, next);

console.log(`icons: ${sizes.join(', ')} px; devices: ${devices.length}`);
