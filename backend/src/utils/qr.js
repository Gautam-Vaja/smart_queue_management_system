const crypto = require('crypto');
const config = require('../config/env');

const QR_PREFIX = 'QE1';

function computeSignature(payload, secret = config.qrSecret) {
  return crypto
    .createHmac('sha256', secret)
    .update(payload)
    .digest('hex')
    .slice(0, 24);
}

function createSignedQrValue({ tokenId, serviceId, date }, secret = config.qrSecret) {
  const payload = `${QR_PREFIX}:${tokenId}:${serviceId}:${date}`;
  const sig = computeSignature(payload, secret);
  return `${payload}:${sig}`;
}

function parseAndVerifyQrValue(qrValue, secret = config.qrSecret) {
  if (typeof qrValue !== 'string' || !qrValue.trim()) {
    return { valid: false, reason: 'QR code value is required' };
  }

  const parts = qrValue.trim().split(':');
  if (parts.length !== 5 || parts[0] !== QR_PREFIX) {
    return { valid: false, reason: 'Invalid QR code format' };
  }

  const [, tokenIdRaw, serviceIdRaw, date, providedSig] = parts;
  const tokenId = Number(tokenIdRaw);
  const serviceId = Number(serviceIdRaw);

  if (!Number.isInteger(tokenId) || tokenId <= 0) {
    return { valid: false, reason: 'Invalid token ID in QR code' };
  }
  if (!Number.isInteger(serviceId) || serviceId <= 0) {
    return { valid: false, reason: 'Invalid service ID in QR code' };
  }
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) {
    return { valid: false, reason: 'Invalid date in QR code' };
  }

  const payload = `${QR_PREFIX}:${tokenId}:${serviceId}:${date}`;
  const expectedSig = computeSignature(payload, secret);

  const providedBuf = Buffer.from(providedSig, 'utf8');
  const expectedBuf = Buffer.from(expectedSig, 'utf8');

  if (
    providedBuf.length !== expectedBuf.length ||
    !crypto.timingSafeEqual(providedBuf, expectedBuf)
  ) {
    return { valid: false, reason: 'QR signature verification failed' };
  }

  return {
    valid: true,
    tokenId,
    serviceId,
    date,
  };
}

module.exports = {
  createSignedQrValue,
  parseAndVerifyQrValue,
};
