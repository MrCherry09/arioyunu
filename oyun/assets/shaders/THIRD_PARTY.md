# Üçüncü taraf shader'lar / Third-party shaders

Kod, godotshaders.com sayfalarındaki lisans notuna göre kullanılmıştır. Dosyaların başında kaynak ve yazar yazılıdır.

| Dosya | Ne işe yarar | Yazar | Lisans | Kaynak |
|---|---|---|---|---|
| `fx_motion_smear.gdshader` | Dash / yere çakılma / kaymada oyuncunun arkasında iz bırakan "smear" kareleri (tek değişiklik: yerleşik `TEXTURE` bir fonksiyona geçirilmiyor, headless derleyici izin vermiyordu) | DimensionAlmios | MIT | https://godotshaders.com/shader/motion-smear-for-fast-sprites/ |
| `fx_light_pillar.gdshader` | Yukarı akım ışık sütunu, tüy alınınca ışık patlaması | Pixel Dreamer Studio | MIT | https://godotshaders.com/shader/level-up-heal-light-pillar-2d-procedural-one-shot-or-always-on/ |
| `fx_pixel_dissolve.gdshader` | Dash artıcı görüntülerinin piksel piksel sönmesi (tek değişiklik: `COLOR` üzerinden modulate'i dikkate alır) | Markolainen | CC0 | https://godotshaders.com/shader/pixel-perfect-dissolving/ |
| `pixelated_god_rays.gdshader` | Düşen meleğin ışık huzmesi | Leo Volcano | CC0 | https://godotshaders.com/shader/pixelated-god-rays-2/ |
| `ui_squiggle.gdshader` | Arayüzün hafif titremesi (ekran uzayına uyarlandı) | tentabrobpy ("Squigglevision") | CC0 | https://godotshaders.com/shader/squigglevision/ |

`fx_ring.gdshader`, `fx_wind.gdshader` ve `art_fade_top.gdshader` bu projeye özgü, kendi yazdığımız shader'lardır.

## MIT lisansı metni

Copyright (c) DimensionAlmios (fx_motion_smear) and Pixel Dreamer Studio (fx_light_pillar)

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and
associated documentation files (the "Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial
portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT
LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN
NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
