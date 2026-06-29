# Güvenlik politikası

## Desteklenen sürümler

| Sürüm | Destek |
|---|---|
| 0.1.x | ✅ |

## Güvenlik açığı bildirimi

Güvenlik açıklarını herkese açık issue olarak paylaşmayın. GitHub deposundaki **Security → Report a vulnerability** bölümünü kullanın veya depo sahibine özel kanaldan ulaşın.

Raporda etkilenen sürümü, yeniden üretme adımlarını, olası etkisini ve varsa örnek kodu belirtin.

## Bilinen güvenlik sınırı

Mevcut MVP sürümünde PIN doğrulama özeti `SharedPreferences` içinde tutulur. Üretim mağaza sürümünden önce PIN bilgisinin platform güvenli kasasına taşınması ve yavaş bir parola türetme algoritmasıyla korunması planlanmaktadır. Ayrıntılar `docs/ROADMAP.md` içindedir.
