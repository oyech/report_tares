# report_tares

## Setup Supabase

Koneksi default sudah mengarah ke project Supabase aplikasi. Jalankan migration
`supabase/migrations/001_create_daily_reports.sql`, lalu
`supabase/migrations/002_add_users_and_area_security.sql`, dan terakhir
`supabase/migrations/003_rename_daily_reports_to_report_eng.sql` melalui SQL
Editor. Migration ketiga menjaga kompatibilitas jika tabel lama sudah terlanjur
dibuat.

Di **Authentication > Providers > Email**, nonaktifkan **Confirm email**. Aplikasi
menggunakan nama pengguna sebagai kredensial login internal dan tidak meminta
alamat email pengguna. Secara internal nama pengguna dipetakan ke alamat pada
domain `report-tares.app` agar lolos validasi format email Supabase.

Setiap pengguna memiliki `display_name` dan `area_kerja`. Row Level Security pada
`report_eng` memastikan pengguna hanya dapat membaca dan mengubah laporan
dengan area kerja yang sama. Password ditangani oleh Supabase Auth dan tidak
disimpan di tabel aplikasi.

Jalankan juga `supabase/migrations/004_remove_title_from_report_eng.sql` untuk
menghapus kolom `title`. Identitas laporan pada aplikasi otomatis menggunakan
`area_kerja` milik pengguna aktif.

Jalankan `supabase/migrations/005_profile_area_and_pic_access.sql` agar pengguna
dapat mengganti area kerja sendiri dan nama user terdaftar pada area yang sama
tersedia otomatis sebagai pilihan PIC.

Jalankan `supabase/migrations/006_add_admin_and_spv_roles.sql` untuk menambahkan
role `admin` dan `spv`. Keduanya dapat melihat semua laporan; admin dapat
mengelola semua laporan, sedangkan SPV tetap hanya dapat mengubah laporan dari
area kerjanya sendiri. Role ditetapkan lewat SQL/Dashboard, bukan oleh user.

Jalankan `supabase/migrations/008_add_all_area_for_elevated_roles.sql` agar opsi
`All Area` dapat dipilih khusus oleh admin dan SPV.

Jalankan `supabase/migrations/010_keep_report_operational_area.sql` agar
`All Area` hanya menjadi cakupan akun dan tidak pernah tersimpan sebagai area
sebuah laporan.

Untuk menegaskan akses admin melihat, mengedit, dan menghapus seluruh laporan
termasuk Shift, jalankan `supabase/migrations/013_admin_all_report_access.sql`
di Supabase SQL Editor setelah migration 006. Akun harus memiliki
`profiles.role = 'admin'`; pilihan area `All Area` saja tidak memberikan role
admin. Versi aplikasi terbaru memakai UPDATE saat mengedit agar laporan milik
pengguna lain dapat disimpan tanpa melewati pemeriksaan kepemilikan INSERT.

Jalankan `supabase/migrations/014_add_supervisor_area.sql` setelah migration
010 untuk menambahkan area `Supervisor`. Migrasi mengatur area profil akun SPV
yang sudah ada ke `Supervisor`, sehingga laporan baru memakai area tersebut.
SPV tetap dapat melihat semua area dan menambah pekerjaan pada laporan
Supervisor miliknya. Admin dan SPV dapat memilih Supervisor pada formulir
laporan dan profil setelah aplikasi diperbarui.

## ImageKit upload

Upload saat ini ditandatangani langsung oleh aplikasi menggunakan konfigurasi
ImageKit. Untuk deployment dengan keamanan lebih tinggi, pindahkan private key
ke `supabase/functions/imagekit-auth` dan gunakan Edge Function tersebut.

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
