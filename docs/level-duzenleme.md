# Level Düzenleme (Editör)

Level sahneleri (`oyun/scenes/levels/*.tscn`) **doğrudan Godot editöründe** düzenlenir. Kaynak sahnenin
kendisidir: onları yeniden üreten bir betik yok. Editörde değiştir, kaydet, commit'le.

## Sahnenin yapısı

| Düğüm | Ne işe yarar |
|---|---|
| Kök (`Level1` ...) | Level betiği. Inspector'da `bounds` (tile cinsinden sınırlar = kamera sınırları), başlık, gökyüzü renkleri |
| `Background` | Çarpışmasız arka plan tile'ları (ağaç gövdesi, kapı sütunu) |
| `Ground` | Katı zemin |
| `OneWay` | Tek yönlü (alttan geçilen) ince platformlar |
| `Deco` | Süs sprite'ları (çiçek, çalı, ağaç) |
| `Entities` | NPC'ler, eşyalar, bulmaca parçaları, tüyler, `Exit` |
| `Route` | Test botunun izlediği rota (`P00`, `P01`, ...) |
| `Spawn` | Oyuncunun başladığı yer |

Editörde level betiği oyun mantığı çalıştırmaz, sadece yardımcı çizimler yapar: beyaz çerçeve = `bounds`,
arkada gökyüzü, `Spawn` üstünde oyuncu, yeşil kesikli çizgi = rota.

## Zemin boyama (terrain)

1. `Ground` katmanını seç, alttaki **TileMap** panelinde **Terrains** sekmesine geç.
2. Terrain set 0'dan biyomu seç: **Forest**, **Mountain (snow)**, **Clouds (heaven)**.
3. **Connect** modunda boya. Köşe, kenar, iç kısım, tek sıra ve tek sütun parçaları komşulara göre
   kendiliğinden seçilir (iç kısımda arada kök/bitki varyantları çıkar).
4. Tek yönlü platformlar: `OneWay` katmanı, terrain set 1 (**... planks (one-way)**).

Silerken de terrain modunda sil ki komşu kenarlar düzelsin.

## Nesneler (Entities)

- En kolayı: aynı türden bir nesneyi seç, **Ctrl+D** ile çoğalt, taşı, Inspector'dan ayarla.
- Nesneler editörde önizleme olarak görünür (NPC'ler, eşyalar, bölgeler, rüzgar oku, kapılar...).
  Oyundaki asıl görüntüleri oyun başlayınca koddan kurulur.
- **Adlar önemli:** level betikleri nesneleri adlarıyla bulur (`ent("Well")`, `ent("Exit")`). Bir nesneyi
  yeniden adlandırırsan level betiğini de güncelle.
- Sık kullanılan ayarlar: NPC `npc_id` / `look`, eşya `item_id`, bölge `size` / `label_text`,
  rüzgar `size` / `force`, kapı `channels` / `key_id`, plaka `channel`.

## Kontrol noktaları ve kayıt

- `elements/checkpoint.gd` (fener direği) `Entities` altına konur. Oyuncu değince fener yanar, burası yeni doğma
  noktası olur ve **oyun kaydedilir** ("Checkpoint saved"). Ana menüdeki **Continue** ve duraklatma menüsündeki
  **Load Checkpoint** son kayıttan devam eder.
- Kayıt adla bağlıdır (`Checkpoint3` gibi): bir kontrol noktasını yeniden adlandırırsan o noktaya ait eski kayıtlar
  level başlangıcına döner. Yeni kontrol noktası eklemek için mevcut birini **Ctrl+D** ile çoğalt.
- Ayrıca level başında (Level 2, 3) ve Level 1'de melekle tanışınca sessiz kayıt alınır.
- Kayda giren: level, kontrol noktası, hikâye seçimleri, açık yetenekler, envanter, eğitim ipuçları, questler,
  toplanan ışık topları/eşyalar ve levelin kendi bayrakları (`_get_flags` / `_set_flags` / `_after_load`).
  Levele yeni bir bulmaca/quest bayrağı eklersen bu üçüne de ekle ki yüklenince geri gelsin.
- Hata ayıklama atlaması (aşağıya bak) ya da bir level sahnesini doğrudan çalıştırmak (editörde F6) o oturumda kayıt
  yazmaz; gerçek kayıt korunur.

## Eğitim ipuçları (alt ortadaki tuş kartı)

- `elements/hint_zone.gd` (`HintZone`) `Entities` altına konur; Inspector'dan `hint` seçilir: move, jump, wall_jump,
  slide, pound, drop, interact... Oyuncu girince o tuş ekranın alt ortasında belirir; oyuncu hareketi yapınca tik çizilip
  kaybolur ve bir daha gösterilmez. "İlk kez zıplamak gerektiği yer"in hemen öncesine koy.
- Çift zıplama, süzülme, dash, yukarı akım: tüy alınınca ipucu kendiliğinden gelir; bölge gerekmez.
- Şu an: Orman'da zıplama (ilk blok) ve konuşma (Nine'nin önü), Dağ'da duvar zıplaması (baca dibi).

## Level 1 açılışı

- Melek (`CrashSite`) gökten düşer ve yerinde bir ışık sütunu (god rays) belirir; ekran dışındayken kenarda ona bakan
  bir ok çıkar. Oyuncu meleğe 6 tile yaklaşınca kendiliğinden ona yürür ve konuşma başlar. Melekle tanışana kadar
  meleğin biraz ötesine geçilemez. (`level_1_forest.gd`: `MEET_DISTANCE`, `BARRIER_PAST`; `effects/angel_beacon.gd`.)
- Hata ayıklarken açılışı atlamak için `skip_intro()` ya da debug panelinden "Skip intro".

## Hata ayıklama (oyun içinde)

Editörden çalıştırınca açıktır (yayın sürümünde Ctrl+Shift+F1 ile açılır). `scripts/debug/debug_tools.gd`.

| Tuş | Ne yapar |
|---|---|
| F1 | Paneli aç/kapat (level atlama, ışınlanma, yetenekler, hikâye seçimleri, hız, kayıt) |
| PageDown / `]`, PageUp / `[` | Rotadaki (Route) sonraki / önceki noktaya ışınlan |
| F2 / F3 | Uçma (duvardan geçer) / ölümsüzlük |
| F4 | Tüm yetenekleri aç |
| F9 | Level'ı bitir |
| Ctrl+Shift+1/2/3, N, T | Level'a atla / level'ı bitir / test odaları |

Rota noktaları (`Route/P00`...) hızlı gezinmeyi sağlar: yeni bir alan çizince oraya birkaç nokta koy.

## Gölgelendiriciler (CC0)

- `assets/shaders/pixelated_god_rays.gdshader`: Leo Volcano, "Pixelated God Rays+" (godotshaders.com). Melek ışık sütunu.
- `assets/shaders/ui_squiggle.gdshader`: tentabrobpy, "Squigglevision"den uyarlama (godotshaders.com). Tüm arayüzler
  `Squiggle.mount()` ile bir `CanvasGroup` içine konur; Ayarlar > "Squiggly UI" ile kapatılabilir.
- Yazı tipi: Patrick Hand (SIL OFL, `assets/fonts/PatrickHand-OFL.txt`). Arayüz teması: `assets/ui/theme.tres`
  (stiller `DoodleBox`; editörde Theme Editor'dan düzenlenir).

## Tüyler (yetenekler)

- `elements/feather.gd` betikli bir `Area2D`; Inspector'da `ability` seç: double_jump, glide, dash, updraft.
- Tüyler **ana yolun üstünde** olmalı (docs/hikaye.md: yetenekler seçime bağlı değildir).
- Bir level başlarken açık olan yetenekler `scripts/abilities.gd` içindeki `AT_LEVEL_START`'ta.
  Tüyü başka bir levele taşırsan orayı da güncelle.
- Şu anki yerler: Orman sonu (çift zıplama), Dağ başı (süzülme), Dağ ortası, madenciden önce (dash),
  Bulutlar başı (yukarı akım).

## Rota (`Route`)

- `P00`, `P01`... sırayla Marker2D'ler; oyuncunun ayakta duracağı yerler. Her birinin `metadata/tech`'i
  oraya bir öncekinden nasıl gidildiğini söyler: `walk` (yürü/zıpla), `wall` (iki duvar arası tırman),
  `glide`, `pad` (zıplama yastığı), `wind`, `bridge`.
- `tests/levels_test.gd` bu noktalar arasındaki her geçişi bir botla gerçek fizikle dener ve tüy
  yeteneklerini sadece rotada tüyün yanından geçildikten sonra açar. Yolu değiştirdiysen rotayı da güncelle.

## Deneme

- Sahne açıkken **F6** (Run Current Scene): level, o noktaya kadar açılmış yeteneklerle başlar.
- Oyun içinde gizli tuşlar: Ctrl+Shift+1/2/3 (level), Ctrl+Shift+N (level'ı bitir), Ctrl+Shift+T (test odaları).
- Testler (`oyun/` klasöründen):

```
godot --headless --path . -s res://tests/levels_test.gd             (hepsi)
godot --headless --path . -s res://tests/levels_test.gd -- route    (sadece rota)
godot --headless --path . -s res://tests/features_test.gd           (açılış, ipuçları, kayıt, debug, stil)
```

Testler gerçek kayıt dosyasına dokunmaz (`user://test_savegame.json` kullanırlar).

Yeni bir `class_name` betiği eklediysen testlerden önce editörü bir kez aç (ya da `godot --headless --path . --import`).
