import { generateChecksum, verifyChecksum } from '../../../supabase/functions/_shared/services/paytm.ts';

const KEY = 'abcdef0123456789'; // 16 bytes, like a real Paytm merchant key

test('a generated checksum verifies against the same params', () => {
  const params = { MID: 'test_mid', ORDERID: 'order_1', TXNAMOUNT: '100.00', STATUS: 'TXN_SUCCESS' };
  const checksum = generateChecksum(params, KEY);
  expect(verifyChecksum(params, KEY, checksum)).toBe(true);
});

test('a tampered param fails verification', () => {
  const params = { MID: 'test_mid', ORDERID: 'order_1', TXNAMOUNT: '100.00', STATUS: 'TXN_SUCCESS' };
  const checksum = generateChecksum(params, KEY);
  expect(verifyChecksum({ ...params, TXNAMOUNT: '999.00' }, KEY, checksum)).toBe(false);
});

test('the wrong merchant key fails verification', () => {
  const params = { MID: 'test_mid', ORDERID: 'order_1' };
  const checksum = generateChecksum(params, KEY);
  expect(verifyChecksum(params, 'different0123456', checksum)).toBe(false);
});

test('two checksums for the same params differ (random salt) but both verify', () => {
  const params = { ORDERID: 'order_2' };
  const a = generateChecksum(params, KEY);
  const b = generateChecksum(params, KEY);
  expect(a).not.toBe(b);
  expect(verifyChecksum(params, KEY, a)).toBe(true);
  expect(verifyChecksum(params, KEY, b)).toBe(true);
});
