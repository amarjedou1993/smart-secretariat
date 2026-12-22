-- The categories every new installation starts with. All can be edited.
insert into staff_categories (id, name_fr, name_ar, "order") values
  ('sg', 'Secrétaire général', 'الأمين العام', 0),
  ('director', 'Directeurs', 'المديرون', 1),
  ('deputy', 'Directeurs adjoints', 'المديرون المساعدون', 2),
  ('adviser', 'Conseillers', 'المستشارون', 3),
  ('mission', 'Chargés de mission', 'المكلفون بمهمة', 4);

insert into visitor_categories
  (id, name_fr, name_ar, priority, alert, sound, bypass_do_not_disturb, notify_secretariat_on_reschedule) values
  ('diplomat', 'Diplomate', 'دبلوماسي', 5, 'special', 'diplomatic', true, true),
  ('vip', 'VIP', 'شخصية مهمة', 5, 'special', 'gold', true, true),
  ('official', 'Officiel', 'رسمي', 4, 'priority', 'standard', false, false),
  ('press', 'Presse', 'صحافة', 3, 'standard', 'standard', false, false),
  ('artist', 'Artiste', 'فنان', 3, 'standard', 'standard', false, false),
  ('citizen', 'Citoyen', 'مواطن', 2, 'standard', 'standard', false, false);
