# Nongchik Library V151 – เพิ่มครูและกำหนดสิทธิ์

เวอร์ชันนี้แก้เฉพาะระบบ **จัดการผู้ใช้งานและสิทธิ์** จาก V150

## สิ่งที่เพิ่ม
- เพิ่มคุณครูได้จากปุ่ม “เพิ่มคุณครู”
- เลือกสิทธิ์ขณะสร้างบัญชีได้ 2 ระดับ
  - คุณครู / Teacher
  - ผู้ดูแลระบบ / Admin
- สำหรับ Teacher ต้องกำหนด “ตำบลที่รับผิดชอบ”
- สำหรับ Admin ไม่บังคับตำบล
- บัญชีใหม่เปิดใช้งานทันทีและยืนยันอีเมลให้อัตโนมัติ
- จำกัดการสร้างบัญชีไว้เฉพาะ Admin
- สิทธิ์ของ Teacher ยังคงจำกัดตามตำบลที่รับผิดชอบผ่าน RLS เดิม
- ไม่เปลี่ยนหน้าเมนูอื่น ไม่เปลี่ยน Google Drive และไม่เปลี่ยนข้อมูลเดิม

## สำคัญ: ต้อง Deploy Edge Function ใหม่
การสร้างผู้ใช้งาน Authentication ต้องทำผ่าน Supabase Edge Function เพราะ Flutter ห้ามเก็บ Service Role Key ไว้ในแอป

เปิด Terminal ที่โฟลเดอร์ `nong144` แล้วรัน:

```powershell
npx supabase login
npx supabase functions deploy create-teacher --project-ref ddldegnsupfeqfzbjjcr --no-verify-jwt
```

จากนั้นรันแอป:

```powershell
flutter pub get
flutter run -d chrome
```

> Function มีการตรวจสอบ Authorization token และตรวจสอบว่า profile ของผู้เรียกเป็น Admin และเปิดใช้งานอยู่ทุกครั้ง

## ถ้าเพิ่มครูไม่ได้
ให้ตรวจสอบใน Supabase Dashboard ว่า Edge Function ชื่อ `create-teacher` ถูก Deploy แล้ว และไม่มี Error ใน Logs ของ Function

ไม่ต้องนำ `SUPABASE_SERVICE_ROLE_KEY` มาใส่ใน Flutter หรือส่งให้ผู้อื่น
