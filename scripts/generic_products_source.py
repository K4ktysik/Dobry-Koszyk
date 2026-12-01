"""Source of the generic grocery product list (PL/EN/RU) → data/seeds/generic_products.json and the app asset.

Generic products are what people actually buy and see on receipts (pelmeni, parówki, cola…), not only recipe
ingredients. No prices here — prices come from receipts, the user and crowd/open data. A product may link to a
recipe ingredient (`ingredient`) when it is a variant of it (e.g. milk 3.2% → milk); then its prices also feed
the planner. Aliases: receipt abbreviations (PL), common RU/EN names. Run:  python scripts/generic_products_source.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# code | category | unit (g/ml/pcs) | typical package (in unit) | PL | EN | RU | aliases (;) | ingredient link
ROWS = """
milk_05|dairy|ml|1000|Mleko 0,5%|Skimmed milk 0.5%|Молоко 0,5%|mleko 0,5;mleko chude;обезжиренное молоко|milk
milk_15|dairy|ml|1000|Mleko 1,5%|Milk 1.5%|Молоко 1,5%|mleko 1,5;mleko uht 1,5|milk
milk_32|dairy|ml|1000|Mleko 3,2%|Whole milk 3.2%|Молоко 3,2%|mleko 3,2;mleko pelne;цельное молоко|milk
milk_fresh|dairy|ml|1000|Mleko świeże|Fresh milk|Свежее молоко|mleko swieze;mleko pasteryzowane|milk
oat_drink|dairy|ml|1000|Napój owsiany|Oat drink|Овсяное молоко|napoj owsiany;mleko owsiane;овсяный напиток|
almond_drink|dairy|ml|1000|Napój migdałowy|Almond drink|Миндальное молоко|napoj migdalowy;mleko migdalowe|
cream_30|dairy|ml|200|Śmietanka 30%|Whipping cream 30%|Сливки 30%|smietanka 30;smietanka kremowka;сливки|
cream_12|dairy|ml|200|Śmietanka 12%|Cream 12%|Сливки 12%|smietanka 12;smietanka do kawy|
sour_cream_12|dairy|g|400|Śmietana 12%|Sour cream 12%|Сметана 12%|smietana 12;сметана|sour_cream
sour_cream_18|dairy|g|400|Śmietana 18%|Sour cream 18%|Сметана 18%|smietana 18;smietana gesta|sour_cream
yogurt_greek|dairy|g|400|Jogurt grecki|Greek yogurt|Греческий йогурт|jogurt grecki;jog grecki|yogurt
yogurt_fruit|dairy|g|150|Jogurt owocowy|Fruit yogurt|Фруктовый йогурт|jogurt truskawkowy;jogurt brzoskwiniowy;jogurt owocowy;фруктовый йогурт|
yogurt_drink|dairy|ml|250|Jogurt pitny|Drinking yogurt|Питьевой йогурт|jogurt pitny;питьевой йогурт|
skyr|dairy|g|150|Skyr|Skyr|Скир|skyr|
buttermilk|dairy|ml|500|Maślanka|Buttermilk|Пахта|maslanka;пахта|
kefir_flav|dairy|ml|400|Kefir smakowy|Flavoured kefir|Кефир с добавками|kefir truskawkowy;kefir smakowy|
homogenized_cheese|dairy|g|150|Serek homogenizowany|Sweet curd dessert|Творожный десерт|serek homogenizowany;serek waniliowy;danio;творожок|
cream_cheese|dairy|g|150|Serek kremowy|Cream cheese|Сливочный сыр|serek kremowy;almette;philadelphia;сливочный сыр|
mozzarella|dairy|g|125|Mozzarella|Mozzarella|Моцарелла|mozzarella;моцарелла|
parmesan|dairy|g|100|Parmezan|Parmesan|Пармезан|parmezan;grana padano;пармезан|hard_cheese
cheese_edam|dairy|g|150|Ser edamski|Edam cheese|Сыр эдам|ser edamski;edam;сыр|hard_cheese
cheese_slices|dairy|g|150|Ser żółty plastry|Sliced cheese|Сыр в нарезке|ser plastry;ser zolty plastry;plastry sera|hard_cheese
cheese_smoked|dairy|g|200|Ser wędzony / oscypek|Smoked cheese|Копчёный сыр|oscypek;ser wedzony;scamorza|
cheese_blue|dairy|g|100|Ser pleśniowy|Blue / brie cheese|Сыр с плесенью|ser plesniowy;brie;camembert;lazur|
butter_light|dairy|g|200|Masło / miks tłuszczowy|Butter blend|Масло смесь|maslo extra;masmix;miks tluszczowy;масло|butter
margarine|dairy|g|400|Margaryna|Margarine|Маргарин|margaryna;rama;delma;маргарин|
eggs_m10|dairy|pcs|10|Jaja M 10 szt.|Eggs M 10 pcs|Яйца M 10 шт.|jaja m;jaja z wolnego wybiegu;jaja sciolkowe;яйца|eggs
eggs_l10|dairy|pcs|10|Jaja L 10 szt.|Eggs L 10 pcs|Яйца L 10 шт.|jaja l;jaja duze|eggs
pelmeni|frozen|g|450|Pielmieni|Pelmeni|Пельмени|pielmieni;pelmeni;пельмени|
pierogi_ruskie|frozen|g|450|Pierogi ruskie|Pierogi with potato & cheese|Вареники с картошкой и творогом|pierogi ruskie;pierogi;вареники|
pierogi_meat|frozen|g|450|Pierogi z mięsem|Pierogi with meat|Вареники с мясом|pierogi z miesem;pierogi miesne|
pierogi_cabbage|frozen|g|450|Pierogi z kapustą i grzybami|Pierogi with cabbage|Вареники с капустой|pierogi z kapusta|
uszka|frozen|g|400|Uszka z grzybami|Mushroom dumplings|Ушки с грибами|uszka|
kopytka|frozen|g|500|Kopytka / kluski|Potato dumplings|Картофельные клёцки|kopytka;kluski slaskie;gnocchi;ньокки|
pizza_frozen|frozen|g|350|Pizza mrożona|Frozen pizza|Замороженная пицца|pizza mrozona;guseppe;feliciana;пицца|
fries_frozen|frozen|g|750|Frytki mrożone|Frozen fries|Картофель фри|frytki;картофель фри|
fish_fingers|frozen|g|300|Paluszki rybne|Fish fingers|Рыбные палочки|paluszki rybne;рыбные палочки|
veg_mix_frozen|frozen|g|450|Mieszanka warzyw mrożona|Frozen vegetable mix|Замороженные овощи|mieszanka warzywna;warzywa mrozone;замороженные овощи|stirfry_veg_frozen
ice_cream|frozen|ml|900|Lody|Ice cream|Мороженое|lody;algida;grycan;мороженое|
nuggets|frozen|g|400|Nuggetsy z kurczaka|Chicken nuggets|Наггетсы|nuggetsy;nuggets;наггетсы|
parowki|meat|g|250|Parówki|Frankfurters|Сосиски|parowki;parowki berlinki;berlinki;sokoliki;сосиски|
kabanosy|meat|g|100|Kabanosy|Kabanos sausages|Кабаносы|kabanosy;kabanos;кабаносы|
kielbasa_slaska|meat|g|400|Kiełbasa śląska|Silesian sausage|Колбаса силезская|kielbasa slaska;kielb slaska|sausage
kielbasa_krakowska|meat|g|150|Kiełbasa krakowska|Krakowska sausage|Колбаса краковская|krakowska;kielbasa krakowska;колбаса|
kielbasa_biala|meat|g|500|Biała kiełbasa|White sausage|Белая колбаса|biala kielbasa;kielbasa biala|
salami|meat|g|100|Salami|Salami|Салями|salami;салями|
boczek|meat|g|200|Boczek wędzony|Smoked bacon|Бекон|boczek;bekon;бекон;грудинка|
pasztet|meat|g|155|Pasztet|Pâté|Паштет|pasztet;паштет|
schab|meat|g|1000|Schab wieprzowy|Pork loin|Свиная корейка|schab;корейка|pork_shoulder
karkowka|meat|g|1000|Karkówka|Pork neck|Свиная шейка|karkowka;шейка|pork_shoulder
zeberka|meat|g|1000|Żeberka wieprzowe|Pork ribs|Свиные рёбра|zeberka;рёбрышки|
wolowina|meat|g|500|Wołowina gulaszowa|Beef for stew|Говядина|wolowina;gulasz wolowy;говядина|
mielone_wieprz|meat|g|500|Mięso mielone wieprzowe|Minced pork|Свиной фарш|mielone wieprzowe;mieso mielone;фарш|mince_pork_beef
indyk_filet|meat|g|500|Filet z indyka|Turkey breast|Филе индейки|filet z indyka;piers indyka;индейка|
kurczak_caly|meat|g|1500|Kurczak cały|Whole chicken|Курица целая|kurczak caly;tuszka;курица|
kurczak_skrzydla|meat|g|1000|Skrzydełka z kurczaka|Chicken wings|Куриные крылья|skrzydelka;крылья|
watrobka|meat|g|500|Wątróbka drobiowa|Chicken liver|Куриная печень|watrobka;печень|
szynka_plastry|meat|g|150|Szynka w plastrach|Sliced ham|Ветчина в нарезке|szynka plastry;szynka konserwowa;ветчина|ham
poledwica|meat|g|150|Polędwica sopocka|Smoked pork loin|Копчёная вырезка|poledwica;sopocka|ham
sledz|fish|g|250|Śledź w oleju / filety|Herring|Сельдь|sledz;sledzie;matjas;сельдь;селёдка|
makrela|fish|g|300|Makrela wędzona|Smoked mackerel|Скумбрия копчёная|makrela;скумбрия|
losos_wedzony|fish|g|100|Łosoś wędzony|Smoked salmon|Копчёный лосось|losos wedzony;лосось копчёный|salmon
paluszki_krabowe|fish|g|200|Paluszki krabowe|Crab sticks|Крабовые палочки|paluszki surimi;paluszki krabowe;крабовые палочки|
krewetki|fish|g|250|Krewetki|Prawns|Креветки|krewetki;креветки|
chleb_tostowy|bakery|g|500|Chleb tostowy|Toast bread|Тостовый хлеб|chleb tostowy;тостовый хлеб|bread
chleb_zytni|bakery|g|500|Chleb żytni|Rye bread|Ржаной хлеб|chleb zytni;razowiec;ржаной хлеб|bread
bulki|bakery|pcs|1|Bułka pszenna|Bread roll|Булочка|bulka;kajzerka;grahamka;булочка|
bagietka|bakery|pcs|1|Bagietka|Baguette|Багет|bagietka;багет|
rogal|bakery|pcs|1|Rogal / croissant|Croissant|Круассан|rogal;croissant;rogalik;круассан|
paczek|bakery|pcs|1|Pączek|Doughnut|Пончик|paczek;donut;пончик|
drozdzowka|bakery|pcs|1|Drożdżówka|Sweet bun|Сдобная булка|drozdzowka;сдоба|
wafle_ryzowe|bakery|g|130|Wafle ryżowe|Rice cakes|Рисовые хлебцы|wafle ryzowe;хлебцы|
pieczywo_chrupkie|bakery|g|150|Pieczywo chrupkie|Crispbread|Хлебцы|pieczywo chrupkie;wasa;хлебцы|
platki_kukurydziane|cereals|g|500|Płatki kukurydziane|Cornflakes|Кукурузные хлопья|platki kukurydziane;corn flakes;хлопья|
musli|cereals|g|500|Musli / granola|Muesli / granola|Мюсли|musli;granola;мюсли|oats
platki_czekoladowe|cereals|g|450|Płatki czekoladowe|Chocolate cereal|Шоколадные хлопья|nesquik;cini minis;platki czekoladowe|
kasza_jaglana|cereals|g|400|Kasza jaglana|Millet groats|Пшено|kasza jaglana;пшено|millet
ryz_basmati|cereals|g|1000|Ryż basmati|Basmati rice|Рис басмати|ryz basmati;basmati|rice
ryz_jasminowy|cereals|g|1000|Ryż jaśminowy|Jasmine rice|Рис жасмин|ryz jasminowy|rice
ryz_brazowy|cereals|g|400|Ryż brązowy|Brown rice|Бурый рис|ryz brazowy|rice
makaron_spaghetti|cereals|g|500|Makaron spaghetti|Spaghetti|Спагетти|spaghetti;makaron spaghetti;спагетти|pasta
makaron_penne|cereals|g|500|Makaron penne / świderki|Penne / fusilli|Макароны|penne;swiderki;fusilli;makaron;макароны|pasta
makaron_razowy|cereals|g|500|Makaron pełnoziarnisty|Wholegrain pasta|Цельнозерновые макароны|makaron razowy;pelnoziarnisty|pasta
makaron_instant|ready_meals|g|65|Zupka chińska|Instant noodles|Лапша быстрого приготовления|zupka chinska;vifon;kim lan;доширак;лапша|
maka_zytnia|cereals|g|1000|Mąka żytnia|Rye flour|Ржаная мука|maka zytnia|
cukier_puder|cereals|g|400|Cukier puder|Icing sugar|Сахарная пудра|cukier puder|sugar
cukier_trzcinowy|cereals|g|500|Cukier trzcinowy|Cane sugar|Тростниковый сахар|cukier trzcinowy|sugar
drozdze|cereals|g|100|Drożdże|Yeast|Дрожжи|drozdze;дрожжи|
proszek_do_pieczenia|cereals|g|30|Proszek do pieczenia|Baking powder|Разрыхлитель|proszek do pieczenia;разрыхлитель|
cola|drinks|ml|1500|Cola|Cola|Кола|cola;coca cola;coca;pepsi;napoj coca;кола;кока кола;кока-кола;пепси|
napoj_gazowany|drinks|ml|1500|Napój gazowany|Soft drink|Газировка|napoj gazowany;fanta;sprite;7up;mirinda;oranzada;газировка;лимонад|
woda_niegaz|drinks|ml|1500|Woda niegazowana|Still water|Вода негазированная|woda niegazowana;woda zrodlana;woda;cisowianka;zywiec zdroj;вода|
woda_gaz|drinks|ml|1500|Woda gazowana|Sparkling water|Газированная вода|woda gazowana;woda mineralna;минеральная вода|
sok_pomaranczowy|drinks|ml|1000|Sok pomarańczowy|Orange juice|Апельсиновый сок|sok pomaranczowy;сок апельсиновый|
sok_jablkowy|drinks|ml|1000|Sok jabłkowy|Apple juice|Яблочный сок|sok jablkowy;сок яблочный|
sok_multiwitamina|drinks|ml|1000|Sok / nektar owocowy|Fruit juice / nectar|Сок / нектар|sok;nektar;tymbark;hortex;кубус;сок|
napoj_izotoniczny|drinks|ml|750|Napój izotoniczny|Sports drink|Изотоник|izotonik;oshee;powerade|
energetyk|drinks|ml|250|Napój energetyczny|Energy drink|Энергетик|energetyk;red bull;tiger;monster;black;энергетик|
herbata_czarna|drinks|g|100|Herbata czarna|Black tea|Чёрный чай|herbata;lipton;saga;minutka;чай|
herbata_owocowa|drinks|g|40|Herbata owocowa / zielona|Fruit / green tea|Фруктовый / зелёный чай|herbata owocowa;herbata zielona;зелёный чай|
kawa_mielona|drinks|g|250|Kawa mielona|Ground coffee|Молотый кофе|kawa mielona;kawa;jacobs;tchibo;lavazza;кофе|
kawa_ziarnista|drinks|g|1000|Kawa ziarnista|Coffee beans|Кофе в зёрнах|kawa ziarnista;кофе в зернах|
kawa_rozpuszczalna|drinks|g|100|Kawa rozpuszczalna|Instant coffee|Растворимый кофе|kawa rozpuszczalna;nescafe;растворимый кофе|
kakao_napoj|drinks|g|300|Kakao rozpuszczalne|Cocoa drink|Какао-напиток|nesquik kakao;kakao rozpuszczalne|
piwo|alcohol|ml|500|Piwo|Beer|Пиво|piwo;tyskie;zywiec;lech;harnas;пиво|
piwo_bezalk|drinks|ml|500|Piwo bezalkoholowe|Alcohol-free beer|Безалкогольное пиво|piwo 0;piwo bezalkoholowe;0,0%|
wino|alcohol|ml|750|Wino|Wine|Вино|wino;вино|
wodka|alcohol|ml|500|Wódka|Vodka|Водка|wodka;водка|
czekolada|sweets|g|100|Czekolada|Chocolate|Шоколад|czekolada;milka;wedel;wawel;шоколад|
baton|sweets|g|50|Baton|Chocolate bar|Шоколадный батончик|baton;snickers;mars;twix;prince polo;батончик|
cukierki|sweets|g|200|Cukierki|Sweets / candies|Конфеты|cukierki;krowki;michalki;ptasie mleczko;merci;raffaello;конфеты;птичье молоко|
zelki|sweets|g|200|Żelki|Jelly sweets|Мармелад|zelki;haribo;мармелад|
ciastka|sweets|g|200|Ciastka / herbatniki|Biscuits / cookies|Печенье|ciastka;herbatniki;petitki;delicje;oreo;печенье|
wafelki|sweets|g|150|Wafelki|Wafers|Вафли|wafelki;wafle;knoppers;вафли|
ciasto|sweets|g|500|Ciasto|Cake|Торт / пирог|ciasto;sernik;szarlotka;babka;торт|
budyn|sweets|g|40|Budyń / kisiel|Pudding / jelly|Пудинг / кисель|budyn;kisiel;galaretka;кисель|
dzem|sweets|g|280|Dżem / konfitura|Jam|Варенье / джем|dzem;konfitura;powidla;джем;варенье|
krem_czekoladowy|sweets|g|400|Krem czekoladowy|Chocolate spread|Шоколадная паста|nutella;krem czekoladowy;nutella;нутелла|
chipsy|snacks|g|130|Chipsy|Crisps|Чипсы|chipsy;lays;crunchips;pringles;чипсы|
paluszki|snacks|g|200|Paluszki słone|Pretzel sticks|Солёные палочки|paluszki;lajkonik|
orzeszki_ziemne|snacks|g|150|Orzeszki ziemne|Peanuts|Арахис|orzeszki;orzeszki ziemne;арахис|
pestki_slonecznika|snacks|g|100|Pestki słonecznika / dyni|Sunflower / pumpkin seeds|Семечки|pestki;slonecznik;семечки|
bakalie|snacks|g|200|Bakalie / suszone owoce|Dried fruit|Сухофрукты|bakalie;rodzynki;zurawina suszona;daktyle;сухофрукты;изюм|
popcorn|snacks|g|90|Popcorn|Popcorn|Попкорн|popcorn;попкорн|
ketchup|condiments|g|480|Ketchup|Ketchup|Кетчуп|ketchup;pudliszki;kotlin;heinz;кетчуп|
majonez|condiments|g|400|Majonez|Mayonnaise|Майонез|majonez;kielecki;winiary majonez;майонез|
musztarda|condiments|g|180|Musztarda|Mustard|Горчица|musztarda;горчица|
chrzan|condiments|g|180|Chrzan|Horseradish|Хрен|chrzan;хрен|
sos_pomidorowy|condiments|g|500|Sos do makaronu|Pasta sauce|Соус для пасты|sos pomidorowy;sos do spaghetti;dolmio;соус|canned_tomatoes
passata|condiments|g|500|Passata pomidorowa|Passata|Томатное пюре|passata;przecier|tomato_paste
ocet|condiments|ml|500|Ocet|Vinegar|Уксус|ocet;уксус|
miod_lipowy|condiments|g|400|Miód|Honey|Мёд|miod lipowy;miod wielokwiatowy;мёд|honey
kostka_rosolowa|condiments|g|60|Kostki rosołowe / bulion|Stock cubes|Бульонные кубики|kostka rosolowa;bulion;knorr;бульон|
przyprawa_uniwersalna|spices|g|200|Przyprawa uniwersalna (Vegeta)|All-purpose seasoning|Универсальная приправа|vegeta;kucharek;przyprawa;приправа|
ziele_angielskie|spices|g|15|Ziele angielskie / liść laurowy|Allspice / bay leaf|Душистый перец / лавровый лист|ziele angielskie;lisc laurowy;лавровый лист|
czosnek_granulowany|spices|g|20|Czosnek granulowany|Garlic granules|Сушёный чеснок|czosnek granulowany|
fasolka_konserwowa|canned|g|415|Fasolka po bretońsku / w sosie|Baked beans|Фасоль в томате|fasolka po bretonsku;baked beans;fasola heinz;fasolka w sosie pomidorowym|
groszek_konserwowy|canned|g|400|Groszek konserwowy|Canned peas|Консервированный горошек|groszek konserwowy;горошек|frozen_peas
ogorki_konserwowe|canned|g|900|Ogórki konserwowe|Pickled gherkins|Маринованные огурцы|ogorki konserwowe;корнишоны|pickled_cucumbers
koncentrat|canned|g|200|Koncentrat pomidorowy|Tomato paste|Томатная паста|koncentrat;томатная паста|tomato_paste
mielonka|canned|g|300|Konserwa mięsna / mielonka|Canned meat|Мясные консервы|mielonka;konserwa;tuszonka;luncheon meat;szynka konserwowa w puszce;тушёнка|
pomidory_suszone|canned|g|280|Pomidory suszone|Sun-dried tomatoes|Вяленые томаты|pomidory suszone|
gotowe_danie|ready_meals|g|400|Danie gotowe (słoik / tacka)|Ready meal|Готовое блюдо|danie gotowe;flaki;golabki;bigos;gulasz;готовое блюдо|
zupa_instant|ready_meals|g|60|Zupa w proszku / kubek|Instant soup|Суп быстрого приготовления|zupa;goracy kubek;zupa w proszku|
salatka_gotowa|ready_meals|g|250|Sałatka gotowa|Ready salad|Готовый салат|salatka;surowka;салат|
hummus|ready_meals|g|200|Hummus|Hummus|Хумус|hummus;хумус|chickpeas_canned
jablka_kg|fruit|g|1000|Jabłka luz|Apples (loose)|Яблоки (на вес)|jablka luz;jablko|apple
banany_kg|fruit|g|1000|Banany luz|Bananas (loose)|Бананы (на вес)|banany luz;banan|banana
mandarynki|fruit|g|1000|Mandarynki|Mandarins|Мандарины|mandarynki;klementynki;мандарины|
winogrona|fruit|g|500|Winogrona|Grapes|Виноград|winogrona;виноград|
kiwi|fruit|pcs|1|Kiwi|Kiwi|Киви|kiwi;киви|
ananas|fruit|pcs|1|Ananas|Pineapple|Ананас|ananas;ананас|
arbuz|fruit|g|1000|Arbuz / melon|Watermelon / melon|Арбуз / дыня|arbuz;melon;арбуз;дыня|
truskawki|fruit|g|500|Truskawki świeże|Fresh strawberries|Клубника|truskawki swieze;клубника|
borowki|fruit|g|125|Borówki świeże|Fresh blueberries|Голубика|borowki;borowka amerykanska;голубика|
cytryny|fruit|pcs|1|Cytryny / limonki|Lemons / limes|Лимоны / лаймы|limonka;лайм|lemon
ziemniaki_kg|vegetables|g|1000|Ziemniaki luz|Potatoes (loose)|Картофель (на вес)|ziemniaki luz;ziemniaki mlode;картошка|potatoes
pomidory_kg|vegetables|g|1000|Pomidory luz|Tomatoes (loose)|Помидоры (на вес)|pomidory luz;pomidor malinowy;pomidorki koktajlowe;черри|tomato
ogorek_kg|vegetables|g|1000|Ogórki luz|Cucumbers (loose)|Огурцы (на вес)|ogorki luz;ogorek szklarniowy|cucumber
papryka_kg|vegetables|g|1000|Papryka luz|Peppers (loose)|Перец (на вес)|papryka czerwona luz;papryka zolta|bell_pepper
cebula_kg|vegetables|g|1000|Cebula luz|Onions (loose)|Лук (на вес)|cebula luz;cebula czerwona|onion
marchew_kg|vegetables|g|1000|Marchew luz|Carrots (loose)|Морковь (на вес)|marchew luz|carrot
salata_mix|vegetables|g|150|Mix sałat / rukola|Salad mix / rocket|Салатная смесь / руккола|rukola;mix salat;roszponka;руккола|lettuce
pieczarki_kg|vegetables|g|500|Pieczarki|Mushrooms|Шампиньоны|pieczarki;шампиньоны|mushrooms
kapusta_pekinska|vegetables|pcs|1|Kapusta pekińska|Napa cabbage|Пекинская капуста|kapusta pekinska;пекинская капуста|
rzodkiew|vegetables|g|100|Rzodkiewki (pęczek)|Radishes (bunch)|Редис (пучок)|rzodkiewka pek|radish
koperek_pek|vegetables|pcs|1|Koperek / natka (pęczek)|Dill / parsley (bunch)|Укроп / петрушка (пучок)|koperek pek;natka pek|dill
mrozone_owoce|frozen|g|450|Owoce mrożone|Frozen fruit|Замороженные фрукты|owoce mrozone;truskawki mrozone|frozen_berries
olej_slonecznikowy|condiments|ml|1000|Olej słonecznikowy|Sunflower oil|Подсолнечное масло|olej slonecznikowy;подсолнечное масло|oil
oliwa_extra|condiments|ml|500|Oliwa extra virgin|Extra virgin olive oil|Оливковое масло|oliwa z oliwek;oliwa extra|olive_oil
mleko_skondensowane|dairy|g|500|Mleko skondensowane|Condensed milk|Сгущёнка|mleko skondensowane;сгущенка;сгущёнка|
twarog_tlusty|dairy|g|250|Twaróg tłusty|Full-fat curd cheese|Творог жирный|twarog tlusty;творог|twarog
twarog_chudy|dairy|g|250|Twaróg chudy|Low-fat curd cheese|Творог обезжиренный|twarog chudy|twarog
smietana_kwasna|dairy|g|200|Śmietana 30% kwaśna|Sour cream 30%|Сметана 30%|smietana 30|sour_cream
karma_kot|household|g|400|Karma dla kota|Cat food|Корм для кошек|karma kot;karma mk;karma dla kota;whiskas;felix;sheba;kitekat;корм для кошек|
karma_pies|household|g|1000|Karma dla psa|Dog food|Корм для собак|karma pies;pedigree;корм для собак|
papier_toaletowy|household|pcs|8|Papier toaletowy|Toilet paper|Туалетная бумага|papier toaletowy;туалетная бумага|
reczniki_papierowe|household|pcs|2|Ręczniki papierowe|Paper towels|Бумажные полотенца|reczniki papierowe;бумажные полотенца|
chusteczki|household|pcs|10|Chusteczki|Tissues|Салфетки|chusteczki;салфетки|
plyn_naczynia|household|ml|900|Płyn do naczyń|Washing-up liquid|Средство для посуды|plyn do naczyn;ludwik;fairy;средство для посуды|
proszek_pranie|household|g|1500|Proszek / żel do prania|Laundry detergent|Стиральный порошок|proszek do prania;zel do prania;kapsulki;стиральный порошок|
tabletki_zmywarka|household|pcs|40|Tabletki do zmywarki|Dishwasher tablets|Таблетки для посудомойки|tabletki do zmywarki;finish|
worki_smieci|household|pcs|20|Worki na śmieci|Bin bags|Мешки для мусора|worki na smieci;мешки для мусора|
torba|household|pcs|1|Torba na zakupy|Shopping bag|Пакет|torba;torba papierowa;reklamowka;пакет|
mydlo|household|ml|500|Mydło / żel pod prysznic|Soap / shower gel|Мыло / гель для душа|mydlo;zel pod prysznic;мыло;гель для душа|
szampon|household|ml|400|Szampon|Shampoo|Шампунь|szampon;шампунь|
pasta_zeby|household|ml|75|Pasta do zębów|Toothpaste|Зубная паста|pasta do zebow;зубная паста|
zwirek|household|g|3800|Żwirek dla kota|Cat litter|Наполнитель для кошачьего туалета|zwirek;zwir silikonowy;zwirek silikonowy;zwir dla kota;наполнитель|
karma_mokra|household|g|85|Karma mokra (saszetka)|Wet pet food (pouch)|Влажный корм (пауч)|saszetka;karma mokra;karma w saszetce|
kebab|eating_out|pcs|1|Kebab / tortilla na wynos|Kebab / wrap (takeaway)|Кебаб / шаурма|kebab;srednia tortilla;duza tortilla;mala tortilla;kebab w tortilli;kebab w bulce;doner;шаурма;кебаб|
pizza_lokal|eating_out|pcs|1|Pizza w lokalu|Pizza (restaurant)|Пицца в заведении|pizza srednia;pizza duza;pizza mala|
burger|eating_out|pcs|1|Burger / zestaw|Burger / meal deal|Бургер / комбо|burger;cheeseburger;zestaw;frytki male;frytki duze;бургер|
kawa_wynos|eating_out|pcs|1|Kawa na wynos|Coffee to go|Кофе с собой|cappuccino;latte;americano;espresso;flat white;kawa duza;kawa mala;капучино;латте;кофе с собой|
obiad_lokal|eating_out|pcs|1|Obiad / danie w lokalu|Meal at a restaurant|Обед в заведении|obiad;zestaw obiadowy;danie dnia;zupa dnia;обед|
oplata_opakowanie|eating_out|pcs|1|Opakowanie / kubek (opłata)|Packaging / cup fee|Упаковка / стакан (сбор)|opakowanie;kubek sup;kubek;oplata za opakowanie;pojemnik|
pieluchy|baby|pcs|50|Pieluchy|Nappies|Подгузники|pieluchy;pampers;dada;подгузники|
kaszka_dziecieca|baby|g|200|Kaszka dla dzieci|Baby cereal|Детская каша|kaszka;bobovita;детская каша|
sloik_dzieciecy|baby|g|190|Słoiczek dla dzieci|Baby food jar|Детское пюре|sloiczek;gerber;hipp;детское пюре|
"""


def build() -> list[dict]:
    items = []
    seen = set()
    for line in ROWS.strip().splitlines():
        code, cat, unit, pkg, pl, en, ru, aliases, ing = (x.strip() for x in line.split("|"))
        assert code not in seen, code
        assert unit in ("g", "ml", "pcs"), code
        seen.add(code)
        items.append(
            {
                "code": code,
                "category": cat,
                "unit": unit,
                "package": int(pkg),
                "names": {"pl": pl, "en": en, "ru": ru},
                "aliases": [a for a in aliases.split(";") if a],
                "ingredient": ing or None,
            }
        )
    return items


def main() -> None:
    import csv

    ingredients = {r["code"] for r in csv.DictReader((ROOT / "data/seeds/ingredients.csv").open(encoding="utf-8"))}
    items = build()
    for i in items:
        assert i["ingredient"] in (None, *ingredients), (i["code"], i["ingredient"])
    doc = {"format": 1, "note": "Generic grocery products (no prices). Source: scripts/generic_products_source.py", "items": items}
    text = json.dumps(doc, ensure_ascii=False, separators=(",", ":"))
    (ROOT / "data/seeds/generic_products.json").write_text(text + "\n", encoding="utf-8")
    (ROOT / "apps/mobile/assets/catalog/products.json").write_text(text + "\n", encoding="utf-8")
    print(f"{len(items)} generic products ({sum(1 for i in items if i['ingredient'])} linked to ingredients)")


if __name__ == "__main__":
    main()
