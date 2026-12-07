function formatTokenCode(prefix = 'A', tokenNumber = 1) {
  const cleanPrefix = (prefix || 'A').trim().toUpperCase().slice(0, 2);
  const padded = String(tokenNumber).padStart(3, '0');
  return `${cleanPrefix}-${padded}`;
}

module.exports = { formatTokenCode };
