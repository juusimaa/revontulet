# Revontulet 5.3: App Store texts

(Limits: What's New 4000 chars, Description 4000 chars, Keywords 100 chars, Promotional Text 170 chars, What to Test 4000 chars.)

Screenshots (iPhone 17 Pro, 1206x2622, in app-store-header/screenshots/5.3-iphone, ignored by git):
1 main, 3 map, 4 forecast, 5 details, 6 alerts; for fi, sv and en. 2 widgets is unchanged since 5.0: keep the one in App Store Connect.

Screenshots (13-inch iPad, landscape, 2752x2064, in app-store-header/screenshots/5.3-ipad, ignored by git):
1 main with the map, 2 forecast, 3 details, 4 alerts; for fi, sv and en.

What's New and What to Test are for 5.3. The description is updated for iPad in 5.3; the promotional text and keywords are unchanged since 5.1.1.

## WHAT'S NEW IN THIS VERSION

### Finnish (fi)
Revontulet toimii nyt myös iPadissa. Leveässä ikkunassa näet mahdollisuutesi ja revontulikartan vierekkäin, pysty- ja vaaka-asennossa. Widgetit ja hälytykset toimivat iPadissa samoin kuin iPhonessa.

Revontulikartalla aseman aktiivisuusrajat on nyt merkitty omien viivojensa alle, joten näet helpommin, milloin revontulet ovat mahdollisia tai todennäköisiä.

VoiceOver lukee nyt kartan selitteen, eivätkä sivun pisteet enää peitä tekstiä suurimmilla tekstikoilla.

### Swedish (sv)
Revontulet finns nu även för iPad. I ett brett fönster ser du din chans och norrskenskartan sida vid sida, både stående och liggande. Widgetar och aviseringar fungerar på iPad precis som på iPhone.

På norrskenskartan står stationens gränsvärden nu under sina egna streck, så att du lättare ser när norrsken är möjligt eller sannolikt.

VoiceOver läser nu upp kartans teckenförklaring, och sidprickarna täcker inte längre texten vid de största textstorlekarna.

### English (en)
Revontulet now runs on iPad. In a wide window you see your chance and the aurora map side by side, in portrait and landscape. Widgets and alerts work on iPad just as they do on iPhone.

On the aurora map, a station's thresholds are now labelled right under their marks, so it is easier to see when auroras are possible or probable.

VoiceOver now reads the map legend, and the page dots no longer cover text at the largest text sizes.


## WHAT TO TEST  (TestFlight, notes for testers)

### Finnish (fi)
Versio 5.3 tuo Revontulet iPadiin. Kokeile erityisesti näitä:

iPad
- Käännä iPadia pysty- ja vaaka-asentoon ja muuta ikkunan kokoa. Leveässä ikkunassa mahdollisuus ja kartta ovat vierekkäin, kapeassa niiden välillä pyyhkäistään.
- Avaa ennuste ja Lisätiedot ja käännä sitten iPadia. Molempien pitäisi pysyä auki.
- Napauta asemaa kartalla ja muuta ikkunan kokoa. Saman aseman pitäisi pysyä valittuna.
- Liikkuuko revontulitausta sulavasti koko ikkunan leveydellä?
- Ota hälytykset käyttöön ja napauta Lähetä testi. Ilmoituksen pitäisi tulla minuutin kuluessa.
- Lisää widget Koti-valikkoon ja lukitusnäyttöön.

iPhone
- Pääsivun ja kartan pitäisi toimia kuten ennen. Kartalla aseman rajat on nyt merkitty omien viivojensa alle.
- Hälytysten asetuksissa ei ole enää revontulia taustalla.

VoiceOver ja suuri teksti
- VoiceOverin pitäisi lukea ensin mahdollisuus ja sitten kartta selitteineen.
- Valitse suurin tekstikoko. Sivun pisteiden ei pitäisi peittää tekstiä.

Jos jokin näyttää väärältä, lähetä kuvakaappaus TestFlightin kautta ja kerro laitteen malli ja ikkunan koko.

### Swedish (sv)
Med version 5.3 kommer Revontulet till iPad. Testa gärna särskilt det här:

iPad
- Vrid din iPad mellan stående och liggande läge och ändra fönstrets storlek. I ett brett fönster visas chansen och kartan sida vid sida, i ett smalt sveper du mellan dem.
- Öppna prognosen och Detaljer och vrid sedan din iPad. Båda ska förbli öppna.
- Tryck på en station på kartan och ändra fönstrets storlek. Samma station ska förbli vald.
- Rör sig norrskenet i bakgrunden mjukt över hela fönstrets bredd?
- Slå på aviseringar och tryck på Skicka test. Notisen ska komma inom en minut.
- Lägg till en widget på hemskärmen och låsskärmen.

iPhone
- Huvudsidan och kartan ska fungera som förut. På kartan står stationens gränsvärden nu under sina egna streck.
- Aviseringsinställningarna har inte längre norrsken i bakgrunden.

VoiceOver och stor text
- VoiceOver ska läsa upp först chansen och sedan kartan med teckenförklaringen.
- Välj den största textstorleken. Sidprickarna ska inte täcka texten.

Om något ser fel ut, skicka en skärmbild via TestFlight och ange enhetens modell och fönstrets storlek.

### English (en)
Version 5.3 brings Revontulet to iPad. Please try these in particular:

iPad
- Turn the iPad between portrait and landscape, and resize the window. In a wide window the chance and the map are side by side; in a narrow one you swipe between them.
- Open the forecast and Details, then turn the iPad. Both should stay open.
- Tap a station on the map, then resize the window. The same station should stay selected.
- Does the aurora in the background move smoothly across the whole window?
- Turn on alerts and tap Send test. The notification should arrive within a minute.
- Add a widget to the Home Screen and the Lock Screen.

iPhone
- The main page and the map should work as before. On the map, a station's thresholds are now labelled right under their marks.
- The alert settings no longer have an aurora in the background.

VoiceOver and large text
- VoiceOver should read the chance first, then the map with its legend.
- Choose the largest text size. The page dots should not cover any text.

If something looks wrong, send a screenshot through TestFlight with your device model and window size.


## DESCRIPTION  (limit 4000 chars)

### Finnish (fi)
Revontulet kertoo, millainen mahdollisuus sinulla on nähdä revontulet juuri nyt siellä, missä olet Suomessa, ja miltä kaksi seuraavaa yötä näyttävät.

**MAHDOLLISUUS NÄHDÄ REVONTULET NYT**

Sovellus laskee lähimmän aseman magnetometrimittauksista saman aktiivisuusluvun (R), jota Ilmatieteen laitos käyttää. Se yhdistää luvun pimeyteen, kuuhun ja pilvisyyteen ja kertoo mahdollisuutesi (olematon, pieni, kohtalainen tai suuri) sekä lyhyen syyn, kuten ”Pilvistä” tai ”Kirkas kuu”.

**REVONTULIKARTTA**

Pyyhkäise vasemmalle, niin näet kaikki Ilmatieteen laitoksen magnetometriasemat Suomen kartalla. Kartta kertoo, missä revontulet ovat juuri nyt todennäköisiä, mahdollisia tai epätodennäköisiä kunkin aseman omien rajojen mukaan. Napauta asemaa, niin näet sen aktiivisuusluvun. iPadin leveässä ikkunassa kartta on mahdollisuutesi vieressä.

**WIDGETIT**

Lisää Koti-valikkoon pieni tai keskikokoinen widget tai lukitusnäyttöön pyöreä, suorakulmainen tai tekstirivin kokoinen widget, niin näet mahdollisuutesi avaamatta sovellusta. Widget seuraa sovelluksen paikkaa ja päivittyy itse säästeliäästi. Jos tieto on vanhentunutta, paikkaa ei ole valittu tai dataa ei ole saatavilla, widget kertoo sen.

**ENNAKKOVAROITUS**

Auringon ja Maan välissä mitattu aurinkotuuli kertoo noin puolesta tunnista tuntiin etukäteen, onko revontuliaktiivisuus nousemassa.

**ENNUSTE TÄLLE JA HUOMISELLE YÖLLE**

Kahden yön ennuste perustuu NOAA:n Kp-ennusteeseen ja geomagneettisten myrskyjen varoituksiin, ja siinä otetaan huomioon pimeys, kuu ja Ilmatieteen laitoksen pilviennuste. Napauta ennustetta, niin näet, mikä kunakin yönä on suotuisaa ja mikä rajoittaa.

**REVONTULIHÄLYTYKSET**

Ota hälytykset käyttöön, niin saat ilmoituksen, kun mahdollisuus alueellasi nousee kohtalaiseksi tai suureksi, myös silloin, kun sovellus on suljettu. Saat enintään kolme hälytystä yössä.

**LISÄTIEDOT**

Lisätiedoista näet lähimmän aseman aktiivisuuden, pimeyden, kuun vaiheen, pilvisyyden ja uusimman aurinkotuulen.

**YKSITYISYYS**

- Sijaintisi pysyy laitteessasi. Mittausdatan pyynnöt kattavat koko Suomen eivätkä sisällä mitään sinusta.
- Ei tilejä, ei mainoksia, ei analytiikkaa, ei seurantaa.
- Hälytykset ovat vapaaehtoisia ja käyttävät vain karkeaa aluetta Suomessa, eivät koskaan sijaintiasi.
- Widgetit eivät kerää mitään.
- Voit valita kunnan itse, jos et halua jakaa sijaintiasi.

**AVOIN DATA**

Mittaukset ja pilvisyys: Ilmatieteen laitos, CC BY 4.0
Avaruussää: NOAA Space Weather Prediction Center
Kuntarajat: Tilastokeskus, CC BY 4.0

Revontulet kattaa Suomen, ja se toimii suomeksi, ruotsiksi ja englanniksi.

### Swedish (sv)
Revontulet visar hur stor chansen är att se norrsken just nu där du är i Finland, och hur de två kommande nätterna ser ut.

**CHANSEN ATT SE NORRSKEN JUST NU**

Appen räknar ut samma aktivitetsvärde (R) som Meteorologiska institutet (FMI) använder, från magnetometermätningarna vid stationen närmast dig. Värdet kombineras med mörker, månen och molnighet, och du får veta om chansen är Ingen, Liten, Måttlig eller Stor, med en kort orsak som ”Mulet” eller ”Ljus måne”.

**NORRSKENSKARTA**

Svep åt vänster för att se alla Meteorologiska institutets magnetometerstationer på en karta över Finland. Kartan visar var norrsken är sannolikt, möjligt eller osannolikt just nu, enligt varje stations egna gränser. Tryck på en station för att se dess aktivitetsvärde. I ett brett fönster på iPad visas kartan bredvid din chans.

**WIDGETS**

Lägg till en liten eller medelstor widget på hemskärmen, eller en rund, rektangulär eller radformad widget på låsskärmen, så ser du din chans utan att öppna appen. Widgeten följer appens plats och uppdaterar sig själv sparsamt. Om uppgifterna är gamla, ingen plats är vald eller data saknas säger widgeten det.

**FÖRVARNING**

Solvinden som mäts mellan solen och jorden visar ungefär en halvtimme till en timme i förväg om norrskensaktiviteten är på väg upp.

**PROGNOS FÖR I NATT OCH I MORGON NATT**

Prognosen för två nätter bygger på NOAA:s Kp-prognos och varningar för geomagnetiska stormar, tillsammans med mörker, månen och FMI:s molnprognos. Tryck på prognosen för att se vad som gynnar och vad som begränsar varje natt.

**NORRSKENSAVISERINGAR**

Slå på aviseringar så får du en notis när chansen i ditt område når Måttlig eller Stor, även när appen är stängd. Du får högst tre aviseringar per natt.

**DETALJER**

Under Detaljer ser du aktiviteten vid närmaste station, mörkret, månens fas, molnigheten och den senaste solvinden.

**INTEGRITET**

- Din position stannar på din enhet. Förfrågningarna om mätdata täcker hela Finland och innehåller inget om dig.
- Inga konton, ingen reklam, ingen analys, ingen spårning.
- Aviseringar är frivilliga och använder bara ett grovt område i Finland, aldrig din position.
- Widgetarna samlar inte in något.
- Du kan välja kommun själv om du inte vill dela din position.

**ÖPPNA DATA**

Mätningar och molndata: Meteorologiska institutet (FMI), CC BY 4.0
Rymdväder: NOAA Space Weather Prediction Center
Kommungränser: Statistikcentralen, CC BY 4.0

Revontulet täcker Finland och finns på finska, svenska och engelska.

### English (en)
Revontulet shows your chance of seeing the northern lights right now where you are in Finland, and how the next two nights look.

**YOUR CHANCE RIGHT NOW**

The app calculates the same activity value (R) that the Finnish Meteorological Institute (FMI) uses, from magnetometer measurements at the station nearest you. It combines that value with darkness, the moon and cloud cover, and rates your chance as None, Low, Moderate or High, with a short reason such as "Overcast" or "Bright moon".

**AURORA MAP**

Swipe left to see every FMI magnetometer station on a map of Finland. The map shows where auroras are probable, possible or unlikely right now, against each station's own thresholds. Tap a station to see its activity value. In a wide window on iPad, the map sits beside your chance.

**WIDGETS**

Add a small or medium widget to your Home Screen, or a circular, rectangular or inline widget to your Lock Screen, to see your chance without opening the app. The widget follows the app's place and updates itself sparingly. If the data is old, no place is chosen or no data is available, the widget says so.

**EARLY WARNING**

Solar wind measured between the Sun and Earth shows about 30 to 60 minutes in advance whether aurora activity is about to rise.

**FORECAST FOR TONIGHT AND TOMORROW NIGHT**

The two-night forecast is based on NOAA's Kp forecast and geomagnetic storm watches, combined with darkness, the moon and FMI's cloud forecast. Tap it to see what helps and what limits each night.

**AURORA ALERTS**

Turn on alerts to get a notification when the chance in your area reaches Moderate or High, even when the app is closed. You get at most three alerts a night.

**DETAILS**

Open Details to see the activity at the nearest station, darkness, the moon's phase, cloud cover and the latest solar wind.

**PRIVACY**

- Your location stays on your device. Requests for measurement data cover all of Finland and contain nothing about you.
- No accounts, no ads, no analytics, no tracking.
- Alerts are optional and use only a coarse area of Finland, never your position.
- Widgets collect nothing.
- You can choose your municipality by hand if you don't want to share your location.

**OPEN DATA**

Measurements and cloud data: Finnish Meteorological Institute (FMI), CC BY 4.0
Space weather: NOAA Space Weather Prediction Center
Municipality boundaries: Statistics Finland, CC BY 4.0

Revontulet covers Finland and is available in Finnish, Swedish and English.


## KEYWORDS  (limit 100 chars; comma-separated, no spaces after commas)

Words in the app name are already searchable, so they don't need a keyword slot. Each set adds the map and widget words in place of weaker ones.

### Finnish (fi)

94 chars; "aurora" (in the name) -> "kartta"; "yötaivas" -> "widget"
`revontuli,kartta,ennuste,hälytys,avaruussää,aurinkotuuli,magneettimyrsky,kp,Lappi,Suomi,widget`

### Swedish (sv)

88 chars; "karta" added; "geomagnetisk storm" -> "widget"
`norrsken,aurora,prognos,avisering,rymdväder,solvind,kp,Finland,Lappland,FMI,karta,widget`

### English (en)

96 chars; "storm" -> "map"; "borealis" -> "widget"
`northern lights,aurora,forecast,alert,map,space weather,solar wind,Finland,Lapland,FMI,kp,widget`

3.0.2 keywords, for reference:
- fi: `revontuli,aurora,ennuste,hälytys,avaruussää,aurinkotuuli,magneettimyrsky,kp,Lappi,Suomi,yötaivas`
- sv: `norrsken,aurora,prognos,avisering,rymdväder,solvind,geomagnetisk storm,kp,Finland,Lappland,FMI`
- en: `northern lights,aurora,borealis,forecast,alert,kp,space weather,solar wind,Finland,Lapland,FMI,storm`


## PROMOTIONAL TEXT

### Finnish (fi)
Näe revontulten mahdollisuus Koti-valikon tai lukitusnäytön widgetistä avaamatta sovellusta. Mukana myös kartta, kahden yön ennuste ja halutessasi hälytykset.

### Swedish (sv)
Se chansen till norrsken i en widget på hemskärmen eller låsskärmen utan att öppna appen. Här finns också karta, tvånattsprognos, månen, molnen och valfria aviseringar.

### English (en)
See your aurora chance in a Home Screen or Lock Screen widget without opening the app. There's also a map, a two-night forecast, moon, clouds and optional alerts.
