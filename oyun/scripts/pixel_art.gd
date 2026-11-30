@tool
class_name PixelArt
## ASCII şablondan piksel art doku üretir. Her karakter bir renge karşılık gelir ('.' = boş).
## Şablonlar elle düzenlenebilir: harfleri değiştirip oyunu yeniden başlatman yeterli.
## Şablonlar ileride gerçek sprite'larla değiştirilebilir; çizim kodu sadece doku döndürür.

const PIXEL := 3  ## 1 sanat pikseli = 3 ekran pikseli (ışık topları ile aynı ölçek)

# --- Karakter şablonları ---
# Tüm renkler tileset'lerden: Green Valley'nin 24 rengi, ondan türetilen cennet (lavanta/altın)
# ve kış (lacivert) tonları. Işık sol üstten: açık ton sol/üst, koyu ton sağ/alt kenarda.
# Harf kuralı: küçük harf = ana ton, büyük harf = gölge, "l/u/j" gibi ek harfler = ışık.

## YÖN: tüm şablonlar SAĞA bakar (kodun tüm çevirmeleri buna göre: Player, Angel, NPC, Critter, cutscene).
## İnsan şablonlarının gözleri başın ortasının biraz sağında olmalı; yeni bir şablon çizerken ona göre çiz.
## Oyuncu: sıradan bir yolcu. Kahverengi saç, kırmızı atkı, yeşil pelerin.
## Kareler: duruş (+nefes, bkz. breathe), 4 yürüme, zıplama, düşme, kayma.
const PLAYER_PAL := {
	"h": Color8(0x5c, 0x36, 0x22), "H": Color8(0x3d, 0x22, 0x1d), "j": Color8(0x87, 0x59, 0x37),
	"s": Color8(0xf5, 0xde, 0xce), "S": Color8(0xcc, 0xaf, 0xa5), "e": Color8(0x2d, 0x1f, 0x36),
	"r": Color8(0xbf, 0x43, 0x43), "R": Color8(0x8f, 0x38, 0x42),
	"l": Color8(0x87, 0xab, 0x54), "c": Color8(0x55, 0x7d, 0x42), "C": Color8(0x2b, 0x47, 0x2b),
	"d": Color8(0x1f, 0x3b, 0x32), "t": Color8(0x87, 0x59, 0x37), "T": Color8(0xbf, 0x8e, 0x43),
	"p": Color8(0x5c, 0x4c, 0x37), "P": Color8(0x3d, 0x30, 0x28), "b": Color8(0x2d, 0x1f, 0x36),
}
const PLAYER_IDLE := [
	".....hhhhh....",
	"...Hhhhjjjh...",
	"..HHhhhhhhjh..",
	"..HhSssssshh..",
	"..HSsesssesh..",
	"...SSssssss...",
	"....SSSSSS....",
	"...Rrrrrrrr...",
	"..CCccccRrcl..",
	".dCcccccRrcll.",
	".SCCccccRrcls.",
	"..ddttttttTc..",
	"..dCcccccccl..",
	"...PPPPpppp...",
	"....PP..pp....",
	"...bbb..bbb...",
]
const PLAYER_WALK_1 := [
	"..............",
	".....hhhhh....",
	"...Hhhhjjjh...",
	"..HHhhhhhhjh..",
	"..HhSssssshh..",
	"..HSsesssesh..",
	"...SSssssss...",
	"....SSSSSS....",
	"...Rrrrrrrr...",
	"..CCccccRrcl..",
	".dCcccccRrcll.",
	".SCCccccRrcls.",
	"..ddttttttTc..",
	"...PPPPppppp..",
	"..PPP.....ppp.",
	".bbb......bbb.",
]
const PLAYER_WALK_2 := [
	".....hhhhh....",
	"...Hhhhjjjh...",
	"..HHhhhhhhjh..",
	"..HhSssssshh..",
	"..HSsesssesh..",
	"...SSssssss...",
	"....SSSSSS....",
	"...Rrrrrrrr...",
	"..CCccccRrcl..",
	".dCcccccRrcl..",
	".SCCccccRrcls.",
	"..ddttttttTc..",
	"..dCcccccccl..",
	"...PPPPpppp...",
	".....PPPp.....",
	"....bbPbbb....",
]
const PLAYER_WALK_3 := [
	"..............",
	".....hhhhh....",
	"...Hhhhjjjh...",
	"..HHhhhhhhjh..",
	"..HhSssssshh..",
	"..HSsesssesh..",
	"...SSssssss...",
	"....SSSSSS....",
	"...Rrrrrrrr...",
	"..CCccccRrcl..",
	".dCcccccRrcll.",
	".SCCccccRrcls.",
	"..ddttttttTc..",
	".ppppppPPPP...",
	".ppp.....PPP..",
	".bbb......bbb.",
]
const PLAYER_WALK_4 := [
	".....hhhhh....",
	"...Hhhhjjjh...",
	"..HHhhhhhhjh..",
	"..HhSssssshh..",
	"..HSsesssesh..",
	"...SSssssss...",
	"....SSSSSS....",
	"...Rrrrrrrr...",
	"..CCccccRrcl..",
	"..CcccccRrcll.",
	".SCCccccRrcls.",
	"..ddttttttTc..",
	"..dCcccccccl..",
	"...PPPPpppp...",
	".....PPpp.....",
	"....bbbpbb....",
]
const PLAYER_JUMP := [
	".....hhhhh....",
	"...Hhhhjjjh...",
	"..HHhhhhhhjh..",
	"S.HhSssssshh.s",
	"C.HSsesssesh.l",
	"C..SSssssss..l",
	"CC..SSSSSS..cl",
	".CCRrrrrrrrcl.",
	"...CccccRrcl..",
	"...dCcccRrc...",
	"...dCcccccc...",
	"..ddttttttTc..",
	"..dCcccccccl..",
	"...PPPPpppp...",
	"..PPP....ppp..",
	"..bb......bb..",
]
const PLAYER_FALL := [
	"...h.hhhh.h...",
	"...Hhhhjjjh...",
	"..HHhhhhhhjh..",
	"..HhSssssshh..",
	"..HSsesssesh..",
	"...SSssssss...",
	"....SSSSSS....",
	".RRRrrrrrrr...",
	"SCCCccccRrclls",
	"..CcccccRrc...",
	"..dcccccccc...",
	"..ddttttttTc..",
	".dCcccccccccl.",
	"...PPPPpppp...",
	"...PP....pp...",
	"...bb....bb...",
]
const PLAYER_SLIDE := [
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"..............",
	"........hhhh..",
	"......hjjjhhH.",
	".....hjhhsssH.",
	"..rrrhhssessS.",
	".RRrrrrSsssS..",
	"llllcccRSSS...",
	"lcccTttttCCd..",
	".pppppppPPPbb.",
	"bbbb...PPPbbb.",
]

## Melek: altın hale ve saç, lavanta-beyaz cüppe; kanatları yolunmuş (seyrek, boşluklu).
## İki kare: kanatlar aşağıda / yukarıda (süzülürken çırpar).
const MELEK_PAL := {
	"g": Color8(0xf2, 0xd6, 0x7e), "G": Color8(0xc9, 0x92, 0x45),
	"u": Color8(0xff, 0xf0, 0xb5), "y": Color8(0xe6, 0xc0, 0x68), "Y": Color8(0xb0, 0x7c, 0x35),
	"s": Color8(0xdd, 0xb2, 0x86), "S": Color8(0xb2, 0x84, 0x62), "e": Color8(0x57, 0x67, 0x97),
	"w": Color8(0xee, 0xea, 0xf8), "v": Color8(0xc3, 0xbb, 0xe0), "V": Color8(0x9b, 0x90, 0xc4),
	"D": Color8(0x8f, 0x84, 0xbd), "k": Color8(0xdd, 0xb0, 0x55),
	"f": Color8(0xd6, 0xcf, 0xeb), "F": Color8(0xa9, 0x9f, 0xcf),
}
const MELEK := [
	"....gggggg....",
	"...G......G...",
	"....GGGGGG....",
	"....yyyyuu....",
	"...Yyyyyyyu...",
	"...Yysssssy...",
	"...Ysessses...",
	"...YSSssssY...",
	"F..YYSSSSYY..f",
	"FF..Vwwwww..ff",
	"F.F.Vvwwww.f.f",
	".FF.kkkkkk.ff.",
	".F.SVvwwwws.f.",
	"....Vvwwww....",
	"...VVvwwwww...",
	"...VVvvwwww...",
	"..DVVvvwwwww..",
	"..D.Vv.vww.w..",
]
const MELEK_2 := [
	"....gggggg....",
	"...G......G...",
	"....GGGGGG....",
	"....yyyyuu....",
	"...Yyyyyyyu...",
	"F..Yysssssy..f",
	"F..Ysessses..f",
	"FF.YSSssssY.ff",
	".F.YYSSSSYY.f.",
	"FF..Vwwwww..ff",
	".F..Vvwwww..f.",
	"....kkkkkk....",
	"...SVvwwwws...",
	"....Vvwwww....",
	"...VVvwwwww...",
	"...VVvvwwww...",
	"..DVVvvwwwww..",
	"..D.Vv.vww.w..",
]

## Nine (granny): gri topuz, bordo elbise, deniz yeşili şal, baston
const NINE := [
	".....Hhhh....",
	"....Hhhhhh...",
	"....HGgggh...",
	"....Gssssg...",
	"....Sseses...",
	"....SSssss...",
	".....SSSS....",
	"....Aaaaaaa..",
	"...AAaaaaAaa.",
	".t.SRrrrrrrs.",
	".t.RRrrrrrr..",
	".t.RRrrrrrr..",
	".t.RRRrrrrr..",
	".tRRRRrrrrrr.",
	".tRRRRRrrrrr.",
	".t..bb..bb...",
]
const NINE_PAL := {
	"h": Color8(0xd6, 0xcf, 0xeb), "H": Color8(0xa9, 0x9f, 0xcf), "g": Color8(0xc3, 0xbb, 0xe0),
	"G": Color8(0x85, 0x74, 0x71), "s": Color8(0xf5, 0xde, 0xce), "S": Color8(0xcc, 0xaf, 0xa5),
	"e": Color8(0x2d, 0x1f, 0x36), "a": Color8(0x77, 0x9e, 0x8f), "A": Color8(0x53, 0x78, 0x77),
	"r": Color8(0xbf, 0x43, 0x43), "R": Color8(0x8f, 0x38, 0x42), "b": Color8(0x3d, 0x22, 0x1d),
	"t": Color8(0x87, 0x59, 0x37),
}

## Keşiş: kel, ak sakal, kahverengi cüppe, altın kemer
const KESIS := [
	".....ssss....",
	"....SSssss...",
	"....Ssssss...",
	"....Sseses...",
	"....SSssss...",
	"....wwwwww...",
	".....Wwww....",
	"...RRRwwrrr..",
	"..RRRRwwrrrr.",
	"..RRRRrrrrrr.",
	"..SSRRrrrrss.",
	"...Aaaaaaaa..",
	"...RRRrrrrr..",
	"...RRRrrrrr..",
	"...RRRRrrrr..",
	"...RRRRrrrr..",
	"....bb..bb...",
]
const KESIS_PAL := {
	"s": Color8(0xcc, 0xaf, 0xa5), "S": Color8(0xbf, 0x8e, 0x43), "e": Color8(0x2d, 0x1f, 0x36),
	"w": Color8(0xee, 0xea, 0xf8), "W": Color8(0xc3, 0xbb, 0xe0),
	"r": Color8(0x87, 0x59, 0x37), "R": Color8(0x5c, 0x36, 0x22), "a": Color8(0xe6, 0xc0, 0x68),
	"A": Color8(0xb0, 0x7c, 0x35), "b": Color8(0x3d, 0x22, 0x1d),
}

## Mavi kuş (iki kare: kanat aşağı / yukarı)
const KUS := [
	"...kkk...",
	"..kkkkK..",
	"..kekkKoo",
	".lkkkkK..",
	"wwlkkKK..",
	".wwlKKK..",
	"..wwKK...",
	"...oo....",
]
const KUS_2 := [
	"...kkk...",
	"l.kkkkK..",
	"ll.ekkKoo",
	".llkkkK..",
	".wwlkKK..",
	".wwwKKK..",
	"..wwKK...",
	"...oo....",
]
const KUS_PAL := {
	"k": Color8(0x7f, 0x95, 0xdb), "K": Color8(0x57, 0x67, 0x97), "l": Color8(0xa9, 0xb2, 0xea),
	"e": Color8(0x18, 0x14, 0x25), "o": Color8(0xbf, 0x8e, 0x43), "w": Color8(0xee, 0xea, 0xf8),
}

## Kuyudaki çocuk: kahverengi saç, kırmızı tişört, mavi pantolon
const COCUK := [
	"...hhhh...",
	"..Hhhhhh..",
	"..Hssssh..",
	"..Sseses..",
	"..SSssss..",
	"...SSSS...",
	"..TTtttt..",
	".TTTttttt.",
	".STTtttts.",
	"..TTtttt..",
	"..JJ..jj..",
	"..bb..bb..",
]
const COCUK_PAL := {
	"h": Color8(0x5c, 0x36, 0x22), "H": Color8(0x3d, 0x22, 0x1d), "j": Color8(0x57, 0x67, 0x97),
	"s": Color8(0xf5, 0xde, 0xce), "S": Color8(0xcc, 0xaf, 0xa5), "e": Color8(0x2d, 0x1f, 0x36),
	"t": Color8(0xbf, 0x43, 0x43), "T": Color8(0x8f, 0x38, 0x42), "J": Color8(0x33, 0x3d, 0x58),
	"b": Color8(0x3d, 0x22, 0x1d),
}

## Dağcı: kırmızı bere, turuncu mont, lacivert pantolon
const DAGCI := [
	"...Rrrrrr...",
	"..RRrrrrrr..",
	"..WWwwwwww..",
	"...SSssss...",
	"...Sseses...",
	"...SSssss...",
	"....YYyy....",
	"..CCCyyccc..",
	".CCCCcccccc.",
	".CCCCcccocc.",
	".SSCcccccss.",
	"..CCCCcccc..",
	"..PPPPpppp..",
	"..PP....pp..",
	"..kk....kk..",
]
const DAGCI_PAL := {
	"r": Color8(0xbf, 0x43, 0x43), "R": Color8(0x8f, 0x38, 0x42), "w": Color8(0xee, 0xea, 0xf8),
	"W": Color8(0xc3, 0xbb, 0xe0), "s": Color8(0xf5, 0xde, 0xce), "S": Color8(0xcc, 0xaf, 0xa5),
	"e": Color8(0x2d, 0x1f, 0x36), "y": Color8(0xe6, 0xc0, 0x68), "Y": Color8(0xb0, 0x7c, 0x35),
	"c": Color8(0xbf, 0x8e, 0x43), "C": Color8(0x87, 0x59, 0x37), "o": Color8(0xe6, 0xc0, 0x68),
	"p": Color8(0x57, 0x67, 0x97), "P": Color8(0x33, 0x3d, 0x58), "k": Color8(0x3d, 0x22, 0x1d),
}

## Kayıp ruh: soluk lavanta, yarı saydam, alt kısmı dalgalı
const RUH := [
	"...wwww...",
	"..wwwwwv..",
	".wwwwwwvv.",
	".wweswesv.",
	".wwwwwwvv.",
	"wwwwwwvvvV",
	"wwwwwvvvVV",
	"w.wwwvvV.V",
	"..ww..vV..",
	"...w..V...",
]
const RUH_PAL := {
	"w": Color(0.93, 0.92, 0.97, 0.85), "v": Color(0.84, 0.81, 0.92, 0.8),
	"V": Color(0.66, 0.62, 0.81, 0.75), "e": Color8(0x33, 0x3d, 0x58), "s": Color8(0xa9, 0xb2, 0xea),
}

## Çoban: hasır şapka, yeşil yelek, kahverengi pantolon, değnek
const SHEPHERD := [
	"....Yyyyyy...",
	"...YYyyyyyy..",
	"..YYyyyyyyyu.",
	"....SSssss...",
	"....Sseses...",
	"....SSssss...",
	".t...BBbb....",
	".t.GGgggggg..",
	".tGGGggggggg.",
	".tSGgggggggs.",
	".t.GGGggggg..",
	".t.GGGGgggg..",
	".t.PPPPpppp..",
	".t.PP....pp..",
	".t.kk....kk..",
]
const SHEPHERD_PAL := {
	"u": Color8(0xf2, 0xd6, 0x7e), "y": Color8(0xe6, 0xc0, 0x68), "Y": Color8(0xb0, 0x7c, 0x35),
	"s": Color8(0xf5, 0xde, 0xce), "S": Color8(0xcc, 0xaf, 0xa5), "e": Color8(0x2d, 0x1f, 0x36),
	"b": Color8(0x87, 0x59, 0x37), "B": Color8(0x5c, 0x36, 0x22),
	"g": Color8(0x55, 0x7d, 0x42), "G": Color8(0x2b, 0x47, 0x2b),
	"p": Color8(0x7a, 0x6a, 0x52), "P": Color8(0x5c, 0x4c, 0x37), "k": Color8(0x3d, 0x30, 0x28),
	"t": Color8(0x87, 0x59, 0x37),
}

## Değirmenci: un bezi başlık, bordo gömlek, unlu beyaz önlük, bıyık
const MILLER := [
	"...Vvwwww...",
	"..Vvwwwwww..",
	"...SSssss...",
	"...Sseses...",
	"...SSssss...",
	"...Smmmms...",
	"..RRRrrrrr..",
	".RRvvwwwwrr.",
	".SRvvwwwwrs.",
	"..Rvvwwwwr..",
	"..RVvvwwwr..",
	"..PPPPpppp..",
	"..PP....pp..",
	"..kk....kk..",
]
const MILLER_PAL := {
	"w": Color8(0xee, 0xea, 0xf8), "v": Color8(0xd6, 0xcf, 0xeb), "V": Color8(0xa9, 0x9f, 0xcf),
	"s": Color8(0xf5, 0xde, 0xce), "S": Color8(0xcc, 0xaf, 0xa5), "e": Color8(0x2d, 0x1f, 0x36),
	"m": Color8(0x5c, 0x36, 0x22), "r": Color8(0xbf, 0x43, 0x43), "R": Color8(0x8f, 0x38, 0x42),
	"p": Color8(0x5c, 0x4c, 0x37), "P": Color8(0x3d, 0x30, 0x28), "k": Color8(0x2d, 0x1f, 0x36),
}

## Çiftçi: kırmızı yazma, hardal elbise, önlük
const FARMER := [
	"...FFffff...",
	"..FFffffff..",
	"..FSSssssf..",
	"...Sseses...",
	"...SSssss...",
	"....SSSS....",
	"..OOoooooo..",
	".OOOooooooo.",
	".SOAaaaaaos.",
	"..OAaaaaao..",
	"..OOAaaaoo..",
	"..OOOOoooo..",
	"...kk..kk...",
]
const FARMER_PAL := {
	"f": Color8(0xbf, 0x43, 0x43), "F": Color8(0x8f, 0x38, 0x42),
	"s": Color8(0xf5, 0xde, 0xce), "S": Color8(0xcc, 0xaf, 0xa5), "e": Color8(0x2d, 0x1f, 0x36),
	"o": Color8(0xbf, 0x8e, 0x43), "O": Color8(0x87, 0x59, 0x37),
	"a": Color8(0xcc, 0xaf, 0xa5), "A": Color8(0x85, 0x74, 0x71), "k": Color8(0x3d, 0x30, 0x28),
}

## Madenci: fenerli baret, lacivert tulum
const MINER := [
	"...Yyyyyy...",
	"..YYyyLyyy..",
	"..YYyyyyyy..",
	"...SSssss...",
	"...Sseses...",
	"...SSssss...",
	"...BBbbbb...",
	"..CCcccccc..",
	".CCCcoooccc.",
	".SCCccccccs.",
	"..CCcccccc..",
	"..PPPPpppp..",
	"..PP....pp..",
	"..kk....kk..",
]
const MINER_PAL := {
	"y": Color8(0xe6, 0xc0, 0x68), "Y": Color8(0xb0, 0x7c, 0x35), "L": Color8(0xff, 0xf0, 0xb5),
	"s": Color8(0xcc, 0xaf, 0xa5), "S": Color8(0xbf, 0x8e, 0x43), "e": Color8(0x2d, 0x1f, 0x36),
	"b": Color8(0x5c, 0x4c, 0x37), "B": Color8(0x3d, 0x30, 0x28),
	"c": Color8(0x68, 0x7a, 0xb4), "C": Color8(0x4b, 0x59, 0x82), "o": Color8(0xbf, 0x8e, 0x43),
	"p": Color8(0x33, 0x3d, 0x58), "P": Color8(0x1e, 0x24, 0x34), "k": Color8(0x3d, 0x30, 0x28),
}

const LAMB := [
	"...wwwwvv...",
	"..wwwwwwvvhh",
	".wwwwwwwvvhe",
	".wwwwwwvvVhh",
	"..wwwvvvVV..",
	"..kk...kk...",
]
const LAMB_PAL := {
	"w": Color8(0xee, 0xea, 0xf8), "v": Color8(0xd6, 0xcf, 0xeb), "V": Color8(0xa9, 0x9f, 0xcf),
	"h": Color8(0x3d, 0x30, 0x28), "e": Color8(0xf5, 0xde, 0xce), "k": Color8(0x3d, 0x30, 0x28),
}

const CHICK := [
	"...yy...",
	"..yyyY..",
	".yyeyYoo",
	".yyyYY..",
	"..yYY...",
	"..oo....",
]
const CHICK_PAL := {
	"y": Color8(0xf2, 0xd6, 0x7e), "Y": Color8(0xdd, 0xb0, 0x55), "e": Color8(0x18, 0x14, 0x25),
	"o": Color8(0xc9, 0x92, 0x45),
}


## Kuyu: çatı, iki direk, taş bilezik
const KUYU := [
	"..rrrrrrrrrrrr..",
	".rrrrrrrrrrrrrr.",
	"..p..........p..",
	"..p..........p..",
	"..p..........p..",
	"..p..........p..",
	"gggggggggggggggg",
	"gddgddgddgddgddg",
	"gggggggggggggggg",
	"gddgddgddgddgddg",
]
const KUYU_PAL := {
	"r": Color(0.55, 0.3, 0.2), "p": Color(0.45, 0.3, 0.2),
	"g": Color(0.6, 0.6, 0.65), "d": Color(0.42, 0.42, 0.48),
}

const ROPE := [
	"..tttt..",
	".t....t.",
	"t..tt..t",
	"t.t..t.t",
	".t....t.",
	"..tttt..",
]
const ROPE_PAL := {"t": Color(0.85, 0.7, 0.45)}

const ODUN := [
	".bbbbbbbb.",
	"bllllllllr",
	"bllllllllr",
	".bbbbbbbb.",
]
const ODUN_PAL := {"b": Color(0.42, 0.27, 0.15), "l": Color(0.6, 0.4, 0.22), "r": Color(0.85, 0.7, 0.5)}

const ATES_1 := [
	"....y...",
	"...yy...",
	"..yoyy..",
	"..oyyo..",
	".ooyyoo.",
	".orrrro.",
	"bbobbobb",
	".bbbbbb.",
]
const ATES_2 := [
	"...y....",
	"...yy...",
	"..yyoy..",
	"..oyyo..",
	".ooyyoo.",
	".orrrro.",
	"bbobbobb",
	".bbbbbb.",
]
const ATES_SONUK := [
	"........",
	"........",
	"........",
	"........",
	"........",
	"..gggg..",
	"bbbbbbbb",
	".bbbbbb.",
]
const ATES_PAL := {
	"y": Color(1.0, 0.95, 0.5), "o": Color(1.0, 0.6, 0.2), "r": Color(0.9, 0.25, 0.15),
	"b": Color(0.42, 0.27, 0.15), "g": Color(0.4, 0.4, 0.42),
}

## Meleğin aksesuarları (yardım ödülleri, sadece görsel)
const TAC := ["w.w.w.w", "ggggggg"]
const TAC_PAL := {"w": Color(1, 1, 1), "g": Color(0.45, 0.75, 0.35)}
const FENER := [".k.", "kyk", "kyk", ".k."]
const FENER_PAL := {"k": Color(0.3, 0.25, 0.2), "y": Color(1.0, 0.85, 0.4)}


# --- Level NPC'leri ve etkileşimli nesneler ---


## Hikâye taşı: üstünde parlayan rün
const STONE := [
	"...gggg...",
	"..gggggg..",
	".gggggggg.",
	".ggrggrgg.",
	".gggrrggg.",
	".ggrggrgg.",
	".gggggggg.",
	"gggggggggg",
	"gggggggggg",
]
const STONE_PAL := {"g": Color8(0x7e, 0x84, 0xae), "r": Color8(0xf2, 0xd6, 0x7e)}

const BELL := [
	"...kk...",
	"...kk...",
	"..yyyy..",
	".yyyyyy.",
	".yyyyyy.",
	".yyyyyy.",
	"yyyyyyyy",
	"...yy...",
]
const BELL_PAL := {"y": Color8(0xe6, 0xc0, 0x68), "k": Color8(0x3d, 0x30, 0x28)}

const LANTERN := [
	"..kk..",
	".kkkk.",
	"k....k",
	"k.ll.k",
	"k.ll.k",
	"k....k",
	".kkkk.",
	"..kk..",
]
const LANTERN_PAL := {"k": Color8(0x5c, 0x4c, 0x37), "l": Color8(0x3d, 0x30, 0x28)}
const LANTERN_ON_PAL := {"k": Color8(0xbf, 0x8e, 0x43), "l": Color8(0xff, 0xf0, 0xb5)}

const NEST := [
	"k..........k",
	"kkk......kkk",
	".kkkkkkkkkk.",
	"..kkkkkkkk..",
]
const NEST_PAL := {"k": Color8(0x87, 0x59, 0x37)}

## Arayüz ikonları: kilit (açılmamış yetenek) ve ışık topu (HUD sayacı)
const LOCK := [
	"..kkk..",
	".k...k.",
	".k...k.",
	"yyyyyyy",
	"yyyoyyy",
	"yyyoyyy",
	"yyyyyyy",
]
const LOCK_PAL := {"k": Color(0.62, 0.6, 0.72), "y": Color(0.47, 0.44, 0.6), "o": Color(0.16, 0.14, 0.26)}
const ORB_ICON := [
	"..yyy..",
	".yllly.",
	"yllwlly",
	"ylwwwly",
	"yllwlly",
	".yllly.",
	"..yyy..",
]
const ORB_ICON_PAL := {"y": Color(1.0, 0.72, 0.3), "l": Color(1.0, 0.9, 0.58), "w": Color(1, 1, 1)}

## Meleğin yetenek tüyü (bkz. elements/feather.gd)
const FEATHER := [
	"...w...",
	"..www..",
	"..wcw..",
	".wwcww.",
	".wwcws.",
	".wwcws.",
	"wwwcwss",
	".wwcws.",
	".wwcws.",
	"..wcs..",
	"..wcs..",
	"...c...",
	"...g...",
	"...g...",
]
const FEATHER_PAL := {
	"w": Color(1.0, 1.0, 1.0), "s": Color(0.76, 0.82, 1.0),
	"c": Color(0.98, 0.86, 0.55), "g": Color(0.85, 0.62, 0.28),
}

## Kapı Bekçisi: yüzü görünmeyen, altın zırhlı, uzun kargılı (sadece sonlarda görünür)
const GATEKEEPER := [
	"......wwvv.......g.",
	".....wwwwvv......g.",
	"....llaaaaaA.....p.",
	"...llaaaaaaaAA...p.",
	"...laaddddddaA...p.",
	"...laaddddddaA...p.",
	"...llaaaaaaaAA...p.",
	"....laaaaaaAA....p.",
	"..llaaaaaaaaAAA..p.",
	".llaaAAaaaaAAAA..p.",
	".laaAAaaaaaaAAA..p.",
	".laaAaaaaaaaAAA..p.",
	".laa.aaaaaaa.AA..p.",
	"..la.aaggaaa.A...p.",
	"..la.aaaaaaa.A...p.",
	"..lA.AAAAAAA.A...p.",
	"....aaaaaaaa.....p.",
	"...laaaAAaaAA....p.",
	"...laa......AA...p.",
	"...laA......AA...p.",
	"...laA......AA...p.",
	"...la.......AA...p.",
	"..llaa.....AAA...p.",
]
const GATEKEEPER_PAL := {
	"a": Color8(0xe6, 0xc0, 0x68), "A": Color8(0xb0, 0x7c, 0x35), "l": Color8(0xff, 0xf0, 0xb5),
	"d": Color8(0x2b, 0x22, 0x3d), "w": Color8(0xee, 0xea, 0xf8), "v": Color8(0xc3, 0xbb, 0xe0),
	"g": Color8(0xff, 0xf6, 0xcf), "p": Color8(0x87, 0x59, 0x37),
}

## Kimliğe göre görünüm: sahnelere konan NPC/eşya/nesneler görünümlerini buradan bulur
## ([şablon, palet]). Yeni bir karakter eklemek için buraya bir satır ekle.
static func look(id: String) -> Array:
	match id:
		"granny":
			return [NINE, NINE_PAL]
		"monk":
			return [KESIS, KESIS_PAL]
		"bird":
			return [KUS, KUS_PAL]
		"child":
			return [COCUK, COCUK_PAL]
		"climber":
			return [DAGCI, DAGCI_PAL]
		"spirit":
			return [RUH, RUH_PAL]
		"shepherd":
			return [SHEPHERD, SHEPHERD_PAL]
		"miller":
			return [MILLER, MILLER_PAL]
		"farmer":
			return [FARMER, FARMER_PAL]
		"miner":
			return [MINER, MINER_PAL]
		"lamb":
			return [LAMB, LAMB_PAL]
		"chick":
			return [CHICK, CHICK_PAL]
		"stone":
			return [STONE, STONE_PAL]
		"bell":
			return [BELL, BELL_PAL]
		"lantern":
			return [LANTERN, LANTERN_PAL]
		"lantern_on":
			return [LANTERN, LANTERN_ON_PAL]
		"nest":
			return [NEST, NEST_PAL]
		"rope":
			return [ROPE, ROPE_PAL]
		"wood":
			return [ODUN, ODUN_PAL]
		"well":
			return [KUYU, KUYU_PAL]
		"angel":
			return [MELEK, MELEK_PAL]
		"gatekeeper":
			return [GATEKEEPER, GATEKEEPER_PAL]
		"feather":
			return [FEATHER, FEATHER_PAL]
	return []


## Tileset'lerle aynı stil için tüm sprite'lara bu renkte 1 piksellik dış kontur çizilir
## (Green Valley'nin en koyu rengi).
const OUTLINE := Color8(0x18, 0x14, 0x25)


## Şablondan doku. Etrafına 1 piksel boşluk bırakılır ve (outline açıksa) dış kontur çizilir;
## boşluk simetrik olduğu için sprite'ın merkezi ve ayak hizası değişmez.
static func texture(rows: Array, palette: Dictionary, outline := true) -> ImageTexture:
	var w := 0
	for r: String in rows:
		w = maxi(w, r.length())
	var img := Image.create(w + 2, rows.size() + 2, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch != "." and palette.has(ch):
				img.set_pixel(x + 1, y + 1, palette[ch])
	if outline:
		var src := img.duplicate()
		for y in img.get_height():
			for x in img.get_width():
				if src.get_pixel(x, y).a > 0.0:
					continue
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx := x + d.x
					var ny := y + d.y
					if nx >= 0 and ny >= 0 and nx < img.get_width() and ny < img.get_height() \
							and src.get_pixel(nx, ny).a > 0.5:
						img.set_pixel(x, y, OUTLINE)
						break
	return ImageTexture.create_from_image(img)


## Nefes karesi: ayaklar (son `legs` satır) yerinde kalır, üst gövde 1 piksel çöker.
## Bacak üstündeki bir satır silinir ve en üste boş satır eklenir; boyut aynı kalır.
static func breathe(rows: Array, legs := -1) -> Array:
	if legs < 0:
		legs = 3 if rows.size() >= 10 else 1
	var out := rows.duplicate()
	var cut := clampi(out.size() - legs - 1, 1, out.size() - 1)
	out.remove_at(cut)
	out.insert(0, ".".repeat((rows[0] as String).length()))
	return out


## Bekleme animasyonu kareleri: kendi ikinci karesi olanlar (kuş, melek) onu, diğerleri nefes alır
static func idle_frames(rows: Array) -> Array:
	if rows == KUS:
		return [KUS, KUS_2]
	if rows == MELEK:
		return [MELEK, MELEK_2]
	return [rows, breathe(rows)]


## Yakın komşu filtreli, PIXEL katına büyütülmüş, ayakları orijinde duran sprite
static func sprite(rows: Array, palette: Dictionary) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture(rows, palette)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * PIXEL
	s.centered = true
	s.offset = Vector2(0, -rows.size() / 2.0)  # ayak hizası = orijin
	return s
