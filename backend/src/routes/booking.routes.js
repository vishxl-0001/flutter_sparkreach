const express = require('express');
const pool = require('../config/database');
const { authenticate } = require('../middleware/auth.middleware');

const router = express.Router();

// ── POST /bookings ────────────────────────────────────────────────────────────
router.post('/', authenticate, async (req, res) => {
  const { station_id, scheduled_start, scheduled_end, estimated_kwh, total_amount } = req.body;

  try {
    // Get station + host info
    const [stations] = await pool.query(
      'SELECT id, host_id, status FROM chargers WHERE id = ? AND is_active = TRUE',
      [station_id]
    );

    if (!stations.length) return res.status(404).json({ success: false, message: 'Station not found' });
    if (stations[0].status !== 'available') return res.status(409).json({ success: false, message: 'Station not available' });

    // Check for conflicting bookings
    const [conflicts] = await pool.query(
      `SELECT id FROM bookings WHERE station_id = ? AND status IN ('confirmed','active')
       AND NOT (scheduled_end <= ? OR scheduled_start >= ?)`,
      [station_id, scheduled_start, scheduled_end]
    );

    if (conflicts.length) return res.status(409).json({ success: false, message: 'Time slot already booked' });

    const [result] = await pool.query(
      `INSERT INTO bookings (rider_id, host_id, station_id, scheduled_start, scheduled_end, estimated_kwh, total_amount)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [req.user.id, stations[0].host_id, station_id, scheduled_start, scheduled_end, estimated_kwh, total_amount]
    );

    const [booking] = await pool.query(
      `SELECT b.*, s.title AS station_title FROM bookings b
       LEFT JOIN chargers s ON s.id = b.station_id WHERE b.id = ?`,
      [result.insertId]
    );

    res.status(201).json({ success: true, data: booking[0] });
  } catch (err) {
    console.error('Create booking error:', err);
    res.status(500).json({ success: false, message: 'Failed to create booking' });
  }
});

// ── GET /bookings/user/me ─────────────────────────────────────────────────────
router.get('/user/me', authenticate, async (req, res) => {
  try {
    const [bookings] = await pool.query(
      `SELECT b.*, s.title AS station_title, s.approx_lat, s.approx_lng,
              s.connector_type, s.power_kw, s.price_per_kwh, u.name AS host_name
       FROM bookings b
       LEFT JOIN chargers s ON s.id = b.station_id
       LEFT JOIN users u ON u.id = b.host_id
       WHERE b.rider_id = ? ORDER BY b.created_at DESC`,
      [req.user.id]
    );

    // Only expose exact location if confirmed
    const filtered = bookings.map(b => ({
      ...b,
      exact_lat: b.status === 'confirmed' || b.status === 'active' ? b.exact_lat : null,
      exact_lng: b.status === 'confirmed' || b.status === 'active' ? b.exact_lng : null,
      exact_address: b.status === 'confirmed' || b.status === 'active' ? b.exact_address : null,
    }));

    res.json({ success: true, data: filtered });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Failed to fetch bookings' });
  }
});

// ── GET /bookings/host/me ─────────────────────────────────────────────────────
router.get('/host/me', authenticate, async (req, res) => {
  try {
    const [bookings] = await pool.query(
      `SELECT b.*, u.name AS rider_name, u.phone AS rider_phone,
              s.title AS station_title
       FROM bookings b
       LEFT JOIN users u ON u.id = b.rider_id
       LEFT JOIN chargers s ON s.id = b.station_id
       WHERE b.host_id = ? ORDER BY b.created_at DESC`,
      [req.user.id]
    );
    res.json({ success: true, data: bookings });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Failed to fetch bookings' });
  }
});

// ── GET /bookings/:id ─────────────────────────────────────────────────────────
router.get('/:id', authenticate, async (req, res) => {
  try {
    const [bookings] = await pool.query(
      `SELECT b.*, s.title AS station_title, s.approx_lat, s.approx_lng,
              s.connector_type, s.power_kw
       FROM bookings b LEFT JOIN chargers s ON s.id = b.station_id
       WHERE b.id = ? AND (b.rider_id = ? OR b.host_id = ?)`,
      [req.params.id, req.user.id, req.user.id]
    );

    if (!bookings.length) return res.status(404).json({ success: false, message: 'Booking not found' });

    const b = bookings[0];
    // Privacy: mask exact location unless confirmed
    const isConfirmed = b.status === 'confirmed' || b.status === 'active';
    b.exact_lat = isConfirmed ? b.exact_lat : null;
    b.exact_lng = isConfirmed ? b.exact_lng : null;
    b.exact_address = isConfirmed ? b.exact_address : null;

    res.json({ success: true, data: b });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Failed to fetch booking' });
  }
});

// ── PATCH /bookings/:id/confirm ───────────────────────────────────────────────
// Called after successful Razorpay payment — REVEALS exact location
router.patch('/:id/confirm', authenticate, async (req, res) => {
  const { payment_id } = req.body;

  try {
    const [bookings] = await pool.query(
      'SELECT b.*, s.exact_lat, s.exact_lng, s.address FROM bookings b JOIN chargers s ON s.id = b.station_id WHERE b.id = ? AND b.rider_id = ?',
      [req.params.id, req.user.id]
    );

    if (!bookings.length) return res.status(404).json({ success: false, message: 'Booking not found' });

    const booking = bookings[0];
    if (booking.status !== 'pending') {
      return res.status(409).json({ success: false, message: 'Booking is not in pending state' });
    }

    // Update booking: confirm + reveal exact location
    await pool.query(
      `UPDATE bookings SET status = 'confirmed', payment_id = ?, confirmed_at = NOW(),
       exact_lat = ?, exact_lng = ?, exact_address = ?
       WHERE id = ?`,
      [payment_id, booking.exact_lat, booking.exact_lng, booking.address, req.params.id]
    );

    // Mark station as occupied
    await pool.query("UPDATE chargers sET status = 'occupied' WHERE id = ?", [booking.station_id]);

    const [updated] = await pool.query('SELECT * FROM bookings WHERE id = ?', [req.params.id]);
    res.json({ success: true, data: updated[0] });
  } catch (err) {
    console.error('Confirm booking error:', err);
    res.status(500).json({ success: false, message: 'Failed to confirm booking' });
  }
});

// ── GET /bookings/:id/location ────────────────────────────────────────────────
// Explicit exact location endpoint (redundant safety check)
router.get('/:id/location', authenticate, async (req, res) => {
  try {
    const [bookings] = await pool.query(
      `SELECT b.exact_lat, b.exact_lng, b.exact_address, b.status
       FROM bookings b WHERE b.id = ? AND b.rider_id = ?`,
      [req.params.id, req.user.id]
    );

    if (!bookings.length) return res.status(404).json({ success: false, message: 'Booking not found' });

    const b = bookings[0];
    if (b.status !== 'confirmed' && b.status !== 'active') {
      return res.status(403).json({ success: false, message: 'Location not yet available. Complete payment first.' });
    }

    res.json({ success: true, data: { lat: b.exact_lat, lng: b.exact_lng, address: b.exact_address } });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Failed to fetch location' });
  }
});

// ── PATCH /bookings/:id/cancel ────────────────────────────────────────────────
router.patch('/:id/cancel', authenticate, async (req, res) => {
  const { reason } = req.body;

  try {
    const [bookings] = await pool.query(
      "SELECT * FROM bookings WHERE id = ? AND (rider_id = ? OR host_id = ?) AND status IN ('pending','confirmed')",
      [req.params.id, req.user.id, req.user.id]
    );

    if (!bookings.length) return res.status(404).json({ success: false, message: 'Booking not found or cannot be cancelled' });

    await pool.query(
      "UPDATE bookings SET status = 'cancelled', cancelled_at = NOW(), cancellation_reason = ? WHERE id = ?",
      [reason || null, req.params.id]
    );

    // Free up station
    await pool.query("UPDATE chargers sET status = 'available' WHERE id = ?", [bookings[0].station_id]);

    res.json({ success: true, message: 'Booking cancelled successfully' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Failed to cancel booking' });
  }
});

// ── PATCH /bookings/:id/complete ──────────────────────────────────────────────
router.patch('/:id/complete', authenticate, async (req, res) => {
  try {
    await pool.query(
      "UPDATE bookings SET status = 'completed', completed_at = NOW() WHERE id = ? AND host_id = ?",
      [req.params.id, req.user.id]
    );

    const [booking] = await pool.query('SELECT station_id FROM bookings WHERE id = ?', [req.params.id]);
    if (booking.length) {
      await pool.query("UPDATE chargers sET status = 'available' WHERE id = ?", [booking[0].station_id]);
    }

    res.json({ success: true, message: 'Session completed' });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Failed to complete booking' });
  }
});

module.exports = router;
