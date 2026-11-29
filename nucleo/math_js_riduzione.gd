class_name MathJsRiduzione
extends RefCounted
## La riduzione dell'argomento di sin e cos per i valori grandi (|x| > 2^19*pi/2), come __ieee754_rem_pio2 -> __kernel_rem_pio2 di fdlibm (V8): il prodotto per 2/pi a 24 bit per volta.
## Serve a MathJs: i semi dei disegni (hash a 32 bit) finiscono dentro un seno.
## Le cifre di 2/pi, 24 bit per volta (two_over_pi di fdlibm).
const _DUE_SU_PI: Array = [0xA2F983, 0x6E4E44, 0x1529FC, 0x2757D1, 0xF534DD, 0xC0DB62, 0x95993C, 0x439041, 0xFE5163, 0xABDEBB, 0xC561B7, 0x246E3A, 0x424DD2, 0xE00649, 0x2EEA09, 0xD1921C, 0xFE1DEB, 0x1CB129, 0xA73EE8, 0x8235F5, 0x2EBB44, 0x84E99C, 0x7026B4, 0x5F7E41, 0x3991D6, 0x398353, 0x39F49C, 0x845F8B, 0xBDF928, 0x3B1FF8, 0x97FFDE, 0x05980F, 0xEF2F11, 0x8B5A0A, 0x6D1F6D, 0x367ECF, 0x27CB09, 0xB74F46, 0x3F669E, 0x5FEA2D, 0x7527BA, 0xC7EBE5, 0xF17B3D, 0x0739F7, 0x8A5292, 0xEA6BFB, 0x5FB11F, 0x8D5D08, 0x560330, 0x46FC7B, 0x6BABF0, 0xCFBC20, 0x9AF436, 0x1DA9E3, 0x91615E, 0xE61B08, 0x659985, 0x5F14A0, 0x68408D, 0xFFD880, 0x4D7327, 0x310606, 0x1556CA, 0x73A8C9, 0x60E27B, 0xC08C6B]

## I pezzi di pi/2 da 24 bit (PIo2 di fdlibm), come bit esatti.
static var _PIO2: PackedFloat64Array = MathJs._costanti(["3ff921fb40000000", "3e74442d00000000", "3cf8469880000000", "3b78cc5160000000", "39f01b8380000000", "387a252040000000", "36e3822280000000", "3569f31d00000000"])


## __kernel_rem_pio2(x, y, e0, nx, prec=2, two_over_pi): riduce un argomento grande a [-pi/4, pi/4] con precisione maggiore del doppio. Restituisce [n & 7, y0, y1].
static func kernel_rem_pio2(x: Array, e0: int, nx: int) -> Array:
	var due24: float = 16777216.0
	var duen24: float = 1.0 / 16777216.0
	var jk: int = 4   # init_jk[2]
	var jp: int = jk
	var jx: int = nx - 1
	var jv: int = (e0 - 3) / 24
	if jv < 0:
		jv = 0
	var q0: int = e0 - 24 * (jv + 1)
	var f: Array = []
	f.resize(40)
	var q: Array = []
	q.resize(40)
	var iq: Array = []
	iq.resize(40)
	var fq: Array = []
	fq.resize(40)
	f.fill(0.0)
	q.fill(0.0)
	iq.fill(0)
	fq.fill(0.0)
	var j: int = jv - jx
	var m: int = jx + jk
	for i in m + 1:
		f[i] = 0.0 if j < 0 else float(_DUE_SU_PI[j])
		j += 1
	for i in jk + 1:
		var fw0: float = 0.0
		for jj in jx + 1:
			fw0 += x[jj] * f[jx + i - jj]
		q[i] = fw0
	var jz: int = jk
	var z: float
	var fw: float
	var n: int
	var ih: int
	while true:   # recompute
		var i2: int = 0
		var j2: int = jz
		z = q[jz]
		while j2 > 0:
			fw = float(int(duen24 * z))
			iq[i2] = int(z - due24 * fw)
			z = q[j2 - 1] + fw
			i2 += 1
			j2 -= 1
		z = z * pow(2.0, q0)   # scalbn(z, q0)
		z -= 8.0 * floorf(z * 0.125)   # tolti gli interi >= 8
		n = int(z)
		z -= float(n)
		ih = 0
		if q0 > 0:   # serve iq[jz-1] per determinare n
			var ii: int = int(iq[jz - 1]) >> (24 - q0)
			n += ii
			iq[jz - 1] = int(iq[jz - 1]) - (ii << (24 - q0))
			ih = int(iq[jz - 1]) >> (23 - q0)
		elif q0 == 0:
			ih = int(iq[jz - 1]) >> 23
		elif z >= 0.5:
			ih = 2
		if ih > 0:   # q > 0.5
			n += 1
			var carry: int = 0
			for i3 in jz:   # calcola 1-q
				var jv3: int = iq[i3]
				if carry == 0:
					if jv3 != 0:
						carry = 1
						iq[i3] = 0x1000000 - jv3
				else:
					iq[i3] = 0xffffff - jv3
			if q0 > 0:   # caso raro: una volta su 12
				if q0 == 1:
					iq[jz - 1] = int(iq[jz - 1]) & 0x7fffff
				elif q0 == 2:
					iq[jz - 1] = int(iq[jz - 1]) & 0x3fffff
			if ih == 2:
				z = 1.0 - z
				if carry != 0:
					z -= pow(2.0, q0)
		if z == 0.0:   # serve un nuovo calcolo con piu' cifre?
			var jor: int = 0
			for i4 in range(jz - 1, jk - 1, -1):
				jor |= int(iq[i4])
			if jor == 0:
				var k: int = 1
				while int(iq[jk - k]) == 0:
					k += 1
				for i5 in range(jz + 1, jz + k + 1):
					f[jx + i5] = float(_DUE_SU_PI[jv + i5])
					var fw5: float = 0.0
					for jj5 in jx + 1:
						fw5 += x[jj5] * f[jx + i5 - jj5]
					q[i5] = fw5
				jz += k
				continue
		break
	if z == 0.0:   # via i termini nulli
		jz -= 1
		q0 -= 24
		while int(iq[jz]) == 0:
			jz -= 1
			q0 -= 24
	else:   # spezza z in pezzi da 24 bit se serve
		z = z * pow(2.0, -q0)
		if z >= due24:
			fw = float(int(duen24 * z))
			iq[jz] = int(z - due24 * fw)
			jz += 1
			q0 += 24
			iq[jz] = int(fw)
		else:
			iq[jz] = int(z)
	fw = pow(2.0, q0)   # da interi a virgola mobile
	for i6 in range(jz, -1, -1):
		q[i6] = fw * float(iq[i6])
		fw *= duen24
	for i7 in range(jz, -1, -1):   # PIo2[0..jp] * q[jz..0]
		fw = 0.0
		var k2: int = 0
		while k2 <= jp and k2 <= jz - i7:
			fw += _PIO2[k2] * q[i7 + k2]
			k2 += 1
		fq[jz - i7] = fw
	fw = 0.0   # compressione di fq[] in y[]
	for i8 in range(jz, -1, -1):
		fw += fq[i8]
	var y0: float = fw if ih == 0 else -fw
	fw = fq[0] - fw
	for i9 in range(1, jz + 1):
		fw += fq[i9]
	var y1: float = fw if ih == 0 else -fw
	return [n & 7, y0, y1]

