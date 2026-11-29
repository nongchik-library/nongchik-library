# Nongchik Library V144 – Beautiful All Menus UI

ปรับ UI หน้า “รายการข้อมูล” และหน้า “เพิ่ม/แก้ไขข้อมูล” ให้เป็นธีมเดียวกันครบทั้ง 8 เมนู โดยเน้น Gradient, Card, สีประจำหมวด, Search/Filter, Empty State และปุ่มที่ชัดเจน

## เมนูที่ครอบคลุม
- แหล่งเรียนรู้
- ภูมิปัญญาท้องถิ่น
- ปราชญ์ชาวบ้าน
- บ้านหนังสือชุมชน
- ศกร.ระดับตำบล
- แหล่งท่องเที่ยวในตำบล
- อาหาร/ขนมโบราณในชุมชน
- มุมหนังสือหมู่บ้าน

## หลักการ
- ปรับเฉพาะ UI/UX ของ `lib/pages/data_list_page.dart` และ `lib/pages/data_form_page.dart`
- ไม่เปลี่ยนตาราง Supabase, Google Drive, สิทธิ์, Login, Dashboard หรือระบบรายงาน
- ใช้สี Gradient แตกต่างเล็กน้อยตามแต่ละหมวด แต่ยังคง Design System เดียวกัน
