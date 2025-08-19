CREATE TABLE IF NOT EXISTS users (
  telegram_user_id BIGINT PRIMARY KEY,
  telegram_username TEXT,
  user_name TEXT NOT NULL,
  booking_allowed BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS rooms (
  room_id UUID PRIMARY KEY,
  room_name TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS time_slots (
  slot_id UUID PRIMARY KEY,
  room_id UUID NOT NULL REFERENCES rooms(room_id) ON DELETE CASCADE,
  dayofweek NOT NULL,
  start_hour TIMESTAMPTZ NOT NULL,
  end_hour   TIMESTAMPTZ NOT NULL,
  UNIQUE (room_id, dayofweek, start_hour, end_hour)
);

CREATE TABLE IF NOT EXISTS bookings (
  booking_id UUID PRIMARY KEY,
  slot_id UUID NOT NULL UNIQUE REFERENCES time_slots(slot_id) ON DELETE CASCADE,
  user_id BIGINT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Max 2 active bookings per user (bookings table only keeps current week).
CREATE OR REPLACE FUNCTION check_max_bookings() RETURNS trigger AS $$
DECLARE cnt INTEGER;
BEGIN
  SELECT COUNT(*) INTO cnt FROM bookings WHERE user_id = NEW.user_id;
  IF cnt >= 2 THEN
    RAISE EXCEPTION 'User % has already booked 2 slots', NEW.user_id
      USING ERRCODE = 'check_violation';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS enforce_max_bookings ON bookings;
CREATE TRIGGER enforce_max_bookings
BEFORE INSERT ON bookings
FOR EACH ROW
EXECUTE FUNCTION check_max_bookings();