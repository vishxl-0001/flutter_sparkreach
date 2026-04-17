require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');

async function seed() {
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST,
    port: process.env.DB_PORT,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
    multipleStatements: true,
  });

  console.log('🌱 Seeding demo data...');

  const riderHash = await bcrypt.hash('demo123', 12);
  const hostHash = await bcrypt.hash('demo123', 12);
  const adminHash = await bcrypt.hash('demo123', 12);

  // Insert demo users
  await conn.query(`
    INSERT IGNORE INTO users (id, name, email, password_hash, phone, role, status, is_host_approved, is_email_verified)
    VALUES
      ('rider-001', 'Arjun Reddy', 'rider@demo.com', '${riderHash}', '+91 9876543210', 'rider', 'active', FALSE, TRUE),
      ('host-001', 'Priya Sharma', 'host@demo.com', '${hostHash}', '+91 9123456789', 'host', 'active', TRUE, TRUE),
      ('admin-001', 'SparkReach Admin', 'admin@demo.com', '${adminHash}', '+91 9000000000', 'admin', 'active', FALSE, TRUE);
  `);

  // Insert demo stations (exact location hidden from approx by ~500m)
  await conn.query(`
    INSERT IGNORE INTO stations
    (id, host_id, title, description, address,
     approx_lat, approx_lng, exact_lat, exact_lng,
     price_per_kwh, power_kw, connector_type, status, rating, total_reviews,
     amenities, image_urls, availability)
    VALUES
    ('station-001', 'host-001', 'Home Charger - Bandra West',
     'Type 2 AC charger in covered parking. Clean & safe.',
     '14, Linking Road, Bandra West, Mumbai - 400050',
     19.0596, 72.8295, 19.0550, 72.8300,
     8.50, 7.4, 'type2', 'available', 4.8, 47,
     '["Covered Parking","WiFi","Restroom","CCTV"]',
     '[]',
     '{"mon":true,"tue":true,"wed":true,"thu":true,"fri":false,"sat":true,"sun":true}'),

    ('station-002', 'host-001', 'Fast CCS DC Charger - Koramangala',
     'DC fast charger, 50kW. Perfect for quick top-ups.',
     '80 Feet Road, Koramangala 4th Block, Bangalore - 560034',
     12.9352, 77.6245, 12.9340, 77.6260,
     12.00, 50.0, 'ccs', 'available', 4.6, 92,
     '["24/7 Access","CCTV","AC Lounge","Security Guard"]',
     '[]',
     '{"mon":true,"tue":true,"wed":true,"thu":true,"fri":true,"sat":true,"sun":true}'),

    ('station-003', 'host-001', 'Solar EV Charger - Jubilee Hills',
     'Solar-powered Type 2 charger. 100% green energy!',
     'Road No. 36, Jubilee Hills, Hyderabad - 500033',
     17.4326, 78.4071, 17.4320, 78.4080,
     7.00, 11.0, 'type2', 'available', 4.9, 31,
     '["Solar Powered","Garden View","Parking","Quiet Area"]',
     '[]',
     '{"mon":true,"tue":true,"wed":true,"thu":true,"fri":true,"sat":false,"sun":false}');
  `);

  // Host profile
  await conn.query(`
    INSERT IGNORE INTO host_profiles (user_id, bio, rating, total_reviews, total_earnings)
    VALUES ('host-001', 'EV enthusiast sharing my home charger. Always available to help!', 4.8, 170, 12840.50);
  `);

  // Rider profile
  await conn.query(`
    INSERT IGNORE INTO rider_profiles (user_id, vehicle_model, vehicle_number, connector_type, total_bookings)
    VALUES ('rider-001', 'Tata Nexon EV', 'MH01AB1234', 'type2', 12);
  `);

  console.log('✅ Demo seed completed!');
  console.log('');
  console.log('Demo credentials:');
  console.log('  Rider  → rider@demo.com  / demo123');
  console.log('  Host   → host@demo.com   / demo123');
  console.log('  Admin  → admin@demo.com  / demo123');

  await conn.end();
}

seed().catch(err => {
  console.error('❌ Seed failed:', err);
  process.exit(1);
});
