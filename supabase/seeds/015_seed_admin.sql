DO $$
DECLARE
  new_admin_id uuid := gen_random_uuid();
BEGIN
  -- 1. Buat akun di auth.users Supabase dengan password 'admin123'
  INSERT INTO auth.users (
    instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, 
    recovery_sent_at, last_sign_in_at, raw_app_meta_data, raw_user_meta_data, 
    created_at, updated_at, confirmation_token, email_change, email_change_token_new, recovery_token
  ) VALUES (
    '00000000-0000-0000-0000-000000000000', 
    new_admin_id, 
    'authenticated', 
    'authenticated', 
    'admin@bapenda.go.id', 
    crypt('admin123', gen_salt('bf')), -- Kata sandinya adalah: admin123
    now(), now(), now(), 
    '{"provider":"email","providers":["email"]}', 
    '{"full_name":"Ahmad Fauzi"}', 
    now(), now(), '', '', '', ''
  );

  -- 2. Masukkan ke tabel public.users dan tetapkan role sebagai super_admin
  INSERT INTO public.users (
    id, auth_id, email, nama_lengkap, nik, role
  ) VALUES (
    new_admin_id, 
    new_admin_id, 
    'admin@bapenda.go.id', 
    'Ahmad Fauzi', 
    '198503142010011', 
    'super_admin'
  );
END $$;
