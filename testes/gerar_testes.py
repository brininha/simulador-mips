# Gerador auxiliar dos arquivos de teste t01-t16 (ferramenta de apoio,
# nao faz parte do simulador). Uso: python3 testes/gerar_testes.py
import os

OUT = os.path.dirname(os.path.abspath(__file__))
os.makedirs(OUT, exist_ok=True)

def r_type(rs, rt, rd, shamt, funct):
    return (rs << 21) | (rt << 16) | (rd << 11) | (shamt << 6) | funct

def i_type(op, rs, rt, imm):
    return (op << 26) | (rs << 21) | (rt << 16) | (imm & 0xFFFF)

def binstr(w):
    return format(w & 0xFFFFFFFF, "032b")

def hexs(w):
    return "0x%08X" % (w & 0xFFFFFFFF)

# nomes de registradores MIPS usados nos testes
R = {"R0":0,"R8":8,"R9":9,"R10":10,"R11":11,"R12":12}

# instrucoes do exemplo do enunciado (slide 27)
I = {}
I["addi_r8_42"]   = i_type(0x08, R["R0"], R["R8"], 42)          # ADDI R8,R0,42
I["sw_r8_512"]    = i_type(0x2B, R["R0"], R["R8"], 512)         # SW   R8,512(R0)
I["sw_r8_576"]    = i_type(0x2B, R["R0"], R["R8"], 576)         # SW   R8,576(R0)
I["lw_r9_512"]    = i_type(0x23, R["R0"], R["R9"], 512)         # LW   R9,512(R0)
I["lw_r10_576"]   = i_type(0x23, R["R0"], R["R10"], 576)        # LW   R10,576(R0)

EXEMPLO = [I["addi_r8_42"], I["sw_r8_512"], I["sw_r8_576"],
           I["lw_r9_512"], I["lw_r10_576"]]

def w(name, data: bytes):
    p = os.path.join(OUT, name)
    with open(p, "wb") as f:
        f.write(data)
    print(f"{name}: {len(data)} bytes")
    return p

def lines(words, sep=b"\n", final=True):
    out = sep.join(binstr(x).encode() for x in words)
    if final:
        out += sep
    return out

# ---------- t01: exemplo do enunciado ----------
w("t01_exemplo.txt", lines(EXEMPLO))

# ---------- t02: linha 3 com 31 caracteres ----------
l = [binstr(EXEMPLO[0]), binstr(EXEMPLO[1]),
     binstr(EXEMPLO[2])[:31], binstr(EXEMPLO[3])]
w("t02_curta.txt", ("\n".join(l) + "\n").encode())

# ---------- t03: linha 2 com 33 caracteres (todos 0/1) ----------
l = [binstr(EXEMPLO[0]), binstr(EXEMPLO[1]) + "0", binstr(EXEMPLO[2])]
w("t03_longa.txt", ("\n".join(l) + "\n").encode())

# ---------- t04: '2' no meio de uma linha de 32 chars (coluna 7) ----------
s = list(binstr(EXEMPLO[1]))
s[6] = "2"                      # posicao 7 (base 1)
l = [binstr(EXEMPLO[0]), "".join(s), binstr(EXEMPLO[2])]
w("t04_char.txt", ("\n".join(l) + "\n").encode())

# ---------- t04b: espaco no meio / no fim ----------
s = list(binstr(EXEMPLO[1]))
s[10] = " "
l = [binstr(EXEMPLO[0]), binstr(EXEMPLO[1]), "".join(s), binstr(EXEMPLO[2])]
w("t04b_espaco.txt", ("\n".join(l) + "\n").encode())

s = list(binstr(EXEMPLO[2]))
s.append(" ")                  # 32 bits + espaco no fim (coluna 33)
l = [binstr(EXEMPLO[0]), binstr(EXEMPLO[1]), "".join(s)]
w("t04c_espaco_fim.txt", ("\n".join(l) + "\n").encode())

# ---------- t05: arquivo de 0 bytes ----------
w("t05_vazio.txt", b"")

# ---------- t05b: so linhas em branco ----------
w("t05b_brancos.txt", b"\n\n\r\n\n")

# ---------- t06: CRLF sem newline final ----------
w("t06_crlf.txt", lines(EXEMPLO, sep=b"\r\n", final=False))

# ---------- t06b: quebras misturadas + newline final ----------
parts = []
seps = [b"\r\n", b"\n", b"\r\n", b"\n", b"\r\n"]
for i, x in enumerate(EXEMPLO):
    parts.append(binstr(x).encode())
    parts.append(seps[i])
w("t06b_misto.txt", b"".join(parts))

# ---------- t07: 65 instrucoes (erro 6) ----------
addi1 = i_type(0x08, R["R0"], R["R8"], 1)      # ADDI R8,R0,1 = 0x20080001
w("t07_65.txt", lines([addi1]*65))

# ---------- t07b: exatamente 64 ----------
w("t07b_64.txt", lines([addi1]*64))

# ---------- t08: imediatos negativos/extremos ----------
t08 = [i_type(0x08, R["R0"], R["R8"], -1 & 0xFFFF),     # ADDI R8,R0,-1
       i_type(0x08, R["R0"], R["R9"], -32768 & 0xFFFF), # ADDI R9,R0,-32768
       i_type(0x08, R["R0"], R["R10"], 32767),          # ADDI R10,R0,32767
       i_type(0x08, R["R8"], R["R11"], -1 & 0xFFFF)]     # ADDI R11,R8,-1
w("t08_imm.txt", lines(t08))

# ---------- t09: escrita/leitura em R0 ----------
t09 = [i_type(0x08, R["R0"], R["R0"], 5),              # ADDI R0,R0,5
       i_type(0x08, R["R0"], R["R8"], 7),              # ADDI R8,R0,7
       r_type(R["R8"], R["R8"], R["R0"], 0, 0x20)]      # ADD  R0,R8,R8
w("t09_r0.txt", lines(t09))

# ---------- t10: mesmo bloco (256 e 260 -> bloco 32) ----------
t10 = [i_type(0x23, R["R0"], R["R9"], 256),            # LW R9,256(R0)
       i_type(0x23, R["R0"], R["R10"], 260)]           # LW R10,260(R0)
w("t10_bloco.txt", lines(t10))

# ---------- t11: conflito / LRU two-way ----------
t11 = [i_type(0x23, R["R0"], R["R9"], 512),            # bloco 64
       i_type(0x23, R["R0"], R["R10"], 576),           # bloco 72
       i_type(0x23, R["R0"], R["R11"], 640),           # bloco 80
       i_type(0x23, R["R0"], R["R9"], 576),            # bloco 72
       i_type(0x23, R["R0"], R["R10"], 512)]           # bloco 64
w("t11_conflito.txt", lines(t11))

# ---------- t12: offsets nao alinhados ----------
t12 = [i_type(0x08, R["R0"], R["R8"], 42),             # ADDI R8,R0,42
       i_type(0x2B, R["R0"], R["R8"], 514),            # SW  R8,514(R0)
       i_type(0x23, R["R0"], R["R9"], 2048),           # LW  R9,2048(R0)
       i_type(0x08, R["R0"], R["R10"], 1)]             # ADDI R10,R0,1
w("t12_end.txt", lines(t12))

# ---------- t13: coerencia ----------
t13 = [i_type(0x08, R["R0"], R["R8"], 42),             # ADDI R8,R0,42
       i_type(0x2B, R["R0"], R["R8"], 512),            # SW  R8,512(R0)
       i_type(0x23, R["R0"], R["R9"], 576),
       i_type(0x23, R["R0"], R["R11"], 640),
       i_type(0x23, R["R0"], R["R12"], 704),
       i_type(0x23, R["R0"], R["R10"], 512)]
w("t13_coerencia.txt", lines(t13))

# ---------- t14: overflow em ADD ("da a volta", sem trap) ----------
t14 = [i_type(0x08, R["R0"], R["R8"], 32767)]          # ADDI R8,R0,32767
t14 += [r_type(R["R8"], R["R8"], R["R8"], 0, 0x20)]*16  # 16x ADD R8,R8,R8
t14 += [r_type(R["R8"], R["R8"], R["R9"], 0, 0x20)]     # ADD R9,R8,R8
w("t14_add.txt", lines(t14))

# ---------- t15: linhas em branco no inicio, meio e fim ----------
# 2 linhas em branco no inicio, 1 no meio, 2 no fim (LF em tudo)
parts = [b"", b""]                       # linhas em branco iniciais
for i, x in enumerate(EXEMPLO):
    if i == 2:
        parts.append(b"")                # linha em branco no meio
    parts.append(binstr(x).encode())
parts += [b"", b""]                      # linhas em branco finais
data = b"\n".join(parts) + b"\n"
w("t15_brancos.txt", data)

# ---------- t16 (extra): BOM UTF-8 + exemplo ----------
w("t16_bom.txt", b"\xef\xbb\xbf" + lines(EXEMPLO, final=False) + b"\n")

# ---------- relatorio de hexas esperados ----------
print("\n--- hexas ---")
for k, v in I.items():
    print(k, hexs(v))
print("addi1", hexs(addi1))
print("add_r8_r8_r8", hexs(r_type(8,8,8,0,0x20)))
print("add_r9_r8_r8", hexs(r_type(8,8,9,0,0x20)))
print("add_r0_r8_r8", hexs(r_type(8,8,0,0,0x20)))
r8 = 32767
for _ in range(16):
    r8 = (r8 * 2) & 0xFFFFFFFF
r9 = (r8 * 2) & 0xFFFFFFFF
print("t14 esperado: R8=%s R9=%s" % (hex(r8), hex(r9)))
