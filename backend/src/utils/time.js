function getTodayDateString(now = new Date()) {
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, '0');
  const day = String(now.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

function parseTimeToMinutes(timeStr) {
  if (!timeStr) return 0;
  const parts = String(timeStr).split(':');
  const hours = Number(parts[0]) || 0;
  const minutes = Number(parts[1]) || 0;
  return hours * 60 + minutes;
}

function isServiceOpenNow(openTimeStr, closeTimeStr, now = new Date()) {
  const openMin = parseTimeToMinutes(openTimeStr);
  const closeMin = parseTimeToMinutes(closeTimeStr);
  if (openMin === 0 && closeMin >= 23 * 60 + 59) {
    return true;
  }
  const currentMin = now.getHours() * 60 + now.getMinutes();
  if (closeMin >= openMin) {
    return currentMin >= openMin && currentMin <= closeMin;
  }
  return currentMin >= openMin || currentMin <= closeMin;
}

function formatMinutes12h(totalMinutes) {
  const hours24 = Math.floor(totalMinutes / 60) % 24;
  const mins = totalMinutes % 60;
  const period = hours24 >= 12 ? 'PM' : 'AM';
  const hours12 = hours24 % 12 === 0 ? 12 : hours24 % 12;
  return `${String(hours12).padStart(2, '0')}:${String(mins).padStart(2, '0')} ${period}`;
}

function generateTimeSlots(openTimeStr, closeTimeStr, intervalMinutes = 30) {
  const openMin = parseTimeToMinutes(openTimeStr);
  const closeMin = parseTimeToMinutes(closeTimeStr);
  const slots = [];
  const end = closeMin > openMin ? closeMin : openMin + 8 * 60;
  for (let m = openMin; m < end && slots.length < 12; m += intervalMinutes) {
    slots.push(formatMinutes12h(m));
  }
  return slots;
}

function haversineDistanceKm(lat1, lon1, lat2, lon2) {
  if (
    lat1 == null ||
    lon1 == null ||
    lat2 == null ||
    lon2 == null ||
    Number.isNaN(Number(lat1)) ||
    Number.isNaN(Number(lon1))
  ) {
    return null;
  }
  const toRad = (deg) => (deg * Math.PI) / 180;
  const R = 6371;
  const dLat = toRad(Number(lat2) - Number(lat1));
  const dLon = toRad(Number(lon2) - Number(lon1));
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(Number(lat1))) *
      Math.cos(toRad(Number(lat2))) *
      Math.sin(dLon / 2) ** 2;
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return Math.round(R * c * 10) / 10;
}

module.exports = {
  getTodayDateString,
  parseTimeToMinutes,
  isServiceOpenNow,
  generateTimeSlots,
  haversineDistanceKm,
};
