# Spoken alerts: recording script

Each alert below is said by a real person, once in Arabic and once in French.
The app plays the urgent chime, then the clip twice (meeting reminder: once).
A missing clip is never replaced by a synthetic voice: the chime plays alone.

| File | Français | العربية | When |
|---|---|---|---|
| visitor_diplomat | Visiteur diplomate. | زائر دبلوماسي. | A diplomat arrives (head of the office) |
| visitor_vip | Personnalité de marque. | شخصية مرموقة. | A VIP arrives (head of the office) |
| visitor_special | Visiteur prioritaire. | زائر ذو أولوية. | Any other category set to "special" |
| summon | Monsieur le Ministre vous appelle. | معالي الوزير يطلبك. | The minister's office summons someone |
| summon_sg | Le Secrétaire général vous appelle. | الأمين العام يطلبك. | The SG's office summons someone |
| folder_very_urgent | Parapheur très urgent à signer. | ملف عاجل جدًا للتوقيع. | Very urgent folder logged (head of the office) |
| meeting_request_urgent | Demande de réunion urgente. | طلب اجتماع عاجل. | Urgent meeting request (head of the office) |
| meeting_soon | Votre réunion commence bientôt. | الاجتماع سيبدأ بعد قليل. | Reminder before a meeting |

Clips go in `assets/voice/fr/<file>.m4a` and `assets/voice/ar/<file>.m4a`.
Raw recordings are cleaned with `tool/sound/process_voice.sh` (trim, light
denoise, loudness -16 LUFS, AAC).
