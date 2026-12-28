# Food list, pictures and scanner

The food stage (`REDFitFoodStage.swift`, `REDFitFoodData.swift`) works without a connection. Search, scan and
cutting out a photo all happen on the iPhone; nothing about a meal leaves it.

## Sources

| What | Source | Terms |
|---|---|---|
| 1'246 basic foods | [Schweizer Nährwertdatenbank](https://naehrwertdaten.ch/de/) V 7.1, Federal Food Safety and Veterinary Office (BLV) | free use, also commercial, with the source named |
| 115'090 packaged products with barcode | [Open Food Facts](https://world.openfoodfacts.org/data): sold in Switzerland, or scanned more than twice in DE/AT/LI | Open Database License (ODbL), attribution and share-alike for the database |
| 155 food pictures and the empty plate, 17 gorilla drawings (`RFGorilla-*`) | generated with Google Flow (Nano Banana 3, then 2.1) for this app, from text only | no pictures or data of the user were uploaded |
| Pictures of single foods | the user's own photos, cut out with Vision on the phone | stay in Application Support |

If the app is ever published, the first two sources also have to be named inside the app.

## Rebuild the list

1. `gunzip -c <export.csv.gz> | tools/food/filter-openfoodfacts.py <out.tsv>` reads the Open Food Facts export and keeps the products above.
2. `tools/food/build-food-db.py` joins it with the BLV spreadsheet into `App/food/food.sqlite` (read-only, FTS5).
   It drops shop codes (13 digits starting with 2), wrong check digits and implausible values.

An unknown barcode is entered once by hand; it becomes an own food and the next scan finds it.

## Rebuild the pictures

`tools/food/cut-series.swift <list.txt> <out-dir>` cuts the foods out of the 2 by 2 and 3 by 3 pictures. The files in
`App/food/<name>.heic` belong to the rows of `RFFoodPhoto.table` and `RFFoodPhoto.dishes` (dishes are looked up first). Foods that lie on the plate have no plate of their own;
drinks and bowls bring theirs and stand beside it. `single` rows show one piece, so two pieces show twice; other foods
are a heap that grows. `tools/food/fade-black.swift` turns the black ground of the gorilla drawings transparent.

Sugar, fibre, saturated fat and salt are optional in both sources; a missing value shows as "keine Angabe", never as 0.
Kitchen measures (ladle, slice, handful) are estimates and are marked "ca." when the grams do not match them exactly.
