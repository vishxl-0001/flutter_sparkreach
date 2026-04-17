const mysql = require('mysql2/promise');
const bcrypt = require('bcryptjs');
const fs = require('fs');
const csv = require('csv-parser');

async function seedDatabase() {
  const pool = mysql.createPool({
    host: 'localhost',
    user: 'root',
    password: 'Vishal123!',
    database: 'flutter_sparkreach',
  });

  try {
    console.log('🌱 Starting seeding...');

    // ✅ USERS (same as before)
    const hashedPassword = await bcrypt.hash('demo123', 10);

    const users = [
      { email: 'admin@demo.com', role: 'admin' },
      { email: 'host@demo.com', role: 'host' },
      { email: 'rider@demo.com', role: 'rider' },
    ];

    let hostId = 1;

    for (const user of users) {
      await pool.execute(
        `INSERT IGNORE INTO users (email, password_hash, role) VALUES (?, ?, ?)`,
        [user.email, hashedPassword, user.role]
      );

      if (user.role === 'host') {
        const [rows] = await pool.execute(
          `SELECT id FROM users WHERE email = ?`,
          [user.email]
        );
        hostId = rows[0].id;
      }
    }

    console.log('✅ Users done');

    // 🔥 CSV PART (THIS WAS MISSING BEFORE)
    console.log("📂 Reading CSV...");

    const chargers = [];

    await new Promise((resolve, reject) => {
      fs.createReadStream(__dirname + '/ev-charging-stations-india.csv')
        .pipe(csv())
        .on('data', (row) => chargers.push(row))
        .on('end', resolve)
        .on('error', reject);
    });

    console.log("📊 Chargers found:", chargers.length);
    console.log("🧪 Sample:", chargers[0]);

    // 🔥 INSERT CHARGERS
    for (const row of chargers) {
  try {
    const lat = parseFloat(
      row.latitude || row.lat || row.Latitude || row.lattitude
    );

    const lng = parseFloat(
      row.longitude || row.lng || row.Longitude
    );

    if (isNaN(lat) || isNaN(lng)) {
      console.log("❌ Skipping invalid:", row);
      continue;
    }

    await pool.execute(
      `INSERT INTO chargers 
      (host_id, location_name, charger_type, power_output_kw, price_per_hour, address, latitude, longitude, is_active)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1)`,
      [
        hostId,
        row.name || "Station",
        "Type 2",
        60,
        50,
        row.address || "India",
        lat,
        lng
      ]
    );

  } catch (err) {
    console.log("❌ REAL ERROR:", err.message);
  }
}

    console.log('🚀 Chargers inserted!');
  } catch (err) {
    console.error('❌ Error:', err);
  } finally {
    await pool.end();
  }
}

seedDatabase();