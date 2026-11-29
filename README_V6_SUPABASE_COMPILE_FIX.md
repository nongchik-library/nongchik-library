แก้ไข V6 – Supabase compile error

- แก้ GoogleDriveService ไม่เรียก SupabaseClient.supabaseKey ซึ่งไม่มีใน supabase_flutter รุ่นที่โครงการใช้อยู่
- ใช้ SUPABASE_PUBLISHABLE_KEY จาก --dart-define สำหรับ apikey และใช้ access token ของ session เมื่อผู้ใช้เข้าสู่ระบบ
- ไม่เปลี่ยน Supabase URL, database schema, Edge Functions หรือ Google Drive upload flow

คำสั่งทดสอบ:
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_EXISTING_PUBLISHABLE_KEY
