INSERT INTO hotel_bookings
SELECT md5('booking-'||n)::uuid, md5('org-'||(n%5))::uuid,
 'hotel-'||(n%20), (ARRAY['delhi','jaipur','mumbai','bengaluru'])[1+n%4],
 CURRENT_DATE+n%30, CURRENT_DATE+n%30+2, 1000+n*3,
 (ARRAY['confirmed','pending','cancelled'])[1+n%3], now() - (n%60)*interval '1 day'
FROM generate_series(1,1000) n;
INSERT INTO booking_events(booking_id,event_type,payload,created_at)
SELECT id,'created',jsonb_build_object('source','seed'),created_at FROM hotel_bookings WHERE id IN (SELECT id FROM hotel_bookings ORDER BY id LIMIT 200);
ANALYZE hotel_bookings;
