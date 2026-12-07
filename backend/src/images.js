// Images du TP : 30 JPEG 2400×1600 (qualité 90) générés au premier démarrage dans backend/images/.
import { existsSync, mkdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import sharp from 'sharp';
import { IMAGE_COUNT, prng } from './data.js';

const WIDTH = 2400;
const HEIGHT = 1600;
export const IMAGES_DIR = join(dirname(fileURLToPath(import.meta.url)), '..', 'images');

export function imagePath(id) {
  return join(IMAGES_DIR, `${id}.jpg`);
}

async function generate(id) {
  const next = prng(id * 104729);
  const from = [next() * 255, next() * 255, next() * 255];
  const to = [next() * 255, next() * 255, next() * 255];
  const pixels = Buffer.alloc(WIDTH * HEIGHT * 3);
  for (let y = 0; y < HEIGHT; y++) {
    for (let x = 0; x < WIDTH; x++) {
      const t = (x / WIDTH + y / HEIGHT) / 2;
      const noise = (next() - 0.5) * 28;
      const offset = (y * WIDTH + x) * 3;
      for (let c = 0; c < 3; c++) {
        const value = from[c] + (to[c] - from[c]) * t + noise;
        pixels[offset + c] = value < 0 ? 0 : value > 255 ? 255 : value;
      }
    }
  }
  await sharp(pixels, { raw: { width: WIDTH, height: HEIGHT, channels: 3 } })
    .jpeg({ quality: 90 })
    .toFile(imagePath(id));
}

export async function ensureImages() {
  mkdirSync(IMAGES_DIR, { recursive: true });
  for (let id = 1; id <= IMAGE_COUNT; id++) {
    if (!existsSync(imagePath(id))) {
      if (id === 1) console.log(`Génération des ${IMAGE_COUNT} images dans ${IMAGES_DIR}…`);
      await generate(id);
    }
  }
}

const originals = new Map();

export function originalImage(id) {
  if (!Number.isInteger(id) || id < 1 || id > IMAGE_COUNT) return undefined;
  if (!originals.has(id)) originals.set(id, readFileSync(imagePath(id)));
  return originals.get(id);
}

// Étape 8 : variantes redimensionnées et converties à la demande, gardées en mémoire.
export const MIN_WIDTH = 64;
export const MAX_WIDTH = 2048;
const variants = new Map();

export async function imageVariant(id, width, format) {
  const original = originalImage(id);
  if (!original) return undefined;
  if (width === undefined && format === 'jpeg') return original;
  const key = `${id}-${width ?? 'original'}-${format}`;
  if (!variants.has(key)) {
    let pipeline = sharp(original);
    if (width !== undefined) pipeline = pipeline.resize({ width, withoutEnlargement: true });
    pipeline = format === 'webp' ? pipeline.webp({ quality: 75 }) : pipeline.jpeg({ quality: 80 });
    variants.set(key, await pipeline.toBuffer());
  }
  return variants.get(key);
}
