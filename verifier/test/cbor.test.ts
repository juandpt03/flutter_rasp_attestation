import { describe, expect, it } from 'vitest';
import { CborError, decodeCbor } from '../src/cbor.js';

const hex = (value: string) => new Uint8Array(value.match(/../g)!.map((byte) => parseInt(byte, 16)));

describe('decodeCbor', () => {
  it('decodes unsigned and negative integers', () => {
    expect(decodeCbor(hex('00'))).toBe(0);
    expect(decodeCbor(hex('17'))).toBe(23);
    expect(decodeCbor(hex('1818'))).toBe(24);
    expect(decodeCbor(hex('1903e8'))).toBe(1000);
    expect(decodeCbor(hex('1a000f4240'))).toBe(1000000);
    expect(decodeCbor(hex('1b000000e8d4a51000'))).toBe(1000000000000);
    expect(decodeCbor(hex('1bffffffffffffffff'))).toBe(18446744073709551615n);
    expect(decodeCbor(hex('20'))).toBe(-1);
    expect(decodeCbor(hex('3903e7'))).toBe(-1000);
  });

  it('decodes byte and text strings', () => {
    expect(decodeCbor(hex('4401020304'))).toEqual(new Uint8Array([1, 2, 3, 4]));
    expect(decodeCbor(hex('6449455446'))).toBe('IETF');
    expect(decodeCbor(hex('62c3bc'))).toBe('ü');
  });

  it('decodes arrays, maps and nesting', () => {
    expect(decodeCbor(hex('83010203'))).toEqual([1, 2, 3]);
    expect(decodeCbor(hex('8301820203820405'))).toEqual([1, [2, 3], [4, 5]]);
    const map = decodeCbor(hex('a26161016162820203')) as Map<unknown, unknown>;
    expect(map.get('a')).toBe(1);
    expect(map.get('b')).toEqual([2, 3]);
    const intKeys = decodeCbor(hex('a201020304')) as Map<unknown, unknown>;
    expect(intKeys.get(1)).toBe(2);
    expect(intKeys.get(3)).toBe(4);
  });

  it('decodes simple values and floats', () => {
    expect(decodeCbor(hex('f4'))).toBe(false);
    expect(decodeCbor(hex('f5'))).toBe(true);
    expect(decodeCbor(hex('f6'))).toBeNull();
    expect(decodeCbor(hex('f7'))).toBeUndefined();
    expect(decodeCbor(hex('f93c00'))).toBe(1);
    expect(decodeCbor(hex('f9c400'))).toBe(-4);
    expect(decodeCbor(hex('fa47c35000'))).toBe(100000);
    expect(decodeCbor(hex('fb3ff199999999999a'))).toBe(1.1);
  });

  it('skips tags and keeps the tagged value', () => {
    expect(decodeCbor(hex('c11a514b67b0'))).toBe(1363896240);
  });

  it('rejects truncated input, trailing bytes and indefinite lengths', () => {
    expect(() => decodeCbor(hex('44010203'))).toThrow(CborError);
    expect(() => decodeCbor(hex('0000'))).toThrow(CborError);
    expect(() => decodeCbor(hex('5f42010243030405ff'))).toThrow(CborError);
  });
});
