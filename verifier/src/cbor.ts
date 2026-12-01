import type { Bytes } from './encoding.js';

export type CborValue =
  | number
  | bigint
  | string
  | boolean
  | null
  | undefined
  | Bytes
  | CborValue[]
  | Map<CborValue, CborValue>;

export class CborError extends Error {}

/** Minimal RFC 8949 decoder: definite-length items only, which is all App Attest emits. */
export function decodeCbor(bytes: Bytes): CborValue {
  const { value, end } = decodeCborItem(bytes, 0);
  if (end !== bytes.length) throw new CborError('trailing bytes');
  return value;
}

export function decodeCborItem(bytes: Bytes, offset: number): { value: CborValue; end: number } {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  let pos = offset;

  const need = (count: number) => {
    if (pos + count > bytes.length) throw new CborError('unexpected end of input');
  };

  const readLength = (info: number): number | bigint => {
    if (info < 24) return info;
    switch (info) {
      case 24: need(1); return view.getUint8(pos++);
      case 25: need(2); pos += 2; return view.getUint16(pos - 2);
      case 26: need(4); pos += 4; return view.getUint32(pos - 4);
      case 27: {
        need(8);
        const big = view.getBigUint64(pos);
        pos += 8;
        return big <= BigInt(Number.MAX_SAFE_INTEGER) ? Number(big) : big;
      }
      default: throw new CborError(`unsupported additional info ${info}`);
    }
  };

  const asCount = (length: number | bigint): number => {
    if (typeof length === 'bigint') throw new CborError('length too large');
    return length;
  };

  const item = (): CborValue => {
    need(1);
    const initial = view.getUint8(pos++);
    const major = initial >> 5;
    const info = initial & 0x1f;
    if (major === 7) {
      switch (info) {
        case 20: return false;
        case 21: return true;
        case 22: return null;
        case 23: return undefined;
        case 25: need(2); pos += 2; return halfToNumber(view.getUint16(pos - 2));
        case 26: need(4); pos += 4; return view.getFloat32(pos - 4);
        case 27: need(8); pos += 8; return view.getFloat64(pos - 8);
        default: throw new CborError(`unsupported simple value ${info}`);
      }
    }
    const length = readLength(info);
    switch (major) {
      case 0: return length;
      case 1: return typeof length === 'bigint' ? -1n - length : -1 - length;
      case 2: {
        const size = asCount(length);
        need(size);
        pos += size;
        return bytes.slice(pos - size, pos);
      }
      case 3: {
        const size = asCount(length);
        need(size);
        pos += size;
        return new TextDecoder('utf-8', { fatal: true }).decode(bytes.subarray(pos - size, pos));
      }
      case 4: return Array.from({ length: asCount(length) }, () => item());
      case 5: {
        const map = new Map<CborValue, CborValue>();
        for (let i = 0; i < asCount(length); i++) {
          const key = item();
          map.set(key, item());
        }
        return map;
      }
      case 6: return item();
      default: throw new CborError(`unsupported major type ${major}`);
    }
  };

  const value = item();
  return { value, end: pos };
}

function halfToNumber(half: number): number {
  const exponent = (half >> 10) & 0x1f;
  const fraction = half & 0x3ff;
  const sign = half & 0x8000 ? -1 : 1;
  if (exponent === 0) return sign * 2 ** -14 * (fraction / 1024);
  if (exponent === 31) return fraction ? NaN : sign * Infinity;
  return sign * 2 ** (exponent - 15) * (1 + fraction / 1024);
}
