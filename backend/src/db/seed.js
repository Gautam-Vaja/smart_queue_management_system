const { pool, withTransaction } = require('../config/db');
const { runMigrations } = require('./migrate');
const { createSignedQrValue } = require('../utils/qr');
const { formatTokenCode } = require('../utils/tokenFormat');
const { getTodayDateString } = require('../utils/time');

async function seedDatabase(dbPool = pool) {
  await runMigrations(dbPool);

  return withTransaction(async (client) => {
    const existingOrgs = await client.query(
      'SELECT COUNT(*)::int AS count FROM organizations'
    );
    if (existingOrgs.rows[0].count > 0) {
      console.log('Seed skipped: organizations already exist.');
      return { seeded: false };
    }

    const adminRes = await client.query(
      `INSERT INTO users (firebase_uid, name, phone, email, role)
       VALUES ($1, $2, $3, $4, $5)
       ON CONFLICT (firebase_uid) DO UPDATE SET role = EXCLUDED.role
       RETURNING id`,
      ['admin-demo-uid', 'QueueEase Admin', '+919000000001', 'admin@queueease.app', 'admin']
    );
    const adminId = adminRes.rows[0].id;

    const staffRes = await client.query(
      `INSERT INTO users (firebase_uid, name, phone, email, role)
       VALUES ($1, $2, $3, $4, $5)
       ON CONFLICT (firebase_uid) DO UPDATE SET role = EXCLUDED.role
       RETURNING id`,
      ['staff-demo-uid', 'Priya Sharma', '+919000000002', 'staff@queueease.app', 'staff']
    );
    const staffId = staffRes.rows[0].id;

    const userRes = await client.query(
      `INSERT INTO users (firebase_uid, name, phone, email, role)
       VALUES ($1, $2, $3, $4, $5)
       ON CONFLICT (firebase_uid) DO UPDATE SET name = EXCLUDED.name
       RETURNING id`,
      ['user-gautam-uid', 'Gautam Vaja', '+919876543210', 'gautam@queueease.app', 'user']
    );
    const demoUserId = userRes.rows[0].id;

    const extraUserRes = await client.query(
      `INSERT INTO users (firebase_uid, name, phone, email, role)
       VALUES ($1, $2, $3, $4, $5)
       ON CONFLICT (firebase_uid) DO UPDATE SET name = EXCLUDED.name
       RETURNING id`,
      ['user-aarav-uid', 'Aarav Mehta', '+919811112233', 'aarav@example.com', 'user']
    );
    const extraUserId = extraUserRes.rows[0].id;

    const orgCatalog = [
      {
        name: 'City Hospital',
        type: 'hospital',
        address: '142 Healthcare Blvd, Sector 4',
        phone: '+91-11-2654-8800',
        openTime: '00:00',
        closeTime: '23:59',
        lat: 23.0225,
        lng: 72.5714,
        services: [
          { name: 'OPD', description: 'General outpatient consultation', prefix: 'A', avg: 5, open: '00:00', close: '23:59' },
          { name: 'Lab', description: 'Blood tests and pathology diagnostics', prefix: 'L', avg: 8, open: '07:00', close: '22:00' },
          { name: 'Pharmacy', description: 'Prescription medication pickup', prefix: 'P', avg: 4, open: '00:00', close: '23:59' },
        ],
      },
      {
        name: 'State National Bank',
        type: 'bank',
        address: '22 Financial Plaza, MG Road',
        phone: '+91-11-2345-6700',
        openTime: '09:30',
        closeTime: '17:30',
        lat: 23.0301,
        lng: 72.5621,
        services: [
          { name: 'Cash Deposit', description: 'Cash & cheque counter transactions', prefix: 'C', avg: 4, open: '09:30', close: '17:00' },
          { name: 'Loan Desk', description: 'Personal, home, and business loans', prefix: 'N', avg: 12, open: '10:00', close: '17:00' },
          { name: 'Account Services', description: 'KYC updates and passbook printing', prefix: 'S', avg: 7, open: '09:30', close: '17:30' },
        ],
      },
      {
        name: 'CarePlus Dental & Eye Clinic',
        type: 'clinic',
        address: '88 Green Park Avenue',
        phone: '+91-11-4100-9911',
        openTime: '09:00',
        closeTime: '21:00',
        lat: 23.0155,
        lng: 72.5802,
        services: [
          { name: 'Dental Consultation', description: 'Routine checkup and scaling', prefix: 'D', avg: 15, open: '09:00', close: '21:00' },
          { name: 'Vision Checkup', description: 'Optometry and refraction test', prefix: 'V', avg: 10, open: '09:00', close: '20:30' },
        ],
      },
      {
        name: 'Civic Passport & RTO Office',
        type: 'government',
        address: '10 Central Secretariat Road',
        phone: '+91-11-2200-4455',
        openTime: '09:00',
        closeTime: '18:00',
        lat: 23.0412,
        lng: 72.5534,
        services: [
          { name: 'Document Verification', description: 'Biometrics and identity verification', prefix: 'G', avg: 6, open: '09:00', close: '17:30' },
          { name: 'License Renewal', description: 'Driving license and registration desk', prefix: 'R', avg: 8, open: '09:30', close: '17:30' },
        ],
      },
      {
        name: 'Metro Telecom Service Hub',
        type: 'other',
        address: '55 Tech Square, Ground Floor',
        phone: '+91-11-4900-1200',
        openTime: '10:00',
        closeTime: '20:00',
        lat: 23.0289,
        lng: 72.5488,
        services: [
          { name: 'SIM & Support Desk', description: 'eSIM activation and billing help', prefix: 'M', avg: 5, open: '10:00', close: '20:00' },
        ],
      },
    ];

    let firstServiceId = null;
    let firstCounterId = null;

    for (const org of orgCatalog) {
      const orgInsert = await client.query(
        `INSERT INTO organizations (name, type, address, phone, open_time, close_time, latitude, longitude, admin_id)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
         RETURNING id`,
        [org.name, org.type, org.address, org.phone, org.openTime, org.closeTime, org.lat, org.lng, adminId]
      );
      const orgId = orgInsert.rows[0].id;

      for (const svc of org.services) {
        const svcInsert = await client.query(
          `INSERT INTO services (org_id, name, description, code_prefix, avg_service_time_min, open_time, close_time, is_active)
           VALUES ($1, $2, $3, $4, $5, $6, $7, TRUE)
           RETURNING id`,
          [orgId, svc.name, svc.description, svc.prefix, svc.avg, svc.open, svc.close]
        );
        const serviceId = svcInsert.rows[0].id;

        const c1 = await client.query(
          `INSERT INTO counters (service_id, name, staff_id, is_active)
           VALUES ($1, $2, $3, TRUE) RETURNING id`,
          [serviceId, 'Counter 1', staffId]
        );
        await client.query(
          `INSERT INTO counters (service_id, name, staff_id, is_active)
           VALUES ($1, $2, $3, TRUE)`,
          [serviceId, 'Counter 2', adminId]
        );

        if (!firstServiceId) {
          firstServiceId = serviceId;
          firstCounterId = c1.rows[0].id;
        }
      }
    }

    // Seed sample tokens for City Hospital OPD so dashboard & queue have live initial data
    if (firstServiceId) {
      const today = getTodayDateString();
      const samples = [
        { num: 1, status: 'completed', userId: extraUserId, counterId: firstCounterId, slot: '09:00 AM', minsAgoBooked: 70, minsAgoCalled: 60, minsAgoCompleted: 54 },
        { num: 2, status: 'completed', userId: extraUserId, counterId: firstCounterId, slot: '09:30 AM', minsAgoBooked: 55, minsAgoCalled: 45, minsAgoCompleted: 40 },
        { num: 3, status: 'serving', userId: extraUserId, counterId: firstCounterId, slot: '10:00 AM', minsAgoBooked: 30, minsAgoCalled: 4, minsAgoCompleted: null },
        { num: 4, status: 'waiting', userId: extraUserId, counterId: null, slot: '10:00 AM', minsAgoBooked: 20, minsAgoCalled: null, minsAgoCompleted: null },
        { num: 5, status: 'waiting', userId: demoUserId, counterId: null, slot: '10:30 AM', minsAgoBooked: 10, minsAgoCalled: null, minsAgoCompleted: null },
      ];

      for (const s of samples) {
        const code = formatTokenCode('A', s.num);
        const res = await client.query(
          `INSERT INTO tokens (
             service_id, user_id, counter_id, token_number, token_code, date, status,
             booked_at, called_at, completed_at, scheduled_slot
           )
           VALUES (
             $1, $2, $3, $4, $5, $6, $7,
             NOW() - ($8 || ' minutes')::interval,
             CASE WHEN $9::int IS NOT NULL THEN NOW() - ($9 || ' minutes')::interval ELSE NULL END,
             CASE WHEN $10::int IS NOT NULL THEN NOW() - ($10 || ' minutes')::interval ELSE NULL END,
             $11
           )
           RETURNING id`,
          [
            firstServiceId,
            s.userId,
            s.counterId,
            s.num,
            code,
            today,
            s.status,
            String(s.minsAgoBooked),
            s.minsAgoCalled !== null ? String(s.minsAgoCalled) : null,
            s.minsAgoCompleted !== null ? String(s.minsAgoCompleted) : null,
            s.slot,
          ]
        );
        const tokenId = res.rows[0].id;
        const qr = createSignedQrValue({
          tokenId,
          serviceId: firstServiceId,
          date: today,
        });
        await client.query('UPDATE tokens SET qr_code_value = $1 WHERE id = $2', [
          qr,
          tokenId,
        ]);
      }
    }

    console.log('Seed completed successfully.');
    return { seeded: true };
  }, dbPool);
}

if (require.main === module) {
  seedDatabase()
    .then(async () => {
      await pool.end();
      process.exit(0);
    })
    .catch(async (err) => {
      console.error('Seed failed:', err);
      await pool.end();
      process.exit(1);
    });
}

module.exports = { seedDatabase };
