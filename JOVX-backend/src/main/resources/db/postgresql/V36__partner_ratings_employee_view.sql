-- Owner decision 2026-12-04, confirmed 2026-12-09: a partner's delegated employees may read the partner's ratings
-- (the same read-only view as the owner's GET /api/v1/partner/ratings). The owner grants it per employee; it is not
-- granted to any role automatically. Additive only: code deployed before this migration never checks the key.
INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (48,'partner.ratings.view','عرض تقييمات الشريك',
  'اطلاع الموظف على تقييمات الأعضاء لشريكه (الملخص والقائمة) للقراءة فقط.','PARTNER',TRUE);
