const test = require('node:test');
const assert = require('node:assert/strict');
const { createSignedQrValue, parseAndVerifyQrValue } = require('../src/utils/qr');
const { formatTokenCode } = require('../src/utils/tokenFormat');
const { isServiceOpenNow, generateTimeSlots } = require('../src/utils/time');

test('createSignedQrValue and parseAndVerifyQrValue round-trip succeeds', () => {
  const secret = 'test-secret-123';
  const qr = createSignedQrValue(
    { tokenId: 45, serviceId: 3, date: '2026-12-07' },
    secret
  );

  const parsed = parseAndVerifyQrValue(qr, secret);
  assert.equal(parsed.valid, true);
  assert.equal(parsed.tokenId, 45);
  assert.equal(parsed.serviceId, 3);
  assert.equal(parsed.date, '2026-12-07');
});

test('parseAndVerifyQrValue rejects tampered payload or signature', () => {
  const secret = 'test-secret-123';
  const qr = createSignedQrValue(
    { tokenId: 45, serviceId: 3, date: '2026-12-07' },
    secret
  );

  const tamperedToken = qr.replace(':45:', ':46:');
  assert.equal(parseAndVerifyQrValue(tamperedToken, secret).valid, false);

  const wrongSecret = parseAndVerifyQrValue(qr, 'different-secret');
  assert.equal(wrongSecret.valid, false);

  assert.equal(parseAndVerifyQrValue('invalid-qr', secret).valid, false);
});

test('formatTokenCode formats prefix and zero-padded token number', () => {
  assert.equal(formatTokenCode('a', 1), 'A-001');
  assert.equal(formatTokenCode('OP', 45), 'OP-045');
  assert.equal(formatTokenCode('L', 102), 'L-102');
});

test('isServiceOpenNow evaluates time window accurately', () => {
  const morning = new Date('2026-12-07T10:30:00');
  const night = new Date('2026-12-07T22:15:00');

  assert.equal(isServiceOpenNow('09:00', '17:00', morning), true);
  assert.equal(isServiceOpenNow('09:00', '17:00', night), false);
  assert.equal(isServiceOpenNow('00:00', '23:59', night), true);
});

test('generateTimeSlots builds formatted 30-min slots', () => {
  const slots = generateTimeSlots('09:00', '11:00', 30);
  assert.deepEqual(slots, ['09:00 AM', '09:30 AM', '10:00 AM', '10:30 AM']);
});
