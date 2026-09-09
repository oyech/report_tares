-- One-time password reset requested for the Baban Subandi account.
-- The value below is a bcrypt hash; the plain-text password is not stored.
update auth.users
set encrypted_password = '$2a$10$xIzpH0WN4di8Za7X55kFuuYssYLbmaojBK3QD42GpEXvjpbbNqr3u',
    updated_at = now()
where lower(email) = 'baban.subandi@report-tares.app';
