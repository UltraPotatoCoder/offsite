extends RefCounted
## Letters made of straight strokes on a grid of 3 by 5, from the middle of one end of each
## stroke to the other. Signs can say anything with them.

const L := 0.42
const R := 2.58
const M := 1.5
const B := 0.42
const C := 2.5
const T := 4.58

const STROKES := {
	"A": [[L, B, L, T], [R, B, R, T], [L, T, R, T], [L, 2.2, R, 2.2]],
	"B": [[L, B, L, T], [L, T, 2.2, T], [L, C, 2.2, C], [L, B, 2.2, B], [R, 3.0, R, 4.1], [R, 0.9, R, 2.0]],
	"C": [[L, B, L, T], [L, T, R, T], [L, B, R, B]],
	"D": [[L, B, L, T], [L, T, 1.9, T], [L, B, 1.9, B], [1.9, T, R, 3.8], [1.9, B, R, 1.2], [R, 1.3, R, 3.7]],
	"E": [[L, B, L, T], [L, T, R, T], [L, C, 2.1, C], [L, B, R, B]],
	"F": [[L, B, L, T], [L, T, R, T], [L, C, 2.1, C]],
	"G": [[L, B, L, T], [L, T, R, T], [L, B, R, B], [R, B, R, 2.2], [1.7, 2.2, R, 2.2]],
	"H": [[L, B, L, T], [R, B, R, T], [L, C, R, C]],
	"I": [[0.42, B, 0.42, T]],
	"J": [[R, B, R, T], [L, B, R, B], [L, B, L, 1.5]],
	"K": [[L, B, L, T], [L, 2.3, R, T], [1.1, 2.7, R, B]],
	"L": [[L, B, L, T], [L, B, R, B]],
	"M": [[L, B, L, T], [3.38, B, 3.38, T], [L, T, 1.9, 2.4], [3.38, T, 1.9, 2.4]],
	"N": [[L, B, L, T], [R, B, R, T], [L, T, R, B]],
	"O": [[L, B, L, T], [R, B, R, T], [L, T, R, T], [L, B, R, B]],
	"P": [[L, B, L, T], [L, T, R, T], [L, 2.2, R, 2.2], [R, 2.2, R, T]],
	"Q": [[L, B, L, T], [R, B, R, T], [L, T, R, T], [L, B, R, B], [1.8, 1.4, 2.9, 0.0]],
	"R": [[L, B, L, T], [L, T, R, T], [L, 2.3, R, 2.3], [R, 2.3, R, T], [1.4, 2.2, R, B]],
	"S": [[L, T, R, T], [L, C, R, C], [L, B, R, B], [L, C, L, T], [R, B, R, C]],
	"T": [[L, T, R, T], [M, B, M, T]],
	"U": [[L, B, L, T], [R, B, R, T], [L, B, R, B]],
	"V": [[L, T, M, B], [R, T, M, B]],
	"W": [[L, B, L, T], [3.38, B, 3.38, T], [L, B, 1.9, 2.6], [3.38, B, 1.9, 2.6]],
	"X": [[L, B, R, T], [L, T, R, B]],
	"Y": [[L, T, M, 2.4], [R, T, M, 2.4], [M, B, M, 2.4]],
	"Z": [[L, T, R, T], [L, B, R, B], [L, B, R, T]],
	"0": [[L, B, L, T], [R, B, R, T], [L, T, R, T], [L, B, R, B]],
	"1": [[0.42, B, 0.42, T]],
	"2": [[L, T, R, T], [L, C, R, C], [L, B, R, B], [R, C, R, T], [L, B, L, C]],
	"3": [[L, T, R, T], [L, C, R, C], [L, B, R, B], [R, B, R, T]],
	"4": [[L, C, L, T], [L, C, R, C], [R, B, R, T]],
	"5": [[L, T, R, T], [L, C, R, C], [L, B, R, B], [L, C, L, T], [R, B, R, C]],
	"6": [[L, T, R, T], [L, C, R, C], [L, B, R, B], [L, B, L, T], [R, B, R, C]],
	"7": [[L, T, R, T], [R, B, R, T]],
	"8": [[L, T, R, T], [L, C, R, C], [L, B, R, B], [L, B, L, T], [R, B, R, T]],
	"9": [[L, T, R, T], [L, C, R, C], [L, B, R, B], [L, C, L, T], [R, B, R, T]],
	"-": [[L, C, R, C]],
	".": [[0.42, B, 0.42, B]],
	"+": [[L, C, R, C], [M, 1.4, M, 3.6]],
}
const WIDTHS := { "I": 0.84, "1": 0.84, ".": 0.84, "M": 3.8, "W": 3.8, " ": 1.6 }


static func width(letter: String) -> float:
	return WIDTHS.get(letter.to_upper(), 3.0)


static func strokes(letter: String) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for s: Array in STROKES.get(letter.to_upper(), []):
		found.append(PackedVector2Array([Vector2(s[0], s[1]), Vector2(s[2], s[3])]))
	return found
