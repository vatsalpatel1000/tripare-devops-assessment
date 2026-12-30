CREATE TABLE hotel_bookings (
 id UUID PRIMARY KEY, org_id UUID NOT NULL, hotel_id VARCHAR(100) NOT NULL,
 city VARCHAR(100) NOT NULL, checkin_date DATE NOT NULL, checkout_date DATE NOT NULL,
 amount NUMERIC(12,2) NOT NULL CHECK (amount >= 0), status VARCHAR(50) NOT NULL,
 created_at TIMESTAMPTZ NOT NULL, CHECK (checkout_date > checkin_date)
);
CREATE TABLE booking_events (
 id BIGSERIAL PRIMARY KEY, booking_id UUID NOT NULL REFERENCES hotel_bookings(id),
 event_type VARCHAR(100) NOT NULL, payload JSONB, created_at TIMESTAMPTZ NOT NULL
);
CREATE INDEX bookings_city_created_idx ON hotel_bookings(city, created_at) INCLUDE (org_id, status, amount);
CREATE INDEX booking_events_booking_idx ON booking_events(booking_id);
