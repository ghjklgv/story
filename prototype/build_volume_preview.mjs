// Assemble rendered Godot PNG frames into an APNG without changing the artwork.
// Node.js: node build_volume_preview.mjs <absolute artifacts/volume directory>
import { readFile, writeFile, readdir } from 'node:fs/promises';
import { resolve } from 'node:path';
import { Buffer } from 'node:buffer';

const crcTable = Uint32Array.from({ length: 256 }, (_, value) => {
  for (let bit = 0; bit < 8; bit++) value = value & 1 ? 0xedb88320 ^ (value >>> 1) : value >>> 1;
  return value >>> 0;
});
function chunk(type, data) {
  const bytes = Buffer.concat([Buffer.from(type), data]);
  let crc = 0xffffffff;
  for (const byte of bytes) crc = crcTable[(crc ^ byte) & 255] ^ (crc >>> 8);
  const output = Buffer.alloc(data.length + 12);
  output.writeUInt32BE(data.length, 0);
  bytes.copy(output, 4);
  output.writeUInt32BE((crc ^ 0xffffffff) >>> 0, output.length - 4);
  return output;
}
function parse(png) {
  const parts = [];
  for (let offset = 8; offset < png.length;) {
    const length = png.readUInt32BE(offset);
    parts.push({ type: png.toString('ascii', offset + 4, offset + 8), data: png.subarray(offset + 8, offset + 8 + length) });
    offset += length + 12;
  }
  return parts;
}
export async function buildPreview(directory, options = {}) {
  const names = (await readdir(resolve(directory, 'frames'))).filter(name => /^\d+\.png$/.test(name)).sort();
  if (!names.length) throw new Error('No rendered frames');
  const frames = await Promise.all(names.map(async name => parse(await readFile(resolve(directory, 'frames', name)))));
  const header = frames[0].find(part => part.type === 'IHDR').data;
  const output = [Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', header)];
  const animation = Buffer.alloc(8);
  animation.writeUInt32BE(frames.length, 0);
  animation.writeUInt32BE(0, 4);
  output.push(chunk('acTL', animation));
  let sequence = 0;
  for (const [index, frame] of frames.entries()) {
    if (!frame.find(part => part.type === 'IHDR').data.equals(header)) throw new Error('Incompatible PNG frames');
    const control = Buffer.alloc(26);
    control.writeUInt32BE(sequence++, 0);
    header.copy(control, 4, 0, 8); // width and height
    control.writeUInt16BE(options.frameDurationsMs?.[index] ?? 130, 20);
    control.writeUInt16BE(1000, 22);
    output.push(chunk('fcTL', control));
    const data = Buffer.concat(frame.filter(part => part.type === 'IDAT').map(part => part.data));
    if (index === 0) output.push(chunk('IDAT', data));
    else {
      const number = Buffer.alloc(4);
      number.writeUInt32BE(sequence++);
      output.push(chunk('fdAT', Buffer.concat([number, data])));
    }
  }
  output.push(chunk('IEND', Buffer.alloc(0)));
  const destination = resolve(directory, options.filename ?? 'comparison-animated.png');
  const bytes = Buffer.concat(output);
  await writeFile(destination, bytes);
  return { destination, frames: frames.length, bytes: bytes.length };
}
if (typeof process !== 'undefined' && process.argv[1]?.endsWith('build_volume_preview.mjs')) {
  if (!process.argv[2]) throw new Error('Supply artifacts/volume directory');
  console.log(await buildPreview(resolve(process.argv[2])));
}
