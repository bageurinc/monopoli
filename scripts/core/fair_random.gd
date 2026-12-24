class_name FairRandom
extends RefCounted
## Sumber acak yang bisa diperiksa pemain (commit-reveal).
## Sebelum main: tampilkan commitment = SHA256(seed).
## Setelah main: tampilkan seed; semua lemparan bisa dihitung ulang dari
## SHA256("seed:nomor"), jadi hasil tidak mungkin diubah di tengah jalan.

var seed_hex: String
var counter := 0
var _commitment := ""


func _init(p_seed := "") -> void:
	seed_hex = p_seed if p_seed != "" else Crypto.new().generate_random_bytes(16).hex_encode()


## Untuk pemain online: kuncinya ada di server, yang diketahui hanya sidiknya.
static func hidden(p_commitment: String) -> FairRandom:
	var r := FairRandom.new("-")
	r.seed_hex = ""
	r._commitment = p_commitment
	return r


func commitment() -> String:
	return seed_hex.sha256_text() if seed_hex != "" else _commitment


## Bilangan bulat merata 0..n-1 (rejection sampling, tanpa bias modulo).
func next_int(n: int) -> int:
	var limit := 0x100000000 - (0x100000000 % n)
	while true:
		var h := ("%s:%d" % [seed_hex, counter]).sha256_text()
		counter += 1
		var v := h.substr(0, 8).hex_to_int()
		if v < limit:
			return v % n
	return 0


func die() -> int:
	return next_int(6) + 1


func shuffled(n: int) -> Array[int]:
	var a: Array[int] = []
	for i in n:
		a.append(i)
	for i in range(n - 1, 0, -1):
		var j := next_int(i + 1)
		var tmp := a[i]
		a[i] = a[j]
		a[j] = tmp
	return a
