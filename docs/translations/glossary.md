# Glossary of the interface translations

The words every translation of `AzerothThreatwarden/Locales/` and `AzerothThreatwarden_Reports/Locales/` writes the same way in every key
([SPEC-08 §11.3](../specs/SPEC-08-quality-probe-release.md#113-come-si-traduce), [SPEC-09 Q122](../specs/SPEC-09-risks-open-questions.md),
[ADR 0029](../adr/0029-each-interface-language-draws-with-a-font-that-covers-its-script.md)). Each translation step of
[M19](../roadmap/M19-translations.md) adds the column of its languages; a native speaker who corrects a file corrects
this page too. How to write a translation: the wiki page
[Translating](https://github.com/Finland6738/azeroth-threatwarden/wiki/Translating).

## Names that stay in English

In every language, as in Italian: they are names, and the manual (English only,
[ADR 0028](../adr/0028-the-wiki-is-in-english-only.md)) uses them as titles, so a player finds a page with the word on
screen.

| Name | What it is |
|---|---|
| *Azeroth Threatwarden*, *Threatwarden* | the addon (`ADDON_TITLE`, `WINDOW_TITLE`, `WINDOW_TITLE_COMPACT`) |
| *Plateswarden* | its nameplates module |
| *Vigilwarden* | its module of comforts (`VIGIL_TITLE`, M20.3) |
| *Nebula*, *Aurora*, *Warden* | the three themes (`THEME_*`) |
| *Coach* | the advice of the addon |
| *Dungeon Focus* | the list of the mobs of a pull |
| *Threat Timeline* | the chart of a fight |
| *Threat Replay* | the replay of a recorded fight |

## One word per language

Each of these is **one** word in a language, the same in every key that uses it. *Threat* and *aggro* are written as
the players of that language say them (often in English, as in Italian); the roles as the game client of that language
writes them. German, French, Spanish and Portuguese came with M19.4, Russian, Ukrainian, Greek, Vietnamese and
Indonesian with M19.5 (in a second table of each section), Simplified Chinese, Traditional Chinese, Korean and Japanese
with M19.6 (in a third), Polish, Czech, Romanian, Hungarian and Turkish with M19.7 (in a fourth), Dutch, Swedish,
Danish, Norwegian (bokmål) and Finnish with M19.8 (in a fifth): machine-translated, waiting for a native speaker.

| Term | Keys | English | Italian | German | French | Spanish | Portuguese |
|---|---|---|---|---|---|---|---|
| threat | `TIP_THREAT`, `SORT_*`, `COACH_*`… | threat | threat | Bedrohung | menace | amenaza | ameaça |
| aggro | `TIP_AGGRO`, `TIP_YOU_AGGRO`, `COACH_SHORT_AGGRO`… | aggro | aggro | Aggro | aggro | aggro | aggro |
| tank | `ROLE_TANK`, `MARK_TANK` | Tank | Tank | Tank | Tank | Tanque | Tanque |
| healer | `ROLE_HEALER`, `MARK_HEALER` | Healer, Heal | Guaritore, Cura | Heiler | Soigneur, Soin | Sanador | Curandeiro, Cura |
| damage dealer | `ROLE_DAMAGER`, `MARK_DPS` | Damage, DPS | Danni, DPS | Schaden, DPS | Dégâts, DPS | Daño, DPS | Dano, DPS |

| Term | English | Russian | Ukrainian | Greek | Vietnamese | Indonesian |
|---|---|---|---|---|---|---|
| threat | threat | угроза | загроза | απειλή | threat | ancaman |
| aggro | aggro | агро | агро | aggro | aggro | aggro |
| tank | Tank | Танк | Танк | Tank | Tank | Tank |
| healer | Healer, Heal | Лекарь, Хил | Цілитель, Хіл | Θεραπευτής, Θερ. | Hồi máu, Hồi | Penyembuh, Heal |
| damage dealer | Damage, DPS | Урон, DPS | Шкода, DPS | Ζημιά, DPS | Sát thương, DPS | Penyerang, DPS |

| Term | English | Chinese (Simplified) | Chinese (Traditional) | Korean | Japanese |
|---|---|---|---|---|---|
| threat | threat | 仇恨 | 仇恨 | 위협 | ヘイト |
| aggro | aggro | 仇恨 (拿到仇恨) | 仇恨 (拿到仇恨) | 어그로 | タゲ |
| tank | Tank | 坦克 | 坦克 | 방어 전담, 탱커 | タンク |
| healer | Healer, Heal | 治疗者, 治疗 | 治療者, 治療 | 치유 전담, 힐러 | ヒーラー |
| damage dealer | Damage, DPS | 伤害输出, DPS | 傷害輸出, DPS | 공격 전담, 딜러 | アタッカー, DPS |

| Term | English | Polish | Czech | Romanian | Hungarian | Turkish |
|---|---|---|---|---|---|---|
| threat | threat | zagrożenie | hrozba | amenințare | fenyegetés | tehdit |
| aggro | aggro | aggro | aggro | aggro | aggro | aggro |
| tank | Tank | Tank | Tank | Tank | Tank | Tank |
| healer | Healer, Heal | Uzdrowiciel, Heal | Léčitel, Heal | Vindecător, Heal | Gyógyító, Heal | Şifacı, Şifa |
| damage dealer | Damage, DPS | Obrażenia, DPS | Poškození, DPS | Daune, DPS | Sebzés, DPS | Hasar, DPS |

| Term | English | Dutch | Swedish | Danish | Norwegian | Finnish |
|---|---|---|---|---|---|---|
| threat | threat | dreiging | hot | trussel | trussel | uhka |
| aggro | aggro | aggro | aggro | aggro | aggro | aggro |
| tank | Tank | Tank | Tank | Tank | Tank | Tankki |
| healer | Healer, Heal | Genezer, Heal | Helare, Heal | Helbreder, Heal | Helbreder, Heal | Parantaja, Heal |
| damage dealer | Damage, DPS | Schade, DPS | Skada, DPS | Skade, DPS | Skade, DPS | Vahinko, DPS |

The register: German *du*, French *tu*, Spanish *tú* (one neutral file, also for `esMX`), Brazilian Portuguese *você*
(also for `ptPT`); Russian *ты*, Ukrainian *ти*, Greek *εσύ*, Vietnamese *bạn*, Indonesian *kamu*. A mob is *моб*
in Russian and Ukrainian, *mob* in Greek and Indonesian, *quái* in Vietnamese; Vietnamese is written in precomposed
letters (Unicode NFC).

M19.6: Chinese says *你* (both files), Korean the polite *합니다* form of its game clients, Japanese *です・ます*.
Chinese players say *仇恨* for both threat and aggro: aggro is *拿到仇恨* (to take it) and *仇恨丢失* / *仇恨失去* (aggro
lost); Japanese players say *ヘイト* for threat and *タゲ* (target) for aggro, so *Aggro lost* is *タゲ移り*. The roles
are the client's words (*방어 전담*, *치유 전담*, *공격 전담* in Korean, *坦克*, *治疗者*, *伤害输出* in Chinese); the
marks of a row take the short forms players use (*탱커*, *힐러*, *딜러*). A mob is *怪物* in Chinese, *몹* in Korean, *モブ* in
Japanese; a pull is *拉怪* / *풀링* / *プル*. `zhTW.lua` is written for Taiwan, not converted: *視窗*, *設定*,
*資料*, *名條* (nameplate), *專注目標* (focus), *門檻* (threshold), *可信度* (confidence), *重播* (replay). Chinese and
Korean are drawn with the game's font, so they hold only Han or hangul, CJK punctuation, full-width forms, ASCII and
Latin-1 (`tools/check_fonts.py`): the minus of `MARK_DOWN` is the ASCII hyphen there, and no Korean string has a Han
character. Chinese and Japanese use full-width punctuation (*，。：（）*), Korean the ASCII one.

M19.7: Polish *ty*, Czech *ty*, Romanian *tu*, Hungarian *te*, Turkish *sen*. None of the five has a game client, so
they are chosen in the *Language* card. A mob is *mob* and a pull *pull* in all five, as their players say; a pet is
*pupil*, *mazlíček*, *animal*, *kisállat*, *evcil*. Hungarian and Turkish add case endings to a word, which a name
filled in by the addon (`%s`) cannot take: their sentences put the name after a colon or where no ending is needed
(*A mob nála van: %s*, *Mob onda: %s*). The quotes are the ASCII `"`, since Outfit has no `„`. Romanian writes `ș ț`
with the comma below (U+0219, U+021B), never `ş ţ`, and is drawn with Noto Sans; Turkish writes its capitals itself,
with the dotted `İ` (*GÜVENLİ*, *BİLİNMİYOR*). Orbitron lacks letters of Polish, Czech, Hungarian and Turkish, so their
window titles are drawn in Outfit SemiBold (`Theme.DISPLAY_FALLBACK`). Seconds are *s* everywhere but Turkish
*sn* in sentences; the *Pull in* cell keeps `~%d s` in Hungarian and Turkish, where *mp* and *sn* do not fit.

M19.8: Dutch *je*, Swedish, Danish and Norwegian *du*, Finnish *sinä*. None of the five has a game client, so they are
chosen in the *Language* card; Norwegian is bokmål (`nbNO`). A mob is *mob* (Finnish *mobi*) and a pull *pull* (Finnish
*pulli*, the *Pull* cell and *Pull · %d* stay *Pull*); a pet is *huisdier*, *husdjur*, *kæledyr*, *kjæledyr*,
*lemmikki*. The Dutch warning state is *LET OP* (*WAARSCHUWING* does not fit the badge), and the threshold *Let op*.
Finnish adds case endings to a word, which a name filled in by the addon (`%s`) cannot take: its sentences keep the
name as the subject or after a colon (*%s pitää mobia*, *Mobi kimpussa: %s*). Orbitron lacks `ø`, so the window titles
of Danish and Norwegian are drawn in Outfit SemiBold (`Theme.DISPLAY_FALLBACK`); Dutch, Swedish and Finnish keep
Orbitron. The narrow places: the compact tabs are *Rapport* in Dutch, *Alternativ* in Swedish, *Opsætning* in Danish,
*Oppsett* in Norwegian and *Seuranta*, *Raportit*, *Asetukset* in Finnish, so that the three fit the 220 points; the
reason at the right of a plate is *Ingen enh.*, *Geen eenh.*, *Ei yksikk.*.

M24.3, the chat message of the crowd control announcement (`CC_*`): the short *CC* stays *CC* in every language but English,
which writes it out, because players of every language read it; it is never only *under control*, which would say the
opposite. The types are adjectives where the language has one form for the player (*stordito*, *betäubt*, as the other texts),
nouns in Russian, Ukrainian, Greek, Polish, Czech, Hungarian and Turkish (*оглушение*, *ogłuszenie*). The Japanese words keep to
the characters the addon's font has (*フィアー*, *コンフューズ*).

### The reliability categories ([ADR 0003](../adr/0003-data-reliability-categories.md))

| Category | Key | English | Italian | German | French | Spanish | Portuguese |
|---|---|---|---|---|---|---|---|
| detected | `CAT_DETECTED` | detected | rilevato | erkannt | détecté | detectado | detectado |
| calculated | `CAT_CALCULATED` | calculated | calcolato | berechnet | calculé | calculado | calculado |
| estimated | `CAT_ESTIMATED` | estimated | stimato | geschätzt | estimé | estimado | estimado |
| predicted | `CAT_PREDICTED` | predicted | previsto | vorhergesagt | prédit | previsto | previsto |
| hypothesis | `CAT_HYPOTHESIS` | hypothesis | ipotesi | Hypothese | hypothèse | hipótesis | hipótese |
| unknown | `CAT_UNKNOWN` | unknown | sconosciuto | unbekannt | inconnu | desconocido | desconhecido |

| Category | English | Russian | Ukrainian | Greek | Vietnamese | Indonesian |
|---|---|---|---|---|---|---|
| detected | detected | обнаружено | виявлено | ανιχνευμένο | phát hiện | terdeteksi |
| calculated | calculated | рассчитано | обчислено | υπολογισμένο | tính toán | terhitung |
| estimated | estimated | оценено | оцінено | εκτιμώμενο | ước tính | diperkirakan |
| predicted | predicted | предсказано | передбачено | προβλεπόμενο | dự đoán | diprediksi |
| hypothesis | hypothesis | гипотеза | гіпотеза | υπόθεση | giả thuyết | hipotesis |
| unknown | unknown | неизвестно | невідомо | άγνωστο | không rõ | tidak diketahui |

| Category | English | Chinese (Simplified) | Chinese (Traditional) | Korean | Japanese |
|---|---|---|---|---|---|
| detected | detected | 检测 | 偵測 | 감지 | 検出 |
| calculated | calculated | 计算 | 計算 | 계산 | 計算 |
| estimated | estimated | 估算 | 估計 | 추정 | 推定 |
| predicted | predicted | 预测 | 預測 | 예측 | 予測 |
| hypothesis | hypothesis | 假设 | 假設 | 가설 | 仮説 |
| unknown | unknown | 未知 | 未知 | 알 수 없음 | 不明 |

| Category | English | Polish | Czech | Romanian | Hungarian | Turkish |
|---|---|---|---|---|---|---|
| detected | detected | wykryte | zjištěno | detectat | észlelt | algılandı |
| calculated | calculated | obliczone | vypočteno | calculat | számított | hesaplandı |
| estimated | estimated | szacowane | odhadnuto | estimat | becsült | tahmini |
| predicted | predicted | prognozowane | předpovězeno | prezis | előrejelzett | öngörüldü |
| hypothesis | hypothesis | hipoteza | hypotéza | ipoteză | feltevés | varsayım |
| unknown | unknown | nieznane | neznámé | necunoscut | ismeretlen | bilinmiyor |

| Category | English | Dutch | Swedish | Danish | Norwegian | Finnish |
|---|---|---|---|---|---|---|
| detected | detected | waargenomen | avläst | registreret | registrert | havaittu |
| calculated | calculated | berekend | beräknad | beregnet | beregnet | laskettu |
| estimated | estimated | geschat | uppskattad | anslået | anslått | arvioitu |
| predicted | predicted | voorspeld | förutsagd | forudsagt | forutsagt | ennustettu |
| hypothesis | hypothesis | hypothese | hypotes | hypotese | hypotese | hypoteesi |
| unknown | unknown | onbekend | okänd | ukendt | ukjent | tuntematon |

### The states of the threat

Written in capitals in the file (the addon never changes the case of a translated text, SPEC-08 LOC-09); they must fit
the state badge (the tests measure them). The same words, not in capitals, name the thresholds (*Warning threshold*,
*Danger from 90 %*). In Portuguese the unknown state is *INDEFINIDO*: *DESCONHECIDO* does not fit the badge; in
Indonesian it is *TAK JELAS* (unclear), since *TIDAK DIKETAHUI* does not fit either. A threshold named inside a sentence
is in quotes in Russian and Ukrainian (*порог «Опасно»*).

| State | Key | English | Italian | German | French | Spanish | Portuguese |
|---|---|---|---|---|---|---|---|
| safe | `STATE_SAFE` | SAFE | SICURO | SICHER | SÛR | SEGURO | SEGURO |
| warning | `STATE_WARNING` | WARNING | ATTENZIONE | ACHTUNG | ATTENTION | CUIDADO | ATENÇÃO |
| danger | `STATE_DANGER` | DANGER | PERICOLO | GEFAHR | DANGER | PELIGRO | PERIGO |
| unknown | `STATE_UNKNOWN` | UNKNOWN | SCONOSCIUTO | UNBEKANNT | INCONNU | DESCONOCIDO | INDEFINIDO |

| State | English | Russian | Ukrainian | Greek | Vietnamese | Indonesian |
|---|---|---|---|---|---|---|
| safe | SAFE | БЕЗОПАСНО | БЕЗПЕЧНО | ΑΣΦΑΛΕΣ | AN TOÀN | AMAN |
| warning | WARNING | ВНИМАНИЕ | УВАГА | ΠΡΟΣΟΧΗ | CẢNH BÁO | WASPADA |
| danger | DANGER | ОПАСНО | НЕБЕЗПЕКА | ΚΙΝΔΥΝΟΣ | NGUY HIỂM | BAHAYA |
| unknown | UNKNOWN | НЕИЗВЕСТНО | НЕВІДОМО | ΑΓΝΩΣΤΟ | KHÔNG RÕ | TAK JELAS |

| State | English | Chinese (Simplified) | Chinese (Traditional) | Korean | Japanese |
|---|---|---|---|---|---|
| safe | SAFE | 安全 | 安全 | 안전 | 安全 |
| warning | WARNING | 警告 | 警告 | 경고 | 警告 |
| danger | DANGER | 危险 | 危險 | 위험 | 危険 |
| unknown | UNKNOWN | 未知 | 未知 | 알 수 없음 | 不明 |

| State | English | Polish | Czech | Romanian | Hungarian | Turkish |
|---|---|---|---|---|---|---|
| safe | SAFE | BEZPIECZNIE | BEZPEČNÉ | SIGUR | BIZTONSÁGOS | GÜVENLİ |
| warning | WARNING | UWAGA | VAROVÁNÍ | ATENȚIE | FIGYELEM | UYARI |
| danger | DANGER | ZAGROŻENIE | NEBEZPEČÍ | PERICOL | VESZÉLY | TEHLİKE |
| unknown | UNKNOWN | NIEZNANY | NEZNÁMÝ | NECUNOSCUT | ISMERETLEN | BİLİNMİYOR |

| State | English | Dutch | Swedish | Danish | Norwegian | Finnish |
|---|---|---|---|---|---|---|
| safe | SAFE | VEILIG | SÄKER | SIKKER | TRYGG | TURVASSA |
| warning | WARNING | LET OP | VARNING | ADVARSEL | ADVARSEL | VAROITUS |
| danger | DANGER | GEVAAR | FARA | FARE | FARE | VAARA |
| unknown | UNKNOWN | ONBEKEND | OKÄND | UKENDT | UKJENT | TUNTEMATON |

### The call icons ([SPEC-10 §16.9](../specs/SPEC-10-nameplates.md))

One short word each (at most 60 points on a plate, a Chinese, Japanese or Korean character counting as two Latin
ones), none sounding like another of the list, none the word of one of the game's raid target markers (star, circle,
diamond, triangle, moon, square, cross, skull) or of a classification icon (dragon, eye, crown) in that language.
Where the plain word would sound like another of the list, a close one takes its place: *Fuego* and *Fogo* (fire) for
the flame, since *Llama* and *Chama* sound like *Llave* and *Chave*; *Laub* (foliage) for the leaf, since *Blatt* sounds
like *Blitz*; *Onda* for the Spanish wave, since *Ola* sounds like *Hoja*. M19.5: *Кувалда* (sledgehammer) for the
Russian hammer, since *Молот* begins like *Молния*; *Горн* (bugle) for the Russian horn, since *Рог* sounds like
*Роза*; *Вогонь* (fire) for the Ukrainian flame, whose plain word has an apostrophe; *Φωτιά* (fire) for the Greek
flame, since *Φλόγα* sounds like *Φύλλο*, and *Σάλπιγγα* (trumpet) for the horn, since *Κέρατο* begins like
*Κεραυνός*; *Ρόδο* for the Greek rose (*Τριαντάφυλλο* is too long); *Kèn* for the Vietnamese horn, since *Sừng* sounds
like *Sóng*; *Martil* for the Indonesian hammer, since *Palu* sounds like *Bulu*. A Cyrillic or Greek word starts
with its own capital (the check knows their small letters). M19.6: a Chinese, Korean or Japanese word has no capital;
it is two characters at least and differs from every other of the list in two, counted in characters (`test_locales.lua`).
*高塔* (high tower) for the Chinese tower, *鐵鎚* (iron hammer) in Taiwan; *첨탑* (spire) for the Korean tower and
*눈송이* (snowflake) for the snow, since *눈* is also the eye of the classification icon; Japanese takes the katakana
words its players use (*フレイム*, *ベル*…), with *イナズマ* (lightning) for the bolt, since *ボルト* is a screw.
M19.7: these five have no client, so the plain words of the markers' shapes are kept out. *Grom* (thunder) for the
Polish bolt, since *Piorun* sounds like *Pióro*; *Trąbka*, *Trubka* and *Goarnă* (trumpet, bugle) for the horn, since
*Róg* sounds like *Róża*, *Roh* like *Růže* and *Corn* rhymes with *Turn*; *Mennykő* (thunderbolt) for the Hungarian
bolt, since *Villám* rhymes with *Hullám*, *Bástya* (bastion) for its tower, since *Torony* sounds like *Korona* (the
crown), and *Hópehely* (snowflake) for the snow, since *Hó* sounds like *Hold* (the moon); *Tipi* (blizzard) for the
Turkish snow, since *Kar* is one letter from *Kare* (the square), and *Şimşek* for its bolt, since *Yıldırım* begins
like *Yıldız* (the star). A word may start with an accented capital (*Śnieg*, *Şimşek*, *Çekiç*): the check knows the
small letters of Latin-1 and Latin Extended-A.
M19.8: these five have no client either. *Lur* (the Swedish herald's horn) for the Swedish horn, since *Horn* is one
letter from *Torn* (the tower), and *Flamma*, since *Låga* is close to *Våg* (the wave); *Basun* (trombone) for the
Danish and Norwegian horn, for the same reason; Danish and Norwegian say *Hammer* and *Rose* as English does. *Sarvi*
for the Finnish horn, since *Torvi* is one letter from *Torni* (the tower), and *Kulkunen* (sleigh bell) for its bell,
since *Kello* sounds like *Kallo* (the skull).

| Icon | Key | English | Italian | German | French | Spanish | Portuguese |
|---|---|---|---|---|---|---|---|
| flame | `CALL_ICON_FLAME` | Flame | Fiamma | Flamme | Flamme | Fuego | Fogo |
| wave | `CALL_ICON_WAVE` | Wave | Onda | Welle | Vague | Onda | Onda |
| leaf | `CALL_ICON_LEAF` | Leaf | Foglia | Laub | Feuille | Hoja | Folha |
| bolt | `CALL_ICON_BOLT` | Bolt | Fulmine | Blitz | Foudre | Rayo | Raio |
| bell | `CALL_ICON_BELL` | Bell | Campana | Glocke | Cloche | Campana | Sino |
| key | `CALL_ICON_KEY` | Key | Chiave | Schlüssel | Clef | Llave | Chave |
| feather | `CALL_ICON_FEATHER` | Feather | Piuma | Feder | Plume | Pluma | Pena |
| hammer | `CALL_ICON_HAMMER` | Hammer | Martello | Hammer | Marteau | Martillo | Martelo |
| tower | `CALL_ICON_TOWER` | Tower | Torre | Turm | Tour | Torre | Torre |
| horn | `CALL_ICON_HORN` | Horn | Corno | Horn | Corne | Cuerno | Chifre |
| rose | `CALL_ICON_ROSE` | Rose | Rosa | Rose | Rose | Rosa | Rosa |
| snow | `CALL_ICON_SNOW` | Snow | Neve | Schnee | Neige | Nieve | Neve |

| Icon | English | Russian | Ukrainian | Greek | Vietnamese | Indonesian |
|---|---|---|---|---|---|---|
| flame | Flame | Пламя | Вогонь | Φωτιά | Lửa | Api |
| wave | Wave | Волна | Хвиля | Κύμα | Sóng | Ombak |
| leaf | Leaf | Лист | Листок | Φύλλο | Lá | Daun |
| bolt | Bolt | Молния | Блискавка | Κεραυνός | Sét | Petir |
| bell | Bell | Колокол | Дзвін | Καμπάνα | Chuông | Lonceng |
| key | Key | Ключ | Ключ | Κλειδί | Khóa | Kunci |
| feather | Feather | Перо | Перо | Φτερό | Lông | Bulu |
| hammer | Hammer | Кувалда | Молот | Σφυρί | Búa | Martil |
| tower | Tower | Башня | Вежа | Πύργος | Tháp | Menara |
| horn | Horn | Горн | Сурма | Σάλπιγγα | Kèn | Tanduk |
| rose | Rose | Роза | Троянда | Ρόδο | Hồng | Mawar |
| snow | Snow | Снег | Сніг | Χιόνι | Tuyết | Salju |

| Icon | English | Chinese (Simplified) | Chinese (Traditional) | Korean | Japanese |
|---|---|---|---|---|---|
| flame | Flame | 火焰 | 火焰 | 불꽃 | フレイム |
| wave | Wave | 波浪 | 波浪 | 파도 | ウェーブ |
| leaf | Leaf | 树叶 | 樹葉 | 잎사귀 | リーフ |
| bolt | Bolt | 闪电 | 閃電 | 번개 | イナズマ |
| bell | Bell | 铃铛 | 鈴鐺 | 방울 | ベル |
| key | Key | 钥匙 | 鑰匙 | 열쇠 | キー |
| feather | Feather | 羽毛 | 羽毛 | 깃털 | フェザー |
| hammer | Hammer | 锤子 | 鐵鎚 | 망치 | ハンマー |
| tower | Tower | 高塔 | 高塔 | 첨탑 | タワー |
| horn | Horn | 号角 | 號角 | 뿔피리 | ホルン |
| rose | Rose | 玫瑰 | 玫瑰 | 장미 | ローズ |
| snow | Snow | 雪花 | 雪花 | 눈송이 | スノー |

| Icon | English | Polish | Czech | Romanian | Hungarian | Turkish |
|---|---|---|---|---|---|---|
| flame | Flame | Płomień | Plamen | Flacără | Láng | Alev |
| wave | Wave | Fala | Vlna | Val | Hullám | Dalga |
| leaf | Leaf | Liść | List | Frunză | Levél | Yaprak |
| bolt | Bolt | Grom | Blesk | Fulger | Mennykő | Şimşek |
| bell | Bell | Dzwon | Zvon | Clopot | Harang | Zil |
| key | Key | Klucz | Klíč | Cheie | Kulcs | Anahtar |
| feather | Feather | Pióro | Pero | Pană | Toll | Tüy |
| hammer | Hammer | Młot | Kladivo | Ciocan | Kalapács | Çekiç |
| tower | Tower | Wieża | Věž | Turn | Bástya | Kule |
| horn | Horn | Trąbka | Trubka | Goarnă | Kürt | Boynuz |
| rose | Rose | Róża | Růže | Trandafir | Rózsa | Gül |
| snow | Snow | Śnieg | Sníh | Zăpadă | Hópehely | Tipi |

| Icon | English | Dutch | Swedish | Danish | Norwegian | Finnish |
|---|---|---|---|---|---|---|
| flame | Flame | Vlam | Flamma | Flamme | Flamme | Liekki |
| wave | Wave | Golf | Våg | Bølge | Bølge | Aalto |
| leaf | Leaf | Blad | Löv | Blad | Blad | Lehti |
| bolt | Bolt | Bliksem | Blixt | Lyn | Lyn | Salama |
| bell | Bell | Bel | Klocka | Klokke | Bjelle | Kulkunen |
| key | Key | Sleutel | Nyckel | Nøgle | Nøkkel | Avain |
| feather | Feather | Veer | Fjäder | Fjer | Fjær | Sulka |
| hammer | Hammer | Hamer | Hammare | Hammer | Hammer | Vasara |
| tower | Tower | Toren | Torn | Tårn | Tårn | Torni |
| horn | Horn | Hoorn | Lur | Basun | Basun | Sarvi |
| rose | Rose | Roos | Ros | Rose | Rose | Ruusu |
| snow | Snow | Sneeuw | Snö | Sne | Snø | Lumi |

## The marks of a file

| Key | What it holds |
|---|---|
| `LANGUAGE_NAME` | the language's name in that language (*Deutsch*) |
| `LANGUAGE_NAME_EN` | its name in English (*German*), shown where the game has no font for its letters |
| `LANGUAGE_REVIEW` | `"machine"` for a file written by an AI, `"reviewed"` after a native speaker's review (`"source"`: English only) |
| `LANGUAGE_MACHINE_NOTE` | *Machine-translated, needs review by a native speaker.*, in that language |

## The What's new popup (M25.4)

The words of the window of the [What's new popup](../specs/SPEC-13-whats-new-popup.md) are in the folder
`AzerothThreatwarden_News/Locales/`, one file for each of the 25 languages. *What's new* is also the name of the
button of the *Info* page (M25.6), so it is one word in each language, the same in the window, its texts and that button. The names of the pages and options inside the texts
(*Features*, *Info*, the card of the crowd control announcement, the name of the pool alert) are copied from the core's
file of that language, not translated again. Machine-translated, waiting for a native speaker like the rest.

| Language | What's new (`NEWS_TITLE`) | Summary (`NEWS_SUMMARY`) | Skipped versions: (`NEWS_SKIPPED`) | Other versions: (`NEWS_OTHERS`) |
|---|---|---|---|---|
| English (`enUS`) | What's new | Summary | Skipped versions: | Other versions: |
| Czech (`csCZ`) | Novinky | Přehled | Přeskočené verze: | Další verze: |
| Danish (`daDK`) | Nyt | Overblik | Sprunget over versioner: | Andre versioner: |
| German (`deDE`) | Neuigkeiten | Übersicht | Übersprungene Versionen: | Andere Versionen: |
| Greek (`elGR`) | Νέα | Σύνοψη | Παραλειφθείσες εκδόσεις: | Άλλες εκδόσεις: |
| Spanish (`esES`) | Novedades | Resumen | Versiones omitidas: | Otras versiones: |
| Finnish (`fiFI`) | Uutuudet | Yhteenveto | Ohitetut versiot: | Muut versiot: |
| French (`frFR`) | Nouveautés | Résumé | Versions ignorées : | Autres versions : |
| Hungarian (`huHU`) | Újdonságok | Összefoglaló | Kihagyott verziók: | Más verziók: |
| Indonesian (`idID`) | Yang baru | Ringkasan | Versi terlewat: | Versi lain: |
| Italian (`itIT`) | Novità | Riepilogo | Versioni saltate: | Altre versioni: |
| Japanese (`jaJP`) | 更新内容 | まとめ | スキップしたバージョン： | 他のバージョン： |
| Korean (`koKR`) | 새 소식 | 요약 | 건너뛴 버전: | 다른 버전: |
| Norwegian (`nbNO`) | Nytt | Oversikt | Hoppet over versjoner: | Andre versjoner: |
| Dutch (`nlNL`) | Nieuw | Overzicht | Overgeslagen versies: | Andere versies: |
| Polish (`plPL`) | Nowości | Podsumowanie | Pominięte wersje: | Inne wersje: |
| Portuguese (`ptBR`) | Novidades | Resumo | Versões puladas: | Outras versões: |
| Romanian (`roRO`) | Noutăți | Rezumat | Versiuni sărite: | Alte versiuni: |
| Russian (`ruRU`) | Новости | Сводка | Пропущенные версии: | Другие версии: |
| Swedish (`svSE`) | Nyheter | Översikt | Hoppade över versioner: | Andra versioner: |
| Turkish (`trTR`) | Yenilikler | Özet | Atlanan sürümler: | Diğer sürümler: |
| Ukrainian (`ukUA`) | Новини | Підсумок | Пропущені версії: | Інші версії: |
| Vietnamese (`viVN`) | Có gì mới | Tóm tắt | Phiên bản đã bỏ qua: | Phiên bản khác: |
| Chinese (Simplified) (`zhCN`) | 更新内容 | 概览 | 已跳过的版本： | 其他版本： |
| Chinese (Traditional) (`zhTW`) | 更新內容 | 概覽 | 已略過的版本： | 其他版本： |
