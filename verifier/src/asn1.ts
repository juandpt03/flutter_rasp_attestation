import type { Bytes } from './encoding.js';

export interface DerNode {
  tag: number;
  /** Whole TLV encoding. */
  raw: Bytes;
  /** Value bytes. */
  content: Bytes;
}

export class DerError extends Error {}

export function parseDer(bytes: Bytes, offset = 0): DerNode & { end: number } {
  if (offset + 2 > bytes.length) throw new DerError('truncated header');
  const tag = bytes[offset]!;
  if ((tag & 0x1f) === 0x1f) throw new DerError('high tag numbers are not supported');
  let length = bytes[offset + 1]!;
  let header = 2;
  if (length & 0x80) {
    const count = length & 0x7f;
    if (count === 0 || count > 4) throw new DerError('unsupported length');
    length = 0;
    for (let i = 0; i < count; i++) length = length * 256 + bytes[offset + 2 + i]!;
    header += count;
  }
  const end = offset + header + length;
  if (end > bytes.length) throw new DerError('truncated value');
  return {
    tag,
    raw: bytes.subarray(offset, end),
    content: bytes.subarray(offset + header, end),
    end,
  };
}

export function derChildren(node: DerNode): DerNode[] {
  const out: DerNode[] = [];
  let offset = 0;
  while (offset < node.content.length) {
    const child = parseDer(node.content, offset);
    out.push(child);
    offset = child.end;
  }
  return out;
}

export function child(node: DerNode, index: number): DerNode {
  const found = derChildren(node)[index];
  if (!found) throw new DerError(`missing child ${index}`);
  return found;
}

export function oidToString(content: Uint8Array): string {
  const first = content[0]!;
  const parts = [Math.floor(first / 40), first % 40];
  let value = 0;
  for (const byte of content.subarray(1)) {
    value = value * 128 + (byte & 0x7f);
    if (!(byte & 0x80)) {
      parts.push(value);
      value = 0;
    }
  }
  return parts.join('.');
}

export const Tag = {
  boolean: 0x01,
  integer: 0x02,
  bitString: 0x03,
  octetString: 0x04,
  oid: 0x06,
  utcTime: 0x17,
  generalizedTime: 0x18,
  sequence: 0x30,
} as const;
