CREATE SEQUENCE IF NOT EXISTS seat_seq START WITH 1 INCREMENT BY 50;

CREATE TABLE IF NOT EXISTS events (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    description VARCHAR(1000),
    location VARCHAR(255) NOT NULL,
    event_date TIMESTAMP NOT NULL,
    total_seats INTEGER NOT NULL CHECK (total_seats > 0),
    version BIGINT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL
);

CREATE TABLE IF NOT EXISTS seat_holds (
    id BIGSERIAL PRIMARY KEY,
    hold_id UUID NOT NULL UNIQUE,
    event_id BIGINT NOT NULL REFERENCES events(id),
    user_id VARCHAR(255) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    active_hold_key VARCHAR(255),
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP NOT NULL,
    CONSTRAINT uq_active_hold_per_user_event UNIQUE (event_id, active_hold_key)
);

CREATE TABLE IF NOT EXISTS bookings (
    id BIGSERIAL PRIMARY KEY,
    booking_reference UUID NOT NULL UNIQUE,
    event_id BIGINT NOT NULL REFERENCES events(id),
    user_id VARCHAR(255) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'CONFIRMED',
    hold_id BIGINT REFERENCES seat_holds(id),
    created_at TIMESTAMP NOT NULL,
    canceled_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS seats (
    id BIGINT PRIMARY KEY,
    event_id BIGINT NOT NULL REFERENCES events(id),
    seat_number VARCHAR(10) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'AVAILABLE',
    hold_id BIGINT REFERENCES seat_holds(id),
    booking_id BIGINT REFERENCES bookings(id),
    updated_at TIMESTAMP,
    CONSTRAINT uq_event_seat UNIQUE (event_id, seat_number)
);

CREATE INDEX IF NOT EXISTS idx_seat_event_status ON seats(event_id, status);
CREATE INDEX IF NOT EXISTS idx_seat_hold ON seats(hold_id);
CREATE INDEX IF NOT EXISTS idx_seat_booking ON seats(booking_id);
CREATE INDEX IF NOT EXISTS idx_hold_event_status ON seat_holds(event_id, status);
CREATE INDEX IF NOT EXISTS idx_hold_expires ON seat_holds(expires_at, status);
CREATE INDEX IF NOT EXISTS idx_booking_event_status ON bookings(event_id, status);
