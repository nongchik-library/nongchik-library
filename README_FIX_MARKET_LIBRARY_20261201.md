# แก้ไขห้องสมุดเคลื่อนที่สำหรับชาวตลาด (1 ธันวาคม 2569)

รายการแก้ไข:
1. ปรับการอนุมัติให้เรียก RPC `review_mobile_market_library` ด้วย `p_status: approved` ให้ตรงกับ SQL migration ที่ติดตั้งไว้
2. ปรับ metadata category ของไฟล์ภาพที่ส่งผ่าน `drive-upload` เป็น `other` ซึ่งเป็นค่าหมวดหมู่พื้นฐานที่ระบบคลังไฟล์ใช้อยู่ เพื่อหลีกเลี่ยง constraint `library_category_check` ที่ยังไม่อนุญาตชื่อเมนูใหม่
3. ชื่อโฟลเดอร์ Google Drive ยังคงเป็น `ห้องสมุดเคลื่อนที่ - <ชื่อตลาด>` และ field category ของข้อมูลตลาดยังแยกอยู่ในตาราง `mobile_market_libraries` ตามเดิม

หมายเหตุ:
- ไม่ต้องรัน SQL migration ใหม่ หากติดตั้ง `SQL_MOBILE_MARKET_LIBRARY_APPROVAL_PHOTOS_GPS.sql` สำเร็จแล้ว
- ZIP นี้ไม่รวม `config.json` เพื่อป้องกันการเผยแพร่ค่าตั้งค่าหรือกุญแจเชื่อมต่อ ให้คัดลอก config.json ของเดิมมาไว้ในโฟลเดอร์โปรเจกต์หลังแตกไฟล์
- ยังต้องทดสอบการบันทึกจริง, Google Drive, การอนุมัติ และหน้า public ก่อนนำขึ้น production
