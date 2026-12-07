const { pool } = require('../config/db');
const { AppError } = require('../middleware/errorHandler');
const {
  getTodayDateString,
  isServiceOpenNow,
  generateTimeSlots,
  haversineDistanceKm,
} = require('../utils/time');

function createOrgService({ db = pool } = {}) {
  async function computeDynamicAvgServiceTime(clientOrDb, serviceId, fallbackMin) {
    const { rows } = await clientOrDb.query(
      `SELECT ROUND(AVG(duration_min))::int AS dynamic_avg
       FROM (
         SELECT GREATEST(1, EXTRACT(EPOCH FROM (completed_at - called_at)) / 60.0) AS duration_min
         FROM tokens
         WHERE service_id = $1
           AND status = 'completed'
           AND called_at IS NOT NULL
           AND completed_at IS NOT NULL
           AND completed_at > called_at
         ORDER BY completed_at DESC
         LIMIT 10
       ) recent`,
      [serviceId]
    );
    const dynamicAvg = rows[0]?.dynamic_avg;
    return dynamicAvg && dynamicAvg > 0 ? dynamicAvg : fallbackMin;
  }

  async function listOrganizations({ search = '', type = '', lat = null, lng = null } = {}) {
    const today = getTodayDateString();
    const params = [today];
    const conditions = [];

    if (type && type.toLowerCase() !== 'all') {
      params.push(type.toLowerCase());
      conditions.push(`o.type = $${params.length}`);
    }

    if (search && search.trim()) {
      params.push(`%${search.trim()}%`);
      conditions.push(
        `(o.name ILIKE $${params.length} OR o.address ILIKE $${params.length} OR EXISTS (
           SELECT 1 FROM services s2 WHERE s2.org_id = o.id AND s2.name ILIKE $${params.length}
         ))`
      );
    }

    const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    const { rows } = await db.query(
      `SELECT o.id, o.name, o.type, o.address, o.phone, o.image_url,
              o.open_time, o.close_time, o.latitude, o.longitude,
              COUNT(DISTINCT s.id) FILTER (WHERE s.is_active = TRUE)::int AS service_count,
              COUNT(t.id) FILTER (WHERE t.date = $1 AND t.status = 'waiting')::int AS current_queue_length
       FROM organizations o
       LEFT JOIN services s ON s.org_id = o.id
       LEFT JOIN tokens t ON t.service_id = s.id
       ${whereClause}
       GROUP BY o.id
       ORDER BY o.id ASC`,
      params
    );

    const now = new Date();
    return rows.map((org) => ({
      ...org,
      is_open_now: isServiceOpenNow(org.open_time, org.close_time, now),
      distance_km: haversineDistanceKm(lat, lng, org.latitude, org.longitude),
    }));
  }

  async function getOrganizationById(orgId) {
    const { rows } = await db.query(
      `SELECT id, name, type, address, phone, image_url, open_time, close_time,
              latitude, longitude, admin_id, created_at
       FROM organizations
       WHERE id = $1`,
      [orgId]
    );
    if (rows.length === 0) {
      throw new AppError(404, 'Organization not found', 'ORG_NOT_FOUND');
    }
    const org = rows[0];
    return {
      ...org,
      is_open_now: isServiceOpenNow(org.open_time, org.close_time),
    };
  }

  async function listServicesByOrg(orgId, { date = getTodayDateString() } = {}) {
    await getOrganizationById(orgId);

    const { rows: services } = await db.query(
      `SELECT s.id, s.org_id, s.name, s.description, s.code_prefix,
              s.avg_service_time_min, s.open_time, s.close_time, s.is_active,
              COUNT(t.id) FILTER (WHERE t.date = $2 AND t.status = 'waiting')::int AS current_queue_count,
              MAX(t.token_code) FILTER (WHERE t.date = $2 AND t.status IN ('called', 'serving')) AS now_serving_code
       FROM services s
       LEFT JOIN tokens t ON t.service_id = s.id
       WHERE s.org_id = $1
       GROUP BY s.id
       ORDER BY s.id ASC`,
      [orgId, date]
    );

    const now = new Date();
    const enriched = [];
    for (const svc of services) {
      const effectiveAvg = await computeDynamicAvgServiceTime(
        db,
        svc.id,
        svc.avg_service_time_min
      );
      const isOpen = svc.is_active && isServiceOpenNow(svc.open_time, svc.close_time, now);
      enriched.push({
        ...svc,
        effective_avg_service_time_min: effectiveAvg,
        estimated_wait_min: svc.current_queue_count * effectiveAvg,
        is_open_now: isOpen,
        time_slots: generateTimeSlots(svc.open_time, svc.close_time),
      });
    }

    return enriched;
  }

  return {
    computeDynamicAvgServiceTime,
    listOrganizations,
    getOrganizationById,
    listServicesByOrg,
  };
}

const defaultOrgService = createOrgService();

module.exports = {
  createOrgService,
  ...defaultOrgService,
};
