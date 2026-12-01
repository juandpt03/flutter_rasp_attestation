/** Tiny CBOR encoder for building test assertions (text keys; byte, text or uint values). */
export function encodeCbor(value: Map<string, Uint8Array | number | string>): Uint8Array<ArrayBuffer> {
  const out: number[] = [];
  const head = (major: number, length: number) => {
    if (length < 24) out.push((major << 5) | length);
    else if (length < 0x100) out.push((major << 5) | 24, length);
    else out.push((major << 5) | 25, length >> 8, length & 0xff);
  };
  head(5, value.size);
  for (const [key, item] of value) {
    const keyBytes = new TextEncoder().encode(key);
    head(3, keyBytes.length);
    out.push(...keyBytes);
    if (typeof item === 'number') {
      head(0, item);
    } else if (typeof item === 'string') {
      const text = new TextEncoder().encode(item);
      head(3, text.length);
      out.push(...text);
    } else {
      head(2, item.length);
      out.push(...item);
    }
  }
  return new Uint8Array(out);
}

/** Web Crypto returns r || s; App Attest assertions carry DER signatures. */
export function rawToDerSignature(raw: Uint8Array): Uint8Array {
  const integer = (bytes: Uint8Array) => {
    let start = 0;
    while (start < bytes.length - 1 && bytes[start] === 0) start++;
    const trimmed = Array.from(bytes.subarray(start));
    if (trimmed[0]! & 0x80) trimmed.unshift(0);
    return [0x02, trimmed.length, ...trimmed];
  };
  const half = raw.length / 2;
  const body = [...integer(raw.subarray(0, half)), ...integer(raw.subarray(half))];
  return new Uint8Array([0x30, body.length, ...body]);
}
