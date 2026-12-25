class_name Characters
extends RefCounted
## Karakter bidak. Semuanya terbuka sejak awal dan gratis. Kemampuan hanya
## berlaku di Mode Cepat; di Klasik karakter cuma penampilan.
## Angka perk adalah persentase dari nilai biasa, disetel lewat
## tests/simulate.gd supaya peluang menang tiap karakter hampir sama.

const LIST: Array[Dictionary] = [
	{"name": "Mandor", "icon": "hard-hat", "perk": "build", "value": 85, "text": "Biaya bangun lebih murah 15%."},
	{"name": "Juragan", "icon": "store", "perk": "rent_in", "value": 110, "text": "Menerima sewa 10% lebih besar."},
	{"name": "Kurir", "icon": "bike", "perk": "rent_out", "value": 88, "text": "Membayar sewa 12% lebih murah."},
	{"name": "Pelaut", "icon": "anchor", "perk": "start", "value": 115, "text": "Lewat Mulai dapat 15% lebih banyak."},
	{"name": "Pengacara", "icon": "scale", "perk": "fee", "value": 0, "text": "Bebas pajak dan lolos dari petak Masuk Penjara."},
	{"name": "Makelar", "icon": "briefcase", "perk": "takeover", "value": 65, "text": "Ambil alih kota lebih murah 35%."},
]


## Persentase untuk satu kemampuan, 100 bila karakter tidak memilikinya.
static func percent(id: int, perk: String) -> int:
	return LIST[id].value if LIST[id].perk == perk else 100


const ROLES := ["Undagi", "Saudagar", "Utusan", "Nakhoda", "Patih", "Panglima"]
const EMBLEMS := ["house", "coins", "scroll-text", "anchor", "crown", "shield-check"]


static func appearance(id: int, royal: bool) -> Dictionary:
	if not royal:
		return LIST[id]
	var text: String = LIST[id].text.replace("kota", "kerajaan").replace("Penjara", "Kurungan")
	return {"name": ROLES[id], "icon": EMBLEMS[id], "text": text}
