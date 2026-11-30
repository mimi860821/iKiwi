//
//  TimeZoneRegions.swift
//  iKiwi
//
//  Time zones grouped by their current UTC offset, each with the places in it.
//  Tapping a place teleports there (any spot inside the place will do).
//  Place table: one representative point per zone from the IANA time zone database
//  (zone.tab), in the form "country|zone|latitude|longitude".
//

import SwiftUI
import CoreLocation

struct TimeZoneRegion: Identifiable {
    let country: String
    let zoneID: String
    let latitude: Double
    let longitude: Double

    var id: String { zoneID }

    /// "Ho Chi Minh" from "Asia/Ho_Chi_Minh".
    var city: String {
        (zoneID.split(separator: "/").last.map(String.init) ?? zoneID)
            .replacingOccurrences(of: "_", with: " ")
    }

    var countryName: String {
        TimeZoneFormat.countryName(code: country) ?? country
    }

    var searchText: String {
        "\(countryName) \(city) \(zoneID) \(country)".lowercased()
    }
}

enum TimeZoneRegionTable {
    static let all: [TimeZoneRegion] = {
        table.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: "|").map(String.init)
            guard parts.count == 4,
                  let latitude = Double(parts[2]),
                  let longitude = Double(parts[3]) else {
                return nil
            }
            return TimeZoneRegion(country: parts[0], zoneID: parts[1], latitude: latitude, longitude: longitude)
        }
    }()

    private static let table = """
AD|Europe/Andorra|42.5000|1.5167
AE|Asia/Dubai|25.3000|55.3000
AF|Asia/Kabul|34.5167|69.2000
AG|America/Antigua|17.0500|-61.8000
AI|America/Anguilla|18.2000|-63.0667
AL|Europe/Tirane|41.3333|19.8333
AM|Asia/Yerevan|40.1833|44.5000
AO|Africa/Luanda|-8.8000|13.2333
AQ|Antarctica/McMurdo|-77.8333|166.6000
AQ|Antarctica/Casey|-66.2833|110.5167
AQ|Antarctica/Davis|-68.5833|77.9667
AQ|Antarctica/DumontDUrville|-66.6667|140.0167
AQ|Antarctica/Mawson|-67.6000|62.8833
AQ|Antarctica/Palmer|-64.8000|-64.1000
AQ|Antarctica/Rothera|-67.5667|-68.1333
AQ|Antarctica/Syowa|-69.0061|39.5900
AQ|Antarctica/Troll|-72.0114|2.5350
AQ|Antarctica/Vostok|-78.4000|106.9000
AR|America/Argentina/Buenos_Aires|-34.6000|-58.4500
AR|America/Argentina/Cordoba|-31.4000|-64.1833
AR|America/Argentina/Salta|-24.7833|-65.4167
AR|America/Argentina/Jujuy|-24.1833|-65.3000
AR|America/Argentina/Tucuman|-26.8167|-65.2167
AR|America/Argentina/Catamarca|-28.4667|-65.7833
AR|America/Argentina/La_Rioja|-29.4333|-66.8500
AR|America/Argentina/San_Juan|-31.5333|-68.5167
AR|America/Argentina/Mendoza|-32.8833|-68.8167
AR|America/Argentina/San_Luis|-33.3167|-66.3500
AR|America/Argentina/Rio_Gallegos|-51.6333|-69.2167
AR|America/Argentina/Ushuaia|-54.8000|-68.3000
AS|Pacific/Pago_Pago|-14.2667|-170.7000
AT|Europe/Vienna|48.2167|16.3333
AU|Australia/Lord_Howe|-31.5500|159.0833
AU|Antarctica/Macquarie|-54.5000|158.9500
AU|Australia/Hobart|-42.8833|147.3167
AU|Australia/Melbourne|-37.8167|144.9667
AU|Australia/Sydney|-33.8667|151.2167
AU|Australia/Broken_Hill|-31.9500|141.4500
AU|Australia/Brisbane|-27.4667|153.0333
AU|Australia/Lindeman|-20.2667|149.0000
AU|Australia/Adelaide|-34.9167|138.5833
AU|Australia/Darwin|-12.4667|130.8333
AU|Australia/Perth|-31.9500|115.8500
AU|Australia/Eucla|-31.7167|128.8667
AW|America/Aruba|12.5000|-69.9667
AX|Europe/Mariehamn|60.1000|19.9500
AZ|Asia/Baku|40.3833|49.8500
BA|Europe/Sarajevo|43.8667|18.4167
BB|America/Barbados|13.1000|-59.6167
BD|Asia/Dhaka|23.7167|90.4167
BE|Europe/Brussels|50.8333|4.3333
BF|Africa/Ouagadougou|12.3667|-1.5167
BG|Europe/Sofia|42.6833|23.3167
BH|Asia/Bahrain|26.3833|50.5833
BI|Africa/Bujumbura|-3.3833|29.3667
BJ|Africa/Porto-Novo|6.4833|2.6167
BL|America/St_Barthelemy|17.8833|-62.8500
BM|Atlantic/Bermuda|32.2833|-64.7667
BN|Asia/Brunei|4.9333|114.9167
BO|America/La_Paz|-16.5000|-68.1500
BQ|America/Kralendijk|12.1508|-68.2767
BR|America/Noronha|-3.8500|-32.4167
BR|America/Belem|-1.4500|-48.4833
BR|America/Fortaleza|-3.7167|-38.5000
BR|America/Recife|-8.0500|-34.9000
BR|America/Araguaina|-7.2000|-48.2000
BR|America/Maceio|-9.6667|-35.7167
BR|America/Bahia|-12.9833|-38.5167
BR|America/Sao_Paulo|-23.5333|-46.6167
BR|America/Campo_Grande|-20.4500|-54.6167
BR|America/Cuiaba|-15.5833|-56.0833
BR|America/Santarem|-2.4333|-54.8667
BR|America/Porto_Velho|-8.7667|-63.9000
BR|America/Boa_Vista|2.8167|-60.6667
BR|America/Manaus|-3.1333|-60.0167
BR|America/Eirunepe|-6.6667|-69.8667
BR|America/Rio_Branco|-9.9667|-67.8000
BS|America/Nassau|25.0833|-77.3500
BT|Asia/Thimphu|27.4667|89.6500
BW|Africa/Gaborone|-24.6500|25.9167
BY|Europe/Minsk|53.9000|27.5667
BZ|America/Belize|17.5000|-88.2000
CA|America/St_Johns|47.5667|-52.7167
CA|America/Halifax|44.6500|-63.6000
CA|America/Glace_Bay|46.2000|-59.9500
CA|America/Moncton|46.1000|-64.7833
CA|America/Goose_Bay|53.3333|-60.4167
CA|America/Blanc-Sablon|51.4167|-57.1167
CA|America/Toronto|43.6500|-79.3833
CA|America/Iqaluit|63.7333|-68.4667
CA|America/Atikokan|48.7586|-91.6217
CA|America/Winnipeg|49.8833|-97.1500
CA|America/Resolute|74.6956|-94.8292
CA|America/Rankin_Inlet|62.8167|-92.0831
CA|America/Regina|50.4000|-104.6500
CA|America/Swift_Current|50.2833|-107.8333
CA|America/Edmonton|53.5500|-113.4667
CA|America/Cambridge_Bay|69.1139|-105.0528
CA|America/Inuvik|68.3497|-133.7167
CA|America/Vancouver|49.2667|-123.1167
CA|America/Creston|49.1000|-116.5167
CA|America/Dawson_Creek|55.7667|-120.2333
CA|America/Fort_Nelson|58.8000|-122.7000
CA|America/Whitehorse|60.7167|-135.0500
CA|America/Dawson|64.0667|-139.4167
CC|Indian/Cocos|-12.1667|96.9167
CD|Africa/Kinshasa|-4.3000|15.3000
CD|Africa/Lubumbashi|-11.6667|27.4667
CF|Africa/Bangui|4.3667|18.5833
CG|Africa/Brazzaville|-4.2667|15.2833
CH|Europe/Zurich|47.3833|8.5333
CI|Africa/Abidjan|5.3167|-4.0333
CK|Pacific/Rarotonga|-21.2333|-159.7667
CL|America/Santiago|-33.4500|-70.6667
CL|America/Coyhaique|-45.5667|-72.0667
CL|America/Punta_Arenas|-53.1500|-70.9167
CL|Pacific/Easter|-27.1500|-109.4333
CM|Africa/Douala|4.0500|9.7000
CN|Asia/Shanghai|31.2333|121.4667
CN|Asia/Urumqi|43.8000|87.5833
CO|America/Bogota|4.6000|-74.0833
CR|America/Costa_Rica|9.9333|-84.0833
CU|America/Havana|23.1333|-82.3667
CV|Atlantic/Cape_Verde|14.9167|-23.5167
CW|America/Curacao|12.1833|-69.0000
CX|Indian/Christmas|-10.4167|105.7167
CY|Asia/Nicosia|35.1667|33.3667
CY|Asia/Famagusta|35.1167|33.9500
CZ|Europe/Prague|50.0833|14.4333
DE|Europe/Berlin|52.5000|13.3667
DE|Europe/Busingen|47.7000|8.6833
DJ|Africa/Djibouti|11.6000|43.1500
DK|Europe/Copenhagen|55.6667|12.5833
DM|America/Dominica|15.3000|-61.4000
DO|America/Santo_Domingo|18.4667|-69.9000
DZ|Africa/Algiers|36.7833|3.0500
EC|America/Guayaquil|-2.1667|-79.8333
EC|Pacific/Galapagos|-0.9000|-89.6000
EE|Europe/Tallinn|59.4167|24.7500
EG|Africa/Cairo|30.0500|31.2500
EH|Africa/El_Aaiun|27.1500|-13.2000
ER|Africa/Asmara|15.3333|38.8833
ES|Europe/Madrid|40.4000|-3.6833
ES|Africa/Ceuta|35.8833|-5.3167
ES|Atlantic/Canary|28.1000|-15.4000
ET|Africa/Addis_Ababa|9.0333|38.7000
FI|Europe/Helsinki|60.1667|24.9667
FJ|Pacific/Fiji|-18.1333|178.4167
FK|Atlantic/Stanley|-51.7000|-57.8500
FM|Pacific/Chuuk|7.4167|151.7833
FM|Pacific/Pohnpei|6.9667|158.2167
FM|Pacific/Kosrae|5.3167|162.9833
FO|Atlantic/Faroe|62.0167|-6.7667
FR|Europe/Paris|48.8667|2.3333
GA|Africa/Libreville|0.3833|9.4500
GB|Europe/London|51.5083|-0.1253
GD|America/Grenada|12.0500|-61.7500
GE|Asia/Tbilisi|41.7167|44.8167
GF|America/Cayenne|4.9333|-52.3333
GG|Europe/Guernsey|49.4547|-2.5361
GH|Africa/Accra|5.5500|-0.2167
GI|Europe/Gibraltar|36.1333|-5.3500
GL|America/Nuuk|64.1833|-51.7333
GL|America/Danmarkshavn|76.7667|-18.6667
GL|America/Scoresbysund|70.4833|-21.9667
GL|America/Thule|76.5667|-68.7833
GM|Africa/Banjul|13.4667|-16.6500
GN|Africa/Conakry|9.5167|-13.7167
GP|America/Guadeloupe|16.2333|-61.5333
GQ|Africa/Malabo|3.7500|8.7833
GR|Europe/Athens|37.9667|23.7167
GS|Atlantic/South_Georgia|-54.2667|-36.5333
GT|America/Guatemala|14.6333|-90.5167
GU|Pacific/Guam|13.4667|144.7500
GW|Africa/Bissau|11.8500|-15.5833
GY|America/Guyana|6.8000|-58.1667
HK|Asia/Hong_Kong|22.2833|114.1500
HN|America/Tegucigalpa|14.1000|-87.2167
HR|Europe/Zagreb|45.8000|15.9667
HT|America/Port-au-Prince|18.5333|-72.3333
HU|Europe/Budapest|47.5000|19.0833
ID|Asia/Jakarta|-6.1667|106.8000
ID|Asia/Pontianak|-0.0333|109.3333
ID|Asia/Makassar|-5.1167|119.4000
ID|Asia/Jayapura|-2.5333|140.7000
IE|Europe/Dublin|53.3333|-6.2500
IL|Asia/Jerusalem|31.7806|35.2239
IM|Europe/Isle_of_Man|54.1500|-4.4667
IN|Asia/Kolkata|22.5333|88.3667
IO|Indian/Chagos|-7.3333|72.4167
IQ|Asia/Baghdad|33.3500|44.4167
IR|Asia/Tehran|35.6667|51.4333
IS|Atlantic/Reykjavik|64.1500|-21.8500
IT|Europe/Rome|41.9000|12.4833
JE|Europe/Jersey|49.1836|-2.1067
JM|America/Jamaica|17.9681|-76.7933
JO|Asia/Amman|31.9500|35.9333
JP|Asia/Tokyo|35.6544|139.7447
KE|Africa/Nairobi|-1.2833|36.8167
KG|Asia/Bishkek|42.9000|74.6000
KH|Asia/Phnom_Penh|11.5500|104.9167
KI|Pacific/Tarawa|1.4167|173.0000
KI|Pacific/Kanton|-2.7833|-171.7167
KI|Pacific/Kiritimati|1.8667|-157.3333
KM|Indian/Comoro|-11.6833|43.2667
KN|America/St_Kitts|17.3000|-62.7167
KP|Asia/Pyongyang|39.0167|125.7500
KR|Asia/Seoul|37.5500|126.9667
KW|Asia/Kuwait|29.3333|47.9833
KY|America/Cayman|19.3000|-81.3833
KZ|Asia/Almaty|43.2500|76.9500
KZ|Asia/Qyzylorda|44.8000|65.4667
KZ|Asia/Qostanay|53.2000|63.6167
KZ|Asia/Aqtobe|50.2833|57.1667
KZ|Asia/Aqtau|44.5167|50.2667
KZ|Asia/Atyrau|47.1167|51.9333
KZ|Asia/Oral|51.2167|51.3500
LA|Asia/Vientiane|17.9667|102.6000
LB|Asia/Beirut|33.8833|35.5000
LC|America/St_Lucia|14.0167|-61.0000
LI|Europe/Vaduz|47.1500|9.5167
LK|Asia/Colombo|6.9333|79.8500
LR|Africa/Monrovia|6.3000|-10.7833
LS|Africa/Maseru|-29.4667|27.5000
LT|Europe/Vilnius|54.6833|25.3167
LU|Europe/Luxembourg|49.6000|6.1500
LV|Europe/Riga|56.9500|24.1000
LY|Africa/Tripoli|32.9000|13.1833
MA|Africa/Casablanca|33.6500|-7.5833
MC|Europe/Monaco|43.7000|7.3833
MD|Europe/Chisinau|47.0000|28.8333
ME|Europe/Podgorica|42.4333|19.2667
MF|America/Marigot|18.0667|-63.0833
MG|Indian/Antananarivo|-18.9167|47.5167
MH|Pacific/Majuro|7.1500|171.2000
MH|Pacific/Kwajalein|9.0833|167.3333
MK|Europe/Skopje|41.9833|21.4333
ML|Africa/Bamako|12.6500|-8.0000
MM|Asia/Yangon|16.7833|96.1667
MN|Asia/Ulaanbaatar|47.9167|106.8833
MN|Asia/Hovd|48.0167|91.6500
MO|Asia/Macau|22.1972|113.5417
MP|Pacific/Saipan|15.2000|145.7500
MQ|America/Martinique|14.6000|-61.0833
MR|Africa/Nouakchott|18.1000|-15.9500
MS|America/Montserrat|16.7167|-62.2167
MT|Europe/Malta|35.9000|14.5167
MU|Indian/Mauritius|-20.1667|57.5000
MV|Indian/Maldives|4.1667|73.5000
MW|Africa/Blantyre|-15.7833|35.0000
MX|America/Mexico_City|19.4000|-99.1500
MX|America/Cancun|21.0833|-86.7667
MX|America/Merida|20.9667|-89.6167
MX|America/Monterrey|25.6667|-100.3167
MX|America/Matamoros|25.8333|-97.5000
MX|America/Chihuahua|28.6333|-106.0833
MX|America/Ciudad_Juarez|31.7333|-106.4833
MX|America/Ojinaga|29.5667|-104.4167
MX|America/Mazatlan|23.2167|-106.4167
MX|America/Bahia_Banderas|20.8000|-105.2500
MX|America/Hermosillo|29.0667|-110.9667
MX|America/Tijuana|32.5333|-117.0167
MY|Asia/Kuala_Lumpur|3.1667|101.7000
MY|Asia/Kuching|1.5500|110.3333
MZ|Africa/Maputo|-25.9667|32.5833
NA|Africa/Windhoek|-22.5667|17.1000
NC|Pacific/Noumea|-22.2667|166.4500
NE|Africa/Niamey|13.5167|2.1167
NF|Pacific/Norfolk|-29.0500|167.9667
NG|Africa/Lagos|6.4500|3.4000
NI|America/Managua|12.1500|-86.2833
NL|Europe/Amsterdam|52.3667|4.9000
NO|Europe/Oslo|59.9167|10.7500
NP|Asia/Kathmandu|27.7167|85.3167
NR|Pacific/Nauru|-0.5167|166.9167
NU|Pacific/Niue|-19.0167|-169.9167
NZ|Pacific/Auckland|-36.8667|174.7667
NZ|Pacific/Chatham|-43.9500|-176.5500
OM|Asia/Muscat|23.6000|58.5833
PA|America/Panama|8.9667|-79.5333
PE|America/Lima|-12.0500|-77.0500
PF|Pacific/Tahiti|-17.5333|-149.5667
PF|Pacific/Marquesas|-9.0000|-139.5000
PF|Pacific/Gambier|-23.1333|-134.9500
PG|Pacific/Port_Moresby|-9.5000|147.1667
PG|Pacific/Bougainville|-6.2167|155.5667
PH|Asia/Manila|14.5867|120.9678
PK|Asia/Karachi|24.8667|67.0500
PL|Europe/Warsaw|52.2500|21.0000
PM|America/Miquelon|47.0500|-56.3333
PN|Pacific/Pitcairn|-25.0667|-130.0833
PR|America/Puerto_Rico|18.4683|-66.1061
PS|Asia/Gaza|31.5000|34.4667
PS|Asia/Hebron|31.5333|35.0950
PT|Europe/Lisbon|38.7167|-9.1333
PT|Atlantic/Madeira|32.6333|-16.9000
PT|Atlantic/Azores|37.7333|-25.6667
PW|Pacific/Palau|7.3333|134.4833
PY|America/Asuncion|-25.2667|-57.6667
QA|Asia/Qatar|25.2833|51.5333
RE|Indian/Reunion|-20.8667|55.4667
RO|Europe/Bucharest|44.4333|26.1000
RS|Europe/Belgrade|44.8333|20.5000
RU|Europe/Kaliningrad|54.7167|20.5000
RU|Europe/Moscow|55.7558|37.6178
UA|Europe/Simferopol|44.9500|34.1000
RU|Europe/Kirov|58.6000|49.6500
RU|Europe/Volgograd|48.7333|44.4167
RU|Europe/Astrakhan|46.3500|48.0500
RU|Europe/Saratov|51.5667|46.0333
RU|Europe/Ulyanovsk|54.3333|48.4000
RU|Europe/Samara|53.2000|50.1500
RU|Asia/Yekaterinburg|56.8500|60.6000
RU|Asia/Omsk|55.0000|73.4000
RU|Asia/Novosibirsk|55.0333|82.9167
RU|Asia/Barnaul|53.3667|83.7500
RU|Asia/Tomsk|56.5000|84.9667
RU|Asia/Novokuznetsk|53.7500|87.1167
RU|Asia/Krasnoyarsk|56.0167|92.8333
RU|Asia/Irkutsk|52.2667|104.3333
RU|Asia/Chita|52.0500|113.4667
RU|Asia/Yakutsk|62.0000|129.6667
RU|Asia/Khandyga|62.6564|135.5539
RU|Asia/Vladivostok|43.1667|131.9333
RU|Asia/Ust-Nera|64.5603|143.2267
RU|Asia/Magadan|59.5667|150.8000
RU|Asia/Sakhalin|46.9667|142.7000
RU|Asia/Srednekolymsk|67.4667|153.7167
RU|Asia/Kamchatka|53.0167|158.6500
RU|Asia/Anadyr|64.7500|177.4833
RW|Africa/Kigali|-1.9500|30.0667
SA|Asia/Riyadh|24.6333|46.7167
SB|Pacific/Guadalcanal|-9.5333|160.2000
SC|Indian/Mahe|-4.6667|55.4667
SD|Africa/Khartoum|15.6000|32.5333
SE|Europe/Stockholm|59.3333|18.0500
SG|Asia/Singapore|1.2833|103.8500
SH|Atlantic/St_Helena|-15.9167|-5.7000
SI|Europe/Ljubljana|46.0500|14.5167
SJ|Arctic/Longyearbyen|78.0000|16.0000
SK|Europe/Bratislava|48.1500|17.1167
SL|Africa/Freetown|8.5000|-13.2500
SM|Europe/San_Marino|43.9167|12.4667
SN|Africa/Dakar|14.6667|-17.4333
SO|Africa/Mogadishu|2.0667|45.3667
SR|America/Paramaribo|5.8333|-55.1667
SS|Africa/Juba|4.8500|31.6167
ST|Africa/Sao_Tome|0.3333|6.7333
SV|America/El_Salvador|13.7000|-89.2000
SX|America/Lower_Princes|18.0514|-63.0472
SY|Asia/Damascus|33.5000|36.3000
SZ|Africa/Mbabane|-26.3000|31.1000
TC|America/Grand_Turk|21.4667|-71.1333
TD|Africa/Ndjamena|12.1167|15.0500
TF|Indian/Kerguelen|-49.3528|70.2175
TG|Africa/Lome|6.1333|1.2167
TH|Asia/Bangkok|13.7500|100.5167
TJ|Asia/Dushanbe|38.5833|68.8000
TK|Pacific/Fakaofo|-9.3667|-171.2333
TL|Asia/Dili|-8.5500|125.5833
TM|Asia/Ashgabat|37.9500|58.3833
TN|Africa/Tunis|36.8000|10.1833
TO|Pacific/Tongatapu|-21.1333|-175.2000
TR|Europe/Istanbul|41.0167|28.9667
TT|America/Port_of_Spain|10.6500|-61.5167
TV|Pacific/Funafuti|-8.5167|179.2167
TW|Asia/Taipei|25.0500|121.5000
TZ|Africa/Dar_es_Salaam|-6.8000|39.2833
UA|Europe/Kyiv|50.4333|30.5167
UG|Africa/Kampala|0.3167|32.4167
UM|Pacific/Midway|28.2167|-177.3667
UM|Pacific/Wake|19.2833|166.6167
US|America/New_York|40.7142|-74.0064
US|America/Detroit|42.3314|-83.0458
US|America/Kentucky/Louisville|38.2542|-85.7594
US|America/Kentucky/Monticello|36.8297|-84.8492
US|America/Indiana/Indianapolis|39.7683|-86.1581
US|America/Indiana/Vincennes|38.6772|-87.5286
US|America/Indiana/Winamac|41.0514|-86.6031
US|America/Indiana/Marengo|38.3756|-86.3447
US|America/Indiana/Petersburg|38.4919|-87.2786
US|America/Indiana/Vevay|38.7478|-85.0672
US|America/Chicago|41.8500|-87.6500
US|America/Indiana/Tell_City|37.9531|-86.7614
US|America/Indiana/Knox|41.2958|-86.6250
US|America/Menominee|45.1078|-87.6142
US|America/North_Dakota/Center|47.1164|-101.2992
US|America/North_Dakota/New_Salem|46.8450|-101.4108
US|America/North_Dakota/Beulah|47.2642|-101.7778
US|America/Denver|39.7392|-104.9842
US|America/Boise|43.6136|-116.2025
US|America/Phoenix|33.4483|-112.0733
US|America/Los_Angeles|34.0522|-118.2428
US|America/Anchorage|61.2181|-149.9003
US|America/Juneau|58.3019|-134.4197
US|America/Sitka|57.1764|-135.3019
US|America/Metlakatla|55.1269|-131.5764
US|America/Yakutat|59.5469|-139.7272
US|America/Nome|64.5011|-165.4064
US|America/Adak|51.8800|-176.6581
US|Pacific/Honolulu|21.3069|-157.8583
UY|America/Montevideo|-34.9092|-56.2125
UZ|Asia/Samarkand|39.6667|66.8000
UZ|Asia/Tashkent|41.3333|69.3000
VA|Europe/Vatican|41.9022|12.4531
VC|America/St_Vincent|13.1500|-61.2333
VE|America/Caracas|10.5000|-66.9333
VG|America/Tortola|18.4500|-64.6167
VI|America/St_Thomas|18.3500|-64.9333
VN|Asia/Ho_Chi_Minh|10.7500|106.6667
VU|Pacific/Efate|-17.6667|168.4167
WF|Pacific/Wallis|-13.3000|-176.1667
WS|Pacific/Apia|-13.8333|-171.7333
YE|Asia/Aden|12.7500|45.2000
YT|Indian/Mayotte|-12.7833|45.2333
ZA|Africa/Johannesburg|-26.2500|28.0000
ZM|Africa/Lusaka|-15.4167|28.2833
ZW|Africa/Harare|-17.8333|31.0500
"""
}

private struct TimeZoneGroup: Identifiable {
    let offset: Int
    let regions: [TimeZoneRegion]

    var id: Int { offset }
    var zone: TimeZone { TimeZone(secondsFromGMT: offset) ?? .current }
}

/// The "時區" page of the favorites.
struct TimeZoneRegionsView: View {
    let onTeleport: (CoordinateFavorite) -> Void

    @State private var search = ""

    private var groups: [TimeZoneGroup] {
        let now = Date()
        let needle = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        var buckets: [Int: [TimeZoneRegion]] = [:]
        for region in TimeZoneRegionTable.all {
            guard let zone = TimeZone(identifier: region.zoneID) else { continue }
            let offset = zone.secondsFromGMT(for: now)
            if !needle.isEmpty {
                let label = TimeZoneFormat.offsetLabel(TimeZone(secondsFromGMT: offset) ?? zone, at: now).lowercased()
                guard region.searchText.contains(needle) || label.contains(needle) else { continue }
            }
            buckets[offset, default: []].append(region)
        }

        return buckets.keys.sorted().map { offset in
            let regions = (buckets[offset] ?? []).sorted {
                ($0.countryName, $0.city) < ($1.countryName, $1.city)
            }
            return TimeZoneGroup(offset: offset, regions: regions)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("搜尋國家或城市", text: $search)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .padding(.horizontal)
                .padding(.bottom, 8)

            List {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.regions) { region in
                            Button {
                                teleport(to: region)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(region.countryName) · \(region.city)")
                                        .foregroundStyle(.primary)
                                    Text(region.zoneID)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                    } header: {
                        TimelineView(.everyMinute) { context in
                            Text("\(TimeZoneFormat.clockString(group.zone, at: context.date)) (\(TimeZoneFormat.offsetLabel(group.zone, at: context.date)))")
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                        }
                    }
                }
            }
            .listStyle(.plain)

            HintFooter(text: "點一下瞬移到那個地區的代表位置。標題是現在那個時區的時間（24 小時制）和 UTC 偏移。")
        }
    }

    private func teleport(to region: TimeZoneRegion) {
        onTeleport(CoordinateFavorite(
            name: "\(region.countryName) · \(region.city)",
            latitude: region.latitude,
            longitude: region.longitude,
            categoryID: nil,
            countryCode: region.country,
            timeZoneID: region.zoneID
        ))
    }
}
