const { pool } = require('../config/db');
const { AppError } = require('../middleware/errorHandler');
const { getTodayDateString } = require('../utils/time');

function createAdminService({ db = pool } = {}) {
  async function getServiceQueue(serviceId, { date = getTodayDateString() } = {}) {
    const { rows: svcRows } = await db.query(
      `SELECT s.*, o.name AS org_name
       FROM services s
       JOIN organizations o ON o.id = s.org_id
       WHERE s.id = $1`,
      [serviceId]
    );
    if (svcRows.length === 0) {
      throw new AppError(404, 'Service not found', 'SERVICE_NOT_FOUND');
    }

    const { rows: servingRows } = await db.query(
      `SELECT t.id, t.token_number, t.token_code, t.status, t.called_at,
              u.name AS user_name, u.phone AS user_phone,
              c.id AS counter_id, c.name AS counter_name
       FROM tokens t
       JOIN users u ON u.id = t.user_id
       LEFT JOIN counters c ON c.id = t.counter_id
       WHERE t.service_id = $1
         AND t.date = $2
         AND t.status IN ('called', 'serving')
       ORDER BY t.called_at DESC NULLS LAST, t.token_number DESC
       LIMIT 1`,
      [serviceId, date]
    );

    const { rows: waitingRows } = await db.query(
      `SELECT t.id, t.token_number, t.token_code, t.status, t.booked_at, t.scheduled_slot,
              u.id AS user_id, u.name AS user_name, u.phone AS user_phone,
              GREATEST(0, ROUND(EXTRACT(EPOCH FROM (NOW() - t.booked_at)) / 60.0))::int AS waiting_minutes
       FROM tokens t
       JOIN users u ON u.id = t.user_id
       WHERE t.service_id = $1
         AND t.date = $2
         AND t.status = 'waiting'
       ORDER BY t.token_number ASC`,
      [serviceId, date]
    );

    const { rows: counters } = await db.query(
      'SELECT id, service_id, name, staff_id, is_active FROM counters WHERE service_id = $1 ORDER BY id ASC',
      [serviceId]
    );

    return {
      service: svcRows[0],
      now_serving: servingRows[0] || null,
      waiting_list: waitingRows,
      counters,
    };
  }

  async function getDashboardStats({ orgId = null, date = getTodayDateString() } = {}) {
    const params = [date];
    let orgFilter = '';
    if (orgId) {
      params.push(orgId);
      orgFilter = `AND s.org_id = $${params.length}`;
    }

    const { rows: summaryRows } = await db.query(
      `SELECT
         COUNT(t.id)::int AS total_tokens_today,
         COUNT(t.id) FILTER (WHERE t.status = 'waiting')::int AS waiting_count,
         COUNT(t.id) FILTER (WHERE t.status = 'completed')::int AS served_count,
         COALESCE(
           ROUND(AVG(EXTRACT(EPOCH FROM (t.called_at - t.booked_at)) / 60.0)
             FILTER (WHERE t.called_at IS NOT NULL)),
           0
         )::int AS avg_wait_time_min
       FROM tokens t
       JOIN services s ON s.id = t.service_id
       WHERE t.date = $1 ${orgFilter}`,
      params
    );

    const { rows: hourlyRows } = await db.query(
      `SELECT EXTRACT(HOUR FROM t.booked_at)::int AS hour,
              COUNT(t.id)::int AS count
       FROM tokens t
       JOIN services s ON s.id = t.service_id
       WHERE t.date = $1 ${orgFilter}
       GROUP BY hour
       ORDER BY hour ASC`,
      params
    );

    const servicesParams = [];
    let servicesWhere = '';
    if (orgId) {
      servicesParams.push(orgId);
      servicesWhere = 'WHERE s.org_id = $1';
    }
    const { rows: servicesRows } = await db.query(
      `SELECT s.id, s.org_id, s.name, s.code_prefix, s.avg_service_time_min,
              s.open_time, s.close_time, s.is_active, o.name AS org_name
       FROM services s
       JOIN organizations o ON o.id = s.org_id
       ${servicesWhere}
       ORDER BY s.id ASC`,
      servicesParams
    );

    return {
      ...summaryRows[0],
      hourly_tokens: hourlyRows,
      services: servicesRows,
    };
  }

  async function listAllServices({ orgId = null } = {}) {
    const params = [];
    let where = '';
    if (orgId) {
      params.push(orgId);
      where = 'WHERE s.org_id = $1';
    }
    const { rows } = await db.query(
      `SELECT s.*, o.name AS org_name
       FROM services s
       JOIN organizations o ON o.id = s.org_id
       ${where}
       ORDER BY s.id ASC`,
      params
    );
    return rows;
  }

  async function createService(payload) {
    const {
      org_id,
      name,
      description = '',
      code_prefix = 'A',
      avg_service_time_min = 5,
      open_time = '09:00',
      close_time = '17:00',
      is_active = true,
    } = payload;

    if (!org_id || !name) {
      throw new AppError(400, 'org_id and name are required', 'VALIDATION_ERROR');
    }

    const { rows } = await db.query(
      `INSERT INTO services (
         org_id, name, description, code_prefix, avg_service_time_min,
         open_time, close_time, is_active
       )
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
       RETURNING *`,
      [
        org_id,
        String(name).trim(),
        description,
        String(code_prefix).trim().toUpperCase().slice(0, 2) || 'A',
        Number(avg_service_time_min) || 5,
        open_time,
        close_time,
        Boolean(is_active),
      ]
    );

    const created = rows[0];
    await db.query(
      'INSERT INTO counters (service_id, name, is_active) VALUES ($1, $2, TRUE)',
      [created.id, 'Counter 1']
    );

    return created;
  }

  async function updateService(serviceId, payload) {
    const fields = {};
    if (payload.name !== undefined) fields.name = String(payload.name).trim();
    if (payload.description !== undefined) fields.description = payload.description;
    if (payload.code_prefix !== undefined) {
      fields.code_prefix = String(payload.code_prefix).trim().toUpperCase().slice(0, 2);
    }
    if (payload.avg_service_time_min !== undefined) {
      fields.avg_service_time_min = Number(payload.avg_service_time_min);
    }
    if (payload.open_time !== undefined) fields.open_time = payload.open_time;
    if (payload.close_time !== undefined) fields.close_time = payload.close_time;
    if (payload.is_active !== undefined) fields.is_active = Boolean(payload.is_active);

    const keys = Object.keys(fields);
    if (keys.length === 0) {
      const { rows } = await db.query('SELECT * FROM services WHERE id = $1', [
        serviceId,
      ]);
      if (rows.length === 0) {
        throw new AppError(404, 'Service not found', 'SERVICE_NOT_FOUND');
      }
      return rows[0];
    }

    const setClauses = keys.map((k, idx) => `${k} = $${idx + 2}`);
    const values = [serviceId, ...keys.map((k) => fields[k])];

    const { rows } = await db.query(
      `UPDATE services SET ${setClauses.join(', ')} WHERE id = $1 RETURNING *`,
      values
    );
    if (rows.length === 0) {
      throw new AppError(404, 'Service not found', 'SERVICE_NOT_FOUND');
    }
    return rows[0];
  }

  async function deleteService(serviceId) {
    const { rowCount } = await db.query('DELETE FROM services WHERE id = $1', [
      serviceId,
    ]);
    if (rowCount === 0) {
      throw new AppError(404, 'Service not found', 'SERVICE_NOT_FOUND');
    }
    return { deleted: true, id: Number(serviceId) };
  }

  async function getReports({ from = null, to = null, orgId = null } = {}) {
    const today = getTodayDateString();
    const toDate = to || today;
    const fromDateObj = new Date(toDate);
    fromDateObj.setDate(fromDateObj.getDate() - 6);
    const fromDate = from || getTodayDateString(fromDateObj);

    const params = [fromDate, toDate];
    let orgFilter = '';
    if (orgId) {
      params.push(orgId);
      orgFilter = `AND s.org_id = $${params.length}`;
    }

    const { rows: summaryRows } = await db.query(
      `SELECT
         COUNT(t.id)::int AS total_tokens,
         COUNT(t.id) FILTER (WHERE t.status = 'completed')::int AS completed_tokens,
         COUNT(t.id) FILTER (WHERE t.status IN ('no_show', 'skipped'))::int AS no_show_tokens,
         COALESCE(
           ROUND(AVG(EXTRACT(EPOCH FROM (t.called_at - t.booked_at)) / 60.0)
             FILTER (WHERE t.called_at IS NOT NULL)),
           0
         )::int AS avg_waiting_time_min
       FROM tokens t
       JOIN services s ON s.id = t.service_id
       WHERE t.date BETWEEN $1 AND $2 ${orgFilter}`,
      params
    );

    const summary = summaryRows[0];
    const noShowRate =
      summary.total_tokens > 0
        ? Math.round((summary.no_show_tokens / summary.total_tokens) * 1000) / 10
        : 0;

    const { rows: dailyRows } = await db.query(
      `SELECT TO_CHAR(t.date, 'YYYY-MM-DD') AS date,
              COUNT(t.id)::int AS total,
              COUNT(t.id) FILTER (WHERE t.status = 'completed')::int AS completed
       FROM tokens t
       JOIN services s ON s.id = t.service_id
       WHERE t.date BETWEEN $1 AND $2 ${orgFilter}
       GROUP BY t.date
       ORDER BY t.date ASC`,
      params
    );

    const { rows: peakRows } = await db.query(
      `SELECT EXTRACT(HOUR FROM t.booked_at)::int AS hour,
              COUNT(t.id)::int AS count
       FROM tokens t
       JOIN services s ON s.id = t.service_id
       WHERE t.date BETWEEN $1 AND $2 ${orgFilter}
       GROUP BY hour
       ORDER BY hour ASC`,
      params
    );

    return {
      from: fromDate,
      to: toDate,
      total_tokens: summary.total_tokens,
      completed_tokens: summary.completed_tokens,
      avg_waiting_time_min: summary.avg_waiting_time_min,
      no_show_rate: noShowRate,
      daily_tokens: dailyRows,
      peak_hours: peakRows,
    };
  }

  return {
    getServiceQueue,
    getDashboardStats,
    listAllServices,
    createService,
    updateService,
    deleteService,
    getReports,
  };
}

const defaultAdminService = createAdminService();

module.exports = {
  createAdminService,
  ...defaultAdminService,
};
