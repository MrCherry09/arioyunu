# Fallen Light — Hikâye Senaryosu

> Masalsı bir 2D platformer + bulmaca. Sürgün edilmiş bir melek ve onun "yardımcısı" olan sıradan biri.
> **[KARAR]** ile işaretli yerler henüz kesinleşmedi. İsimler geçicidir.

---

## 1. Özet

Bir gece gökyüzünden bir ışık düşer. Oyuncu düştüğü yerde kanatları yolunmuş bir melek bulur.
Melek "yolunu kaybettiğini" söyler ve cennete dönmek için yardım ister.

**Gerçek:** Melek bir günah işlediği için cennetten **atılmıştır**. Cennetin Kapısı günahkâr birine açılmaz,
ama **temiz kalpli bir ölümlünün** yanında gelen herkesi içeri alır. Melek oyuncuyu bir anahtar gibi
kullanmaktadır ve bunu ona söylemez.

Yol boyunca oyuncu bazı insanlara yardım edip etmemeyi seçer. Bu seçimler hem Kapı'nın oyuncunun
kalbini nasıl göreceğini hem de meleğin kalbini değiştirir.

| Yardım | Son | Ne olur |
|---|---|---|
| 3 / 3 | **İyi son: "Kanatlar"** | Melek, iyiliğin değerini oyuncuyu izleyerek öğrenir, itiraf eder ve affedilir. |
| 1–2 / 3 | **Orta son: "İhanet"** | Kapı aralanır; melek gerçeği açıklar ve oyuncuyu geride bırakmaya çalışır. Küçük boss savaşı. |
| 0 / 3 | **Kötü son: "Düşüş"** | Kapı ikisini de reddeder. Melek ve oyuncu birlikte cehenneme atılır. |

---

## 2. Karakterler

### Oyuncu — "Yolcu"
- Rastgele, sıradan biri. Adı, yaşı, mesleği **[KARAR]**.
- Konuşmaz. Diyaloglarda sadece seçim yapar (sessiz kahraman), masalsı tona uyar.

### Melek — "Aurel" (geçici isim)
- Oyuncuyla birlikte yürür (takipçi). Uçamaz; kanatları yolunmuştur.
- Zarif, kendini beğenmiş, ince alaycı. Başta insanları küçümser.
- **Günahı:** Göğün en parlak yıldızını kendine almak istedi; ışığı herkesle paylaşmak yerine sakladı.
  (Kibir ve açgözlülük; masal diline uygun.) **[KARAR]** Başka bir günah da seçilebilir.
- **Gizli plan:** Kapı'ya temiz kalpli bir ölümlüyle varmak. Bu yüzden oyuncunun iyi biri olmasını
  ister, ama yardım edilen insanlar onu yavaşlattığı için önce yardıma karşı çıkar. Bu çelişki
  hikâyenin kalbidir.
- **Değişim:** Oyuncu yardım ettikçe meleğin sözleri yumuşar (aşağıda her sahnede
  "Melek tepkisi" olarak yazıldı).

### Tüyler ve yetenekler
Meleğin yolunan tüyleri dünyaya dağılmıştır. Tüy toplandıkça melek oyuncuya güç "ödünç verir".

> **Kural: Yetenekler asla seçime bağlı değildir.** Yetenek tüyleri ana yolun üstündedir ve
> herkes alır. NPC'lere yardım etmek tamamen isteğe bağlıdır. Yardım etmeyen oyuncu hiçbir
> yeteneği, yolu ya da bulmacayı kaçırmaz; sadece hikâye ve son değişir.

| Bölüm | Açılan yetenek | Melek ne der |
|---|---|---|
| 1 (sonunda) | Çift zıplama | "Bir tüyüm bir sıçrayışa yeter. Kullan, ama geri isterim." |
| 2 (başında) | Süzülme | "Rüzgar eskiden beni taşırdı. Şimdi seni taşısın." |
| 2 (sonunda) | Dash | "Hızlı ol. Beklemekten nefret ederim." |
| 3 | Yukarı akımda yükselme | "Cennet yakın. Kokusunu alıyor musun?" |

**[KARAR]** Hangi yeteneğin nerede açılacağı seviye tasarımına göre değişebilir.

---

## 3. Prolog — "Düşen Işık"

**Yer:** Gece, köyün dışındaki tarla. Gökyüzünde yıldızlar.

**SAHNE 0.1 — Düşüş** *(ara sahne, oyuncu kontrolü yok)*
- Gökyüzünden bir ışık kayar. Ses yok, sadece uzaktan bir uğultu.
- Işık tarlaya çakılır. Tüyler havaya saçılır ve rüzgarla her yöne dağılır.

**SAHNE 0.2 — Karşılaşma** *(kontrol oyuncuda; çukura yürüyünce tetiklenir)*

> **MELEK:** ...Bir ölümlü. Elbette. Gökyüzü bana bir de bunu mu layık gördü?
>
> **MELEK:** Ne bakıyorsun? Hiç melek görmedin mi? Pekâlâ, görmemişsindir.
>
> **MELEK:** Dinle. Yolumu kaybettim. Bir... *rüzgar* beni savurdu. Evime dönmem gerek.
>
> **MELEK:** Masallarınızda dağın tepesinde göğe çıkan bir merdiven yok mu? Beni oraya götür.
>
> **MELEK:** Karşılığında? Hmm. Cennetin kapısında senin için iyi bir söz söylerim. Az şey değil.

- Melek oyuncunun yanına geçer ve takip etmeye başlar.
- **Not:** "Bir rüzgar savurdu" yalandır. Tekrar oynayan oyuncu bu cümleyi farklı okuyacak.

---

## 4. Bölüm 1 — Yeryüzü (Köy ve Orman)

**Atmosfer:** Sabah, sıcak renkler, tahta evler, çiçekli tarlalar.
**Mekanikler:** Yürüme, zıplama, kutu itme, basınç plakası, şalter. (Öğretici bölüm.)

### SAHNE 1.1 — Masalcı Nine *(hikâye NPC'si, seçim yok)*

> **NİNE:** Vay, vay... Yanındaki kim, evladım? Saçları sabah gibi parlıyor.
>
> **MELEK:** *(fısıldayarak)* Konuşma. Yaşlılar fazla şey görür.
>
> **NİNE:** Dağa mı gidiyorsunuz? Göğe Merdiven'e?
> Benim ninem derdi ki: "Kapı yıldızlara değil, kalplere bakar.
> Temiz bir kalp gelirse, yanındakini de içeri alır."
>
> **MELEK:** *(kısa bir sessizlik)* ...Masal işte. Yürü.

- **Amaç:** Kapı kuralını oyuncuya erkenden öğretmek. Sonradan dönüp bakınca meleğin planı anlaşılır.

### SAHNE 1.2 — Kuyudaki Çocuk *(SEÇİM 1)*

**Yer:** Orman kıyısında eski bir kuyu. Bir çocuk aşağıdan sesleniyor.

> **ÇOCUK:** *(kuyunun dibinden)* Yardım edin! Kuzumu kovalarken düştüm! İp... yukarıda bir ip vardı!
>
> **MELEK:** Bir çocuk ve bir kuyu. Çok dokunaklı. Vaktimiz yok, ışık sönmeden dağa varmalıyız.

**Seçim:**
- **[Yardım et]** → Yakındaki ağacın dalında asılı ipi al (kısa bir platform yolu), kuyunun yanında etkileşim.
  - **QTE — "İpi Çek":** Ekranda gidip gelen bir işaret ve yeşil bölge var. İşaret yeşil bölgedeyken etkileşim tuşuna bas.
    Her doğru basış çocuğu biraz yukarı çeker. 3 doğru basış yeterli. Iskalarsan ip biraz kayar, başarısız olunmaz.
  > **ÇOCUK:** Teşekkür ederim! Al, bunu sana yaptım! *(elle örülmüş küçük bir papatya tacı verir)*
  >
  > **MELEK tepkisi:** Bir çiçek. Ne işe yarar ki? *(tacı kendi başına takar, fark ettirmeden)*
  - **Ödül mekanik değildir:** Papatya tacı meleğin başında oyun boyunca görünür (küçük görsel iz).
- **[Geç git]** → Kuyunun yanından uzaklaşınca seçim kesinleşir.
  > **MELEK tepkisi:** Akıllıca. Birisi onu bulur. Hep biri bulur, değil mi?
  - **Ne kaybedilir:** Mekanik olarak hiçbir şey. Yol, bulmacalar ve yetenekler aynen devam eder.
  - **Ne olur:** Çocuğun sesi oyuncu uzaklaştıkça kısılır. Sonraki bölümlerde iz bırakır
    (bkz. "Yardım Etmemenin İzleri").

### SAHNE 1.3 — Orman Çıkışı *(bölüm sonu)*
- Bölüm, yetenek tüyünün alındığı küçük bir bulmacayla biter (kutu, plaka, kapı). Çift zıplama açılır.

> **MELEK:** Bir tüyüm bir sıçrayışa yeter. Kullan, ama geri isterim.

---

## 5. Bölüm 2 — Dağ

**Atmosfer:** Öğleden akşama; soğuk maviler, kar, rüzgar sesleri.
**Mekanikler:** Duvar zıplaması, buz zemin, çöken platform, rüzgar, süzülme.

### SAHNE 2.1 — Keşiş *(hikâye NPC'si, seçim yok)*

**Yer:** Yarı yolda, bir mağaradaki küçük sunak.

> **KEŞİŞ:** Gökten düşenleri tanırım. Her biri düştüğünü söyler.
> Ama bazıları düşmez, *itilir*.
>
> **MELEK:** Yaşlı adam, boş laflarını rüzgara sakla.
>
> **KEŞİŞ:** *(oyuncuya)* Yolcu. Bir anahtar, kapıyı kimin için açtığını bilmez. Sen bil.

- **Amaç:** Meleğin yalanı hakkında ilk açık ipucu. Melek bu sahneden sonra birkaç satır boyunca sessizleşir.

### SAHNE 2.2 — Donan Dağcı *(SEÇİM 2)*

**Yer:** Kar fırtınası; bir kaya çıkıntısının altında titreyen bir dağcı.

> **DAĞCI:** Ateşim söndü... odunlarım... rüzgar hepsini aşağı savurdu...
>
> **MELEK:** Ona bakma. Dağ, zayıfları böyle seçer. Tırmanmaya devam et.
> *(Eğer Seçim 1'de yardım edildiyse bunun yerine:)*
> **MELEK:** ...Yine mi? *(iç çeker)* Peki, ama çabuk ol.

**Seçim:**
- **[Yardım et]** → Az aşağıdaki kayalıklarda dağılmış 3 odun var. Topla (her biri kısa bir platform parçası), ateşin yanında etkileşim.
  > **DAĞCI:** Sıcak... Teşekkürler, yabancı. Bu tepeye çıkanlar genelde arkalarına bakmaz.
  > Al, bu fenerim. Yukarısı karanlık. *(fener, bölümün geri kalanında meleğin elinde süs olarak yanar)*
  >
  > **MELEK tepkisi:** *(ateşe bakarak, alçak sesle)* Ateş paylaşınca azalmıyor. Tuhaf.
- **[Geç git]**
  > **MELEK tepkisi:** Doğru olanı yaptın. Herkes kendi ateşini yakar.
  - **Ne kaybedilir:** Mekanik olarak hiçbir şey. Fener sadece görseldir; yol zaten aydınlıktır.

### SAHNE 2.3 — Zirve, Göğe Merdiven
- Zirvede bulutlara uzanan ışıktan basamaklar. Dash yeteneği açılır.

> **MELEK:** İşte. Merdiven. *(gülümser)* Biraz daha, ölümlü. Biraz daha ve her şey eskisi gibi olacak.
> *(En az 1 yardım yapıldıysa ek satır:)*
> **MELEK:** ...Gerçi "eskisi gibi" ne demek, artık emin değilim.

---

## 6. Bölüm 3 — Cennet (Bulutlar)

**Atmosfer:** Altın ışık, yumuşak pastel bulutlar, uzaktan çan sesleri. Masalın en "masalsı" yeri.
**Mekanikler:** Yukarı akım, süzülme, hareketli bulut platformları, portallar.

### SAHNE 3.1 — Bulut Bekçisi Kuş *(hikâye NPC'si, seçim yok)*

> **KUŞ:** Cik! Bu bulutlara son çıkan melek yalnızdı. Şimdi yanında biri var. Cik!
> Kapı sayar, bilir misin? Kim yardım etti, kim geçip gitti. Cik!
>
> **MELEK:** *(kuşu kovalar)* Hadi, uç git.

- **Amaç:** Oyuncuya seçimlerin sayıldığını açıkça söylemek, ama sonucu söylememek.

### SAHNE 3.2 — Kayıp Ruh *(SEÇİM 3)*

**Yer:** Bulutların arasında soluk, titrek bir ışık. Kendi başına yükselemiyor.

> **RUH:** Yolu unuttum... Hep aşağı çekiliyorum... Biri yanımda olsa...
>
> **MELEK:** Bir ruh. Kendi yolunu bulsun. Kapı'ya bir yük götürmeyelim.

**Seçim:**
- **[Yardım et]** → Ruh, melek gibi seni takip etmeye başlar. Yol aynı; sadece yalnız değilsin.
  Ruhun yanında olduğu bulut platformları parlar (görsel ödül). Kapı'ya vardığında ruh içeri süzülür.
  > **RUH:** Işık... sonunda. Seni hatırlayacağım.
  >
  > **MELEK tepkisi:** *(uzun bir sessizlik)* Ben de bir zamanlar böyle mi parlardım?
- **[Geç git]**
  > **MELEK tepkisi:** Bir ruh daha, bir ruh eksik. Cennet kalabalık zaten.
  - **Ne kaybedilir:** Mekanik olarak hiçbir şey. Parlayan bulutlar sadece görsel bir ödüldür.

---

## 7. Final — Cennetin Kapısı

**Yer:** Bulutların tepesinde dev, altın bir kapı. Önünde zırhlı, yüzü görünmeyen **KAPI BEKÇİSİ**.

> **KAPI BEKÇİSİ:** Aurel. Sürgün. Geri döndün.
>
> **YOLCU** *(ilk kez şaşkın bir ifade)*
>
> **KAPI BEKÇİSİ:** Ve yanında bir ölümlü. Akıllıca. Kapı, temiz bir kalbin yanında geleni geri çevirmez.
> Bakalım ölümlünün kalbi ne kadar temiz.

Kapı, oyuncunun yaptığı yardım sayısına göre parlar. Buradan sonra son ayrılır.

---

## 8. Sonlar

### İYİ SON — "Kanatlar" (3 / 3 yardım)

- Kapı tamamen açılır, içeriden sıcak bir ışık dolar.
- Yardım edilen çocuk, dağcı ve ruh kapının önünde belirir *(çocuk ve dağcı hayal/anı olarak)*.

> **MELEK:** Bekçi... Kapıdan girmeden önce bir şey söylemeliyim.
>
> **MELEK:** *(oyuncuya dönerek)* Sana yalan söyledim. Düşmedim. Atıldım.
> Göğün ışığını kendime sakladım. Ve seni bir anahtar gibi kullandım.
>
> **MELEK:** Ama sen... her seferinde durdun. Kimse seni izlemiyorken bile.
> Işığı paylaşınca azalmıyormuş. Bunu bir ölümlüden öğrendim.
>
> **KAPI BEKÇİSİ:** Pişmanlık, kapının en eski anahtarıdır. Gir, Aurel.

- Meleğin kanatları geri gelir. Melek, oyuncunun da kanatlanmasını sağlar *(veya oyuncuyu evine uçurur, **[KARAR]**)*.
- **Son görüntü:** Gece, köyün üstünde iki ışık yan yana uçuyor.

### ORTA SON — "İhanet" (1–2 / 3 yardım)

- Kapı yalnızca **aralanır**. Tek kişilik bir ışık yolu açılır.

> **KAPI BEKÇİSİ:** Kalbin... yarı yarıya temiz. Kapı yalnızca birine açılacak.
>
> **MELEK:** *(gülerek)* Yarı yarıya. Bu da yeter.
>
> **MELEK:** Bir şey söyleyeyim mi, ölümlü? Ben düşmedim. Atıldım.
> Sen de bir yolcu değildin; bir anahtardın. Ve anahtarın işi bitti.
>
> **MELEK:** O kapıdan ben gireceğim.

**BOSS SAVAŞI — "Sürgün Melek"** *(küçük, tek aşamalı veya iki aşamalı)*
- **Arena:** Kapının önündeki geniş bulut platformu, kenarlarda birkaç yükseltilmiş bulut.
- **Meleğin saldırıları** (oyuncuya ödünç verdiği güçleri geri alır, aynılarını kullanır):
  - **Tüy yağmuru:** Gökten sırayla düşen tüyler; gölgeleri önceden yere düşer.
  - **Dash saldırısı:** Bir kenardan diğerine hızla atılır; zıplayarak üstünden geçilir.
  - **Süzülme:** Havada süzülür, sonra yere çakılır; çakıldığı yerde kısa bir şok dalgası.
- **Hasar verme:** Melek yere çakıldıktan sonra 1–2 saniye sersemler. Üstüne zıpla (düşmanlardaki ezme mekaniği). 3 isabet.
- **Ödünç yetenekler:** Savaş başında melek tüylerini geri alır; oyuncu çift zıplama/dash olmadan savaşır.
  **[KARAR]** Bu zor gelirse bazı yetenekler kalabilir.

> **MELEK** *(yenilince, dizlerinin üstünde)*: Bir ölümlüye mi yenildim... Hayır. Bir ölümlüyü *küçümsediğim* için yenildim.
>
> **KAPI BEKÇİSİ:** Aurel. Bu kez kendi seçiminle düşüyorsun.

- Melek bulutların arasından aşağı düşer, oyunun açılışındaki düşüşün aynısı.
- Kapı kapanır. Oyuncu, ışıktan merdivenden yeryüzüne yürür.
- **Son görüntü:** Köy, sabah. Yerde tek bir tüy.

### KÖTÜ SON — "Düşüş" (0 / 3 yardım)

- Kapı hiç parlamaz. Bulutlar kararır.

> **KAPI BEKÇİSİ:** Hiç durmadın. Hiç kimse için.
>
> **MELEK:** Hayır, hayır... Bu ölümlünün kalbi temiz olmalıydı! Ben... ben yanlış birini mi seçtim?
>
> **KAPI BEKÇİSİ:** Sen yanlış birini seçmedin, Aurel. Kendine benzeyen birini seçtin.
>
> **KAPI BEKÇİSİ:** Işığı paylaşmayanlar, ışığın olmadığı yere.

- Bulutlar açılır; melek ve oyuncu birlikte aşağı düşer. Gökyüzü kızıla, sonra karanlığa döner.
- **Cehennem (kısa sahne):** Kor, kül, uzaktan zincir sesleri.

> **MELEK:** *(karanlıkta, son kez)* Belki... baştan başlasaydık.

- Ekran kararır. Oyun, **prologun en başına döner** *(gökyüzünden düşen ışık sahnesi)*.
- **[KARAR]** Tekrar başlayınca küçük bir fark olsun mu? Örneğin melek ilk cümlesinde
  "...Yine mi sen?" desin. Oyuncunun "bu sefer farklı yap" diye ikinci bir şans hissetmesini sağlar.

---

## 9. Yardım Etmemenin İzleri

Yardım etmemek oyunu zorlaştırmaz ve hiçbir şeyi kilitlemez. Ama dünya bunu hatırlar.
Bunlar küçük, cezalandırmayan, masalsı izlerdir:

| Yardım edilmeyen | Sonraki iz |
|---|---|
| **Kuyudaki çocuk** | Dağın eteğinde bir köylü geçerken söyler: "Duydun mu? Kuyuya düşen çocuğu sabaha kadar aramışlar." Melek bir şey demez. Final sahnesinde kapının önünde çocuğun yeri boştur. |
| **Donan dağcı** | Zirveye çıkarken dağcının sönmüş ateşinin yanından geçilir; kayada bırakılmış atkısı rüzgarda sallanır. |
| **Kayıp ruh** | Kapıya yaklaşırken arkadan, aşağıda tek başına titreyen bir ışık görünür. |

- **Melek her seferinde fark eder:** Yardım edilmeyen her NPC'den sonra meleğin sözleri biraz daha soğuk olur.
  Oyuncu meleğin kalbini değiştirmiyor, kendine benzetiyor. Kötü sondaki bekçi sözü bunu bağlar:
  "Kendine benzeyen birini seçtin."
- **Çocuk ve dağcı ölmez:** Masalsı ton için kimse ölmez. Sadece "bulunmayı beklerler" ya da
  "yalnız kalırlar". **[KARAR]** Daha ağır bir ton istenirse değişebilir.

## 10. Seçim Takibi (tasarım notu)

- Tek bir sayaç yeterli: `yardim_sayisi` (0–3).
- Her seçimli NPC: `yardim_edildi` / `gecildi` / `henuz_karar_yok`.
- Seçim, NPC'nin bölgesinden çıkınca kesinleşir (geri dönüp fikir değiştirme yok). **[KARAR]**
- Melek diyalogları önceki seçimlere göre küçük farklar gösterir (yukarıdaki "Melek tepkisi" satırları).
- Kapı, son sahnede sayıya göre parlar: 0 = karanlık, 1–2 = aralık, 3 = tam açık.

## 11. Açık Kararlar

| # | Konu | Not |
|---|---|---|
| 1 | Oyuncunun kimliği | Sonra karar verilecek |
| 2 | Meleğin adı ve günahı | Geçici: "Aurel", yıldızı saklamak |
| 3 | ~~Yardım edilmeyen NPC'nin tüyü~~ | Karar verildi: NPC'ler tüy/yetenek vermez, ödülleri sadece görsel |
| 4 | Seçimi geri alabilmek | Bölgeden çıkınca kesinleşsin mi? |
| 5 | Boss savaşında yetenekler | Hepsi mi geri alınsın, bazıları mı kalsın? |
| 6 | İyi sonda oyuncunun kaderi | Kanatlanma mı, eve dönüş mü? |
| 7 | Kötü sondan sonra tekrar | Melek oyuncuyu "hatırlasın" mı? |
| 8 | Seçimli NPC sayısı | Şimdilik bölüm başına 1 (toplam 3) |

## 12. Sonların kodu (durum)

Üç son da oynanabilir: Level 3'te Kapı'ya varınca `GameFlow.play_ending()` yardım sayısına göre birini açar
(`StoryData.ending_id`: 3 = Kanatlar, 1–2 = İhanet, 0 = Düşüş). Sahneler `scripts/cutscenes/ending_player.gd`
içinde (kodla kurulur, `scenes/cutscenes/ending.tscn`); diyaloglar `StoryData` içinde. Esc / Start ile atlanır.

- **Kanatlar:** kapı tamamen açılır, yardım edilenler (çocuk, dağcı, ruh) yalnızca gerçekten yardım edildiyse
  hayal olarak belirir, meleğin kanatları geri gelir, ikisi kapının ışığına uçar; son görüntü gece, köyün üstünde iki ışık.
- **İhanet:** kapı aralanır (tek kişilik ışık yolu), melek ödünç tüyleri geri alır ve **düello** başlar.
  Düello tam bir platform boss savaşı DEĞİL: üç tur (tüy yağmuru, hamle, yere çakılma) ve her turda mevcut zamanlama
  mini oyunu (QTE) ile atlatıp karşılık verilir; 3 isabette melek düşer, kapı kapanır, son görüntü sabah ve tek tüy.
  **[AÇIK]** Gerçek boss savaşı (arena, melek yapay zekâsı, ödünç yeteneklerin alınması) istenirse ayrı bir iş.
- **Düşüş:** kapı hiç parlamaz, bulutlar kararır ve ortadan açılır, ikisi cehenneme düşer (kor, kül, zincirler).
  Spec'teki "oyun başa döner" yerine ana menüye dönülür; sonraki yeni oyunda melek ilk cümlesinde
  "...You again?" der (karar 7: evet) ve bu bir kez söylenir.

Sondan sonra bitiş kartı (adı, rozet) çıkar, bir tuşla ana menüye dönülür. **Rozetler** kayıttan ayrı
`user://profile.json` dosyasında tutulur (yeni oyun, kaydı silmek rozetleri silmez; `GameManager.unlock_ending`),
ana menünün sağ üstünde gösterilir: kazanılan renkli ve adlı, kazanılmayan "?" (gizli son).

Hata ayıklama paneli (F1): **Endings** bölümü her sonu doğrudan oynatır (rozet vermez), "Unlock all badges" /
"Clear badges" rozetleri açar/siler. Tam oynanış testi: `godot --headless --path . -s res://tests/features_test.gd -- endings_full`

### Ara sahne ve son resimleri (piksel-art)
Tüm arka planlar, kapı ve küçük parçalar `oyun/assets/cutscenes/*.png` içindedir (384x216 arka planlar 3x ölçekle tam ekranı
kaplar). Resimler `oyun/tools/make_cutscene_art.gd` (+ `pixel_canvas.gd`) ile **kodla çizilir**, yani elle düzeltilebilir ama
asıl kaynak betiktir: değiştirmek için betikte ilgili `_make_xxx` fonksiyonunu düzenle ve
`godot --headless --path . -s res://tools/make_cutscene_art.gd -- hell` (ad vermezsen hepsi) çalıştır, sonra
`godot --headless --path . --import`. Kullanım yerleri:

| Resim | Nerede |
|---|---|
| `forest_dusk`, `summit_night`, `light_step` | ara sahneler: orman -> dağ, dağ -> bulutlar (ışık basamakları) |
| `heaven_sky`, `cloud_floor_l/r`, `gate_frame`, `gate_door` | kapı önü: iyi ve ihanet sonu, kötü sonun başlangıcı |
| `hell`, `chain` | düşüş sonu (cehennem) |
| `night_village` | iyi son (köyün üstünde iki ışık) |
| `dawn_village`, `feather_big` | ihanet sonu (sabah, tek tüy) |
| `gate_level` | 3. leveldeki gerçek kapı (`Gate` bölgesinin üstüne oturur: 80x96 px x 3 = 240x288) |
