require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mysql = require('mysql2/promise');

async function migrate() {
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST,
    port: process.env.DB_PORT,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    multipleStatements: true,
  });

  console.log('🔄 Running migrations...');

  await conn.query(`CREATE DATABASE IF NOT EXISTS ${process.env.DB_NAME}`);
  await conn.query(`USE ${process.env.DB_NAME}`);

  const schema = `
    -- Users table
    CREATE TABLE IF NOT EXISTS users (
      id VARCHAR(36) PRIMARY KEY DEFAULT (UUID()),
      name VARCHAR(100) NOT NULL,
      email VARCHAR(150) UNIQUE NOT NULL,
      password_hash VARCHAR(255) NOT NULL,
      phone VARCHAR(20),
      avatar_url VARCHAR(500),
      role ENUM('rider','host','admin') DEFAULT 'rider',
      status ENUM('active','pending','banned','suspended') DEFAULT 'active',
      is_host_approved BOOLEAN DEFAULT FALSE,
      is_email_verified BOOLEAN DEFAULT FALSE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      INDEX idx_email (email),
      INDEX idx_role (role)
    );

    -- Host profiles
    CREATE TABLE IF NOT EXISTS host_profiles (
      id VARCHAR(36) PRIMARY KEY DEFAULT (UUID()),
      user_id VARCHAR(36) NOT NULL,
      bio TEXT,
      rating DECIMAL(3,2) DEFAULT 0.00,
      total_reviews INT DEFAULT 0,
      total_earnings DECIMAL(10,2) DEFAULT 0.00,
      bank_account_last4 VARCHAR(4),
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    -- Rider profiles
    CREATE TABLE IF NOT EXISTS rider_profiles (
      id VARCHAR(36) PRIMARY KEY DEFAULT (UUID()),
      user_id VARCHAR(36) NOT NULL,
      vehicle_model VARCHAR(100),
      vehicle_number VARCHAR(20),
      connector_type VARCHAR(20),
      total_kwh_charged DECIMAL(10,2) DEFAULT 0.00,
      total_bookings INT DEFAULT 0,
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    -- Charging stations
    CREATE TABLE IF NOT EXISTS stations (
      id VARCHAR(36) PRIMARY KEY DEFAULT (UUID()),
      host_id VARCHAR(36) NOT NULL,
      title VARCHAR(200) NOT NULL,
      description TEXT,
      address VARCHAR(500) NOT NULL,
      approx_lat DECIMAL(10, 8) NOT NULL,
      approx_lng DECIMAL(11, 8) NOT NULL,
      exact_lat DECIMAL(10, 8) NOT NULL,
      exact_lng DECIMAL(11, 8) NOT NULL,
      price_per_kwh DECIMAL(8,2) NOT NULL,
      power_kw DECIMAL(6,2) NOT NULL,
      connector_type ENUM('type1','type2','ccs','chademo','gbt') DEFAULT 'type2',
      status ENUM('available','occupied','offline','maintenance') DEFAULT 'available',
      rating DECIMAL(3,2) DEFAULT 0.00,
      total_reviews INT DEFAULT 0,
      amenities JSON,
      image_urls JSON,
      availability JSON,
      is_active BOOLEAN DEFAULT TRUE,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
      FOREIGN KEY (host_id) REFERENCES users(id) ON DELETE CASCADE,
      INDEX idx_host (host_id),
      INDEX idx_status (status),
      INDEX idx_location (approx_lat, approx_lng)
    );

    -- Bookings
    CREATE TABLE IF NOT EXISTS bookings (
      id VARCHAR(36) PRIMARY KEY DEFAULT (UUID()),
      rider_id VARCHAR(36) NOT NULL,
      host_id VARCHAR(36) NOT NULL,
      station_id VARCHAR(36) NOT NULL,
      scheduled_start DATETIME NOT NULL,
      scheduled_end DATETIME NOT NULL,
      estimated_kwh DECIMAL(8,2),
      total_amount DECIMAL(10,2) NOT NULL,
      status ENUM('pending','confirmed','active','completed','cancelled','expired') DEFAULT 'pending',
      payment_id VARCHAR(200),
      razorpay_order_id VARCHAR(200),
      exact_lat DECIMAL(10,8),
      exact_lng DECIMAL(11,8),
      exact_address VARCHAR(500),
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      confirmed_at TIMESTAMP NULL,
      completed_at TIMESTAMP NULL,
      cancelled_at TIMESTAMP NULL,
      cancellation_reason TEXT,
      FOREIGN KEY (rider_id) REFERENCES users(id),
      FOREIGN KEY (host_id) REFERENCES users(id),
      FOREIGN KEY (station_id) REFERENCES stations(id),
      INDEX idx_rider (rider_id),
      INDEX idx_host (host_id),
      INDEX idx_station (station_id),
      INDEX idx_status (status)
    );

    -- Payments
    CREATE TABLE IF NOT EXISTS payments (
      id VARCHAR(36) PRIMARY KEY DEFAULT (UUID()),
      booking_id VARCHAR(36) NOT NULL,
      rider_id VARCHAR(36) NOT NULL,
      razorpay_payment_id VARCHAR(200),
      razorpay_order_id VARCHAR(200),
      razorpay_signature VARCHAR(500),
      amount DECIMAL(10,2) NOT NULL,
      currency VARCHAR(10) DEFAULT 'INR',
      status ENUM('created','authorized','captured','failed','refunded') DEFAULT 'created',
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (booking_id) REFERENCES bookings(id),
      FOREIGN KEY (rider_id) REFERENCES users(id)
    );

    -- Reviews
    CREATE TABLE IF NOT EXISTS reviews (
      id VARCHAR(36) PRIMARY KEY DEFAULT (UUID()),
      booking_id VARCHAR(36) NOT NULL,
      reviewer_id VARCHAR(36) NOT NULL,
      station_id VARCHAR(36) NOT NULL,
      rating TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
      comment TEXT,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (booking_id) REFERENCES bookings(id),
      FOREIGN KEY (reviewer_id) REFERENCES users(id),
      FOREIGN KEY (station_id) REFERENCES stations(id)
    );

    -- Disputes
    CREATE TABLE IF NOT EXISTS disputes (
      id VARCHAR(36) PRIMARY KEY DEFAULT (UUID()),
      booking_id VARCHAR(36) NOT NULL,
      raised_by VARCHAR(36) NOT NULL,
      against VARCHAR(36) NOT NULL,
      reason TEXT NOT NULL,
      status ENUM('open','investigating','resolved','closed') DEFAULT 'open',
      resolution TEXT,
      resolved_by VARCHAR(36),
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      resolved_at TIMESTAMP NULL,
      FOREIGN KEY (booking_id) REFERENCES bookings(id),
      FOREIGN KEY (raised_by) REFERENCES users(id)
    );
  `;

  await conn.query(schema);
  console.log('✅ Migrations completed successfully!');
  await conn.end();
}

migrate().catch(err => {
  console.error('❌ Migration failed:', err);
  process.exit(1);
});
