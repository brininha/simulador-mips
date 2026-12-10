# Gera docs/img/como-funciona.gif, a animacao do README.
# Ferramenta de apoio, nao faz parte do simulador.
# Uso (da raiz do repositorio): python3 docs/gerar_animacao.py
# Requer Pillow (sudo apt install python3-pil).
import os
from PIL import Image, ImageDraw, ImageFont

W, H = 960, 540
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "img", "como-funciona.gif")

FONTES = "/usr/share/fonts/truetype/dejavu/"
def fonte(nome, tam):
    return ImageFont.truetype(FONTES + nome, tam)
F_TIT = fonte("DejaVuSans-Bold.ttf", 30)
F_SUB = fonte("DejaVuSans.ttf", 19)
F_TXT = fonte("DejaVuSans.ttf", 16)
F_NEG = fonte("DejaVuSans-Bold.ttf", 16)
F_MONO = fonte("DejaVuSansMono.ttf", 16)
F_MONO_B = fonte("DejaVuSansMono-Bold.ttf", 16)
F_MONO_P = fonte("DejaVuSansMono.ttf", 13)
F_PEQ = fonte("DejaVuSans.ttf", 13)
F_GRANDE = fonte("DejaVuSans-Bold.ttf", 44)

FUNDO = (247, 247, 250)
TEXTO = (30, 33, 40)
CINZA = (120, 124, 135)
LINHA = (200, 203, 212)
CAIXA = (255, 255, 255)
AZUL = (37, 99, 235)
AZUL_CLARO = (219, 234, 254)
VERDE = (22, 150, 80)
VERDE_CLARO = (220, 245, 228)
VERMELHO = (210, 50, 50)
VERMELHO_CLARO = (253, 226, 226)
LARANJA = (215, 120, 20)
LARANJA_CLARO = (255, 237, 213)
ROXO = (124, 58, 237)
ROXO_CLARO = (237, 233, 254)

# ---------------------------------------------------------------------
# Programa do exemplo do enunciado
# ---------------------------------------------------------------------
PROGRAMA = [
    (0x2008002A, "ADDI R8, R0, 42", "R8 = 0 + 42 = 42"),
    (0xAC080200, "SW   R8, 512(R0)", "Mem[512] = R8 = 42"),
    (0xAC080240, "SW   R8, 576(R0)", "Mem[576] = R8 = 42"),
    (0x8C090200, "LW   R9, 512(R0)", "R9 = Mem[512] = 42"),
    (0x8C0A0240, "LW   R10, 576(R0)", "R10 = Mem[576] = 42"),
]

# acessos a memoria na ordem real: cada instrucao e buscada (FETCH) e
# SW/LW fazem mais um acesso
ACESSOS = []
for i, (_, asm, _) in enumerate(PROGRAMA):
    ACESSOS.append(("FETCH", 4 * i))
    if asm.startswith("SW"):
        ACESSOS.append(("SW", 512 if "512" in asm else 576))
    elif asm.startswith("LW"):
        ACESSOS.append(("LW", 512 if "512" in asm else 576))


def simular_direta():
    vagas = [None] * 8
    passos = []
    for tipo, end in ACESSOS:
        bloco = end // 8
        v = bloco % 8
        hit = vagas[v] == bloco
        expulso = None if hit or vagas[v] is None else vagas[v]
        vagas[v] = bloco
        passos.append(dict(tipo=tipo, end=end, bloco=bloco, onde=v, hit=hit,
                           expulso=expulso, estado=list(vagas)))
    return passos


def simular_twoway():
    conj = [[None, None] for _ in range(4)]
    lru = [0] * 4                     # via usada ha mais tempo em cada conjunto
    passos = []
    for tipo, end in ACESSOS:
        bloco = end // 8
        c = bloco % 4
        expulso = None
        if bloco in conj[c]:
            hit, via = True, conj[c].index(bloco)
        else:
            hit = False
            via = conj[c].index(None) if None in conj[c] else lru[c]
            expulso = conj[c][via]
            conj[c][via] = bloco
        lru[c] = 1 - via              # a outra via passa a ser a menos recente
        passos.append(dict(tipo=tipo, end=end, bloco=bloco, onde=c, via=via, hit=hit,
                           expulso=expulso, estado=[list(x) for x in conj], lru=list(lru)))
    return passos


DIRETA = simular_direta()
TWOWAY = simular_twoway()
HITS_D = sum(p["hit"] for p in DIRETA)
HITS_T = sum(p["hit"] for p in TWOWAY)
assert (HITS_D, sum(p["expulso"] is not None for p in DIRETA)) == (2, 4)
assert (HITS_T, sum(p["expulso"] is not None for p in TWOWAY)) == (4, 1)

# ---------------------------------------------------------------------
# Desenho
# ---------------------------------------------------------------------
quadros = []


def novo(titulo, passo=None):
    img = Image.new("RGB", (W, H), FUNDO)
    d = ImageDraw.Draw(img)
    d.text((40, 28), titulo, font=F_TIT, fill=TEXTO)
    if passo:
        d.text((W - 40, 36), passo, font=F_PEQ, fill=CINZA, anchor="ra")
    d.line((40, 76, W - 40, 76), fill=LINHA, width=2)
    return img, d


def guardar(img, ms):
    quadros.append((img, ms))


def caixa(d, xy, fundo=CAIXA, borda=LINHA, largura=2, raio=10):
    d.rounded_rectangle(xy, radius=raio, fill=fundo, outline=borda, width=largura)


def seta(d, x1, y1, x2, y2, cor=CINZA, largura=3):
    d.line((x1, y1, x2, y2), fill=cor, width=largura)
    import math
    ang = math.atan2(y2 - y1, x2 - x1)
    for s in (2.6, -2.6):
        d.line((x2, y2, x2 - 12 * math.cos(ang + s / 6), y2 - 12 * math.sin(ang + s / 6)),
               fill=cor, width=largura)


def legenda(d, texto, y=H - 52):
    d.text((W // 2, y), texto, font=F_SUB, fill=TEXTO, anchor="ma")


def binario(w):
    return format(w, "032b")


# ---- cena 1: abertura ------------------------------------------------
def cena_abertura():
    img, d = novo("Como funciona o simulador")
    linhas = [
        "Este EP é um processador MIPS de mentira, escrito em Assembly",
        "e executado dentro do simulador MARS.",
        "",
        "Ele lê um programa escrito em 0s e 1s, executa as instruções",
        "numa memória simulada e mede quantas vezes a cache acerta.",
        "",
        "O mesmo programa roda duas vezes, com dois tipos de cache,",
        "para comparar qual aproveita melhor os dados.",
    ]
    for i, l in enumerate(linhas):
        d.text((W // 2, 130 + i * 34), l, font=F_SUB, fill=TEXTO, anchor="ma")
    d.text((W // 2, 430), "Exemplo usado: testes/t01_exemplo.txt (o do enunciado)",
           font=F_TXT, fill=CINZA, anchor="ma")
    guardar(img, 5000)


# ---- cena 2: leitura do arquivo -------------------------------------
def cena_leitura():
    for n in range(1, 6):
        img, d = novo("1. Ler o arquivo", "entrada.asm")
        caixa(d, (40, 100, 450, 360))
        d.text((56, 110), "programa.txt", font=F_NEG, fill=CINZA)
        caixa(d, (510, 100, 920, 360))
        d.text((526, 110), "instruções entendidas", font=F_NEG, fill=CINZA)
        for i, (w, asm, _) in enumerate(PROGRAMA):
            y = 150 + i * 40
            cor = TEXTO if i < n else LINHA
            d.text((56, y), binario(w), font=F_MONO, fill=cor)
            if i < n:
                d.text((526, y), f"0x{w:08X}", font=F_MONO, fill=CINZA)
                d.text((660, y), asm, font=F_MONO_B, fill=AZUL)
        seta(d, 455, 230, 505, 230)
        legenda(d, "Cada linha tem 32 caracteres 0/1. A leitura confere a linha", H - 120)
        legenda(d, "e a transforma num número de 32 bits (uma instrução).", H - 90)
        guardar(img, 900 if n < 5 else 2200)

    # campos da primeira instrucao
    img, d = novo("1. Ler o arquivo", "decodificação")
    b = binario(PROGRAMA[0][0])
    campos = [(b[0:6], "opcode", "8 = ADDI", ROXO, ROXO_CLARO),
              (b[6:11], "rs", "R0", AZUL, AZUL_CLARO),
              (b[11:16], "rt", "R8", VERDE, VERDE_CLARO),
              (b[16:32], "imediato", "42", LARANJA, LARANJA_CLARO)]
    larguras = [int(d.textlength(c[0], font=F_MONO_B)) + 24 for c in campos]
    x = (W - sum(larguras) - 40 * 3) // 2
    d.text((W // 2, 110), "Os bits de cada instrução são recortados em campos:",
           font=F_SUB, fill=TEXTO, anchor="ma")
    for bits, nome, sig, cor, claro in campos:
        larg = int(d.textlength(bits, font=F_MONO_B)) + 24
        caixa(d, (x, 170, x + larg, 215), fundo=claro, borda=cor)
        d.text((x + larg // 2, 192), bits, font=F_MONO_B, fill=cor, anchor="mm")
        d.text((x + larg // 2, 232), nome, font=F_NEG, fill=cor, anchor="ma")
        d.text((x + larg // 2, 256), sig, font=F_TXT, fill=TEXTO, anchor="ma")
        x += larg + 40
    caixa(d, (280, 320, 680, 380), fundo=AZUL_CLARO, borda=AZUL)
    d.text((480, 350), "ADDI R8, R0, 42   →   R8 = R0 + 42", font=F_MONO_B, fill=AZUL, anchor="mm")
    legenda(d, "O simulador aceita 4 instruções: ADD, ADDI, LW (ler da memória) e SW (gravar).", H - 100)
    guardar(img, 6000)


# ---- cena 3: memoria --------------------------------------------------
def desenhar_memoria(d, x, y, valores, destaque=None, acesso=None):
    caixa(d, (x, y, x + 300, y + 330))
    d.text((x + 150, y + 10), "memória simulada (1024 bytes)", font=F_PEQ, fill=CINZA, anchor="ma")
    linhas = [(0, f"0x{PROGRAMA[0][0]:08X}", "código"), (4, f"0x{PROGRAMA[1][0]:08X}", "código"),
              (8, f"0x{PROGRAMA[2][0]:08X}", "código"), (12, f"0x{PROGRAMA[3][0]:08X}", "código"),
              (16, f"0x{PROGRAMA[4][0]:08X}", "código"), (None, "⋮", ""),
              (512, str(valores.get(512, 0)), "dados"), (None, "⋮", ""),
              (576, str(valores.get(576, 0)), "dados"), (None, "⋮", "")]
    for i, (end, val, tipo) in enumerate(linhas):
        yy = y + 36 + i * 28
        if end is None:
            d.text((x + 150, yy + 2), val, font=F_TXT, fill=CINZA, anchor="ma")
            continue
        fundo = CAIXA
        if end == acesso:
            fundo = LARANJA_CLARO
        elif end == destaque:
            fundo = AZUL_CLARO
        d.rectangle((x + 12, yy - 2, x + 288, yy + 22), fill=fundo)
        d.text((x + 20, yy), f"{end:>4}", font=F_MONO, fill=CINZA)
        d.text((x + 80, yy), val, font=F_MONO_B if tipo == "dados" else F_MONO, fill=TEXTO)
        d.text((x + 280, yy + 2), tipo, font=F_PEQ, fill=CINZA, anchor="ra")


def cena_memoria():
    img, d = novo("2. Carregar na memória", "processador.asm → reinicializar")
    desenhar_memoria(d, 330, 95, {})
    d.text((290, 180), "código:\nendereços\n0 a 252", font=F_TXT, fill=TEXTO, anchor="ra", align="right")
    d.text((670, 290), "dados:\nendereços\n256 a 1020", font=F_TXT, fill=TEXTO)
    legenda(d, "As instruções são copiadas para os endereços 0, 4, 8, 12 e 16.", H - 100)
    legenda(d, "Registradores e dados começam zerados.", H - 70)
    guardar(img, 4500)


# ---- cena 4: ciclo de execucao ---------------------------------------
def cena_execucao():
    regs = {}
    mem = {}
    etapas = ["Busca", "Decodifica", "Executa"]
    for i, (w, asm, efeito) in enumerate(PROGRAMA):
        for fase in (0, 2):
            if fase == 2:
                if asm.startswith("ADDI"):
                    regs["R8"] = 42
                elif asm.startswith("SW"):
                    mem[512 if "512" in asm else 576] = 42
                elif asm.startswith("LW"):
                    regs["R9" if "R9" in asm else "R10"] = 42
            img, d = novo("3. Executar o programa", "processador.asm → executar_programa")
            # lista de instrucoes com PC
            caixa(d, (40, 95, 330, 330))
            d.text((56, 105), "programa", font=F_NEG, fill=CINZA)
            for j, (_, a, _) in enumerate(PROGRAMA):
                y = 140 + j * 36
                if j == i:
                    d.rectangle((48, y - 6, 322, y + 24), fill=AZUL_CLARO)
                    d.text((52, y), "PC→", font=F_MONO_B, fill=AZUL)
                d.text((100, y), a, font=F_MONO_B if j == i else F_MONO, fill=TEXTO if j <= i else CINZA)
            # ciclo
            for k, nome in enumerate(etapas):
                x = 370 + k * 125
                ativo = (fase == 0 and k == 0) or (fase == 2 and k > 0)
                caixa(d, (x, 100, x + 105, 145), fundo=ROXO_CLARO if ativo else CAIXA,
                      borda=ROXO if ativo else LINHA)
                d.text((x + 52, 122), nome, font=F_NEG, fill=ROXO if ativo else CINZA, anchor="mm")
                if k < 2:
                    seta(d, x + 107, 122, x + 123, 122)
            # registradores
            caixa(d, (370, 170, 610, 330))
            d.text((386, 180), "registradores", font=F_NEG, fill=CINZA)
            for j, r in enumerate(["R8", "R9", "R10"]):
                y = 215 + j * 34
                novo_valor = fase == 2 and asm.startswith(("ADDI", "LW")) and r == asm.split()[1].rstrip(",")
                if novo_valor:
                    d.rectangle((380, y - 4, 600, y + 24), fill=VERDE_CLARO)
                d.text((390, y), f"{r:<4}= {regs.get(r, 0)}", font=F_MONO_B, fill=TEXTO)
            # memoria de dados
            caixa(d, (630, 170, 920, 330))
            d.text((646, 180), "memória (dados)", font=F_NEG, fill=CINZA)
            for j, e in enumerate([512, 576]):
                y = 215 + j * 34
                acessada = fase == 2 and str(e) in asm
                if acessada:
                    d.rectangle((640, y - 4, 910, y + 24), fill=LARANJA_CLARO if asm.startswith("SW") else AZUL_CLARO)
                d.text((650, y), f"Mem[{e}] = {mem.get(e, 0)}", font=F_MONO_B, fill=TEXTO)
            if fase == 0:
                legenda(d, f"Busca: lê a instrução do endereço {4 * i} (PC) e soma 4 no PC.", H - 150)
                legenda(d, "Essa leitura passa pela cache.", H - 120)
            else:
                legenda(d, f"{asm.split()[0]}: {efeito}", H - 150)
                if asm.startswith(("LW", "SW")):
                    legenda(d, "LW e SW também acessam a memória pela cache.", H - 120)
            guardar(img, 1300 if fase == 0 else 2000)

    img, d = novo("3. Executar o programa", "fim do programa")
    caixa(d, (230, 140, 730, 330), fundo=VERDE_CLARO, borda=VERDE)
    d.text((480, 175), "Estado final", font=F_NEG, fill=VERDE, anchor="ma")
    for j, l in enumerate(["R8 = 42    R9 = 42    R10 = 42", "Mem[512] = 42    Mem[576] = 42"]):
        d.text((480, 225 + j * 40), l, font=F_MONO_B, fill=TEXTO, anchor="ma")
    legenda(d, "Foram 9 acessos à memória: 5 buscas de instrução, 2 SW e 2 LW.", H - 120)
    legenda(d, "Agora a pergunta é: quantos deles a cache conseguiu adiantar?", H - 90)
    guardar(img, 5000)


# ---- cena 5: o que e a cache -----------------------------------------
def cena_cache_intro():
    img, d = novo("4. O que é a cache")
    caixa(d, (70, 140, 330, 300), fundo=VERDE_CLARO, borda=VERDE)
    d.text((200, 165), "cache", font=F_NEG, fill=VERDE, anchor="ma")
    d.text((200, 200), "pequena e rápida\n8 vagas de 8 bytes", font=F_TXT, fill=TEXTO, anchor="ma", align="center")
    caixa(d, (630, 140, 890, 300), fundo=AZUL_CLARO, borda=AZUL)
    d.text((760, 165), "memória", font=F_NEG, fill=AZUL, anchor="ma")
    d.text((760, 200), "grande e lenta\n1024 bytes", font=F_TXT, fill=TEXTO, anchor="ma", align="center")
    caixa(d, (390, 120, 570, 200), fundo=CAIXA)
    d.text((480, 135), "processador", font=F_NEG, fill=TEXTO, anchor="ma")
    seta(d, 390, 175, 335, 210, cor=VERDE)
    seta(d, 335, 260, 625, 260, cor=AZUL)
    d.text((480, 268), "se não estiver na cache, busca o bloco", font=F_PEQ, fill=CINZA, anchor="ma")
    d.text((200, 320), "HIT = já estava na cache", font=F_NEG, fill=VERDE, anchor="ma")
    d.text((200, 345), "MISS = precisou buscar", font=F_NEG, fill=VERMELHO, anchor="ma")
    legenda(d, "A memória é dividida em blocos de 8 bytes (2 instruções ou 2 dados):", H - 130)
    legenda(d, "bloco = endereço ÷ 8.  Endereço 4 está no bloco 0; 512 no bloco 64; 576 no 72.", H - 100)
    legenda(d, "Quando a vaga já tem outro bloco, ele é substituído.", H - 70)
    guardar(img, 7000)


# ---- cenas 6 e 7: as duas caches -------------------------------------
def lista_acessos(d, passos, atual):
    caixa(d, (40, 95, 370, 445))
    d.text((56, 104), "acesso      end   bloco   resultado", font=F_PEQ, fill=CINZA)
    for j, p in enumerate(passos):
        y = 130 + j * 34
        if j == atual:
            d.rectangle((46, y - 5, 364, y + 25), fill=AZUL_CLARO)
        cor = TEXTO if j <= atual else LINHA
        d.text((56, y), f"{p['tipo']:<6}{p['end']:>5}{p['bloco']:>7}", font=F_MONO, fill=cor)
        if j <= atual:
            res = "HIT" if p["hit"] else "MISS"
            d.text((282, y), res, font=F_MONO_B, fill=VERDE if p["hit"] else VERMELHO)


def placar(d, passos, atual, x=400, y=455):
    hits = sum(p["hit"] for p in passos[:atual + 1])
    total = atual + 1
    d.text((x, y), f"HIT {hits}   MISS {total - hits}   de {total} acessos", font=F_NEG, fill=TEXTO)


def bloco_txt(b):
    return "vazia" if b is None else f"bloco {b}"


def cena_direta():
    for t, p in enumerate(DIRETA):
        img, d = novo("5. Cache de mapeamento direto", "rodada 1")
        lista_acessos(d, DIRETA, t)
        d.text((400, 98), "vaga = bloco mod 8  (cada bloco só tem um lugar)", font=F_TXT, fill=TEXTO)
        for v in range(8):
            y = 130 + v * 38
            b = p["estado"][v]
            fundo, borda = CAIXA, LINHA
            if v == p["onde"]:
                fundo, borda = (VERDE_CLARO, VERDE) if p["hit"] else (VERMELHO_CLARO, VERMELHO)
            caixa(d, (400, y, 680, y + 30), fundo=fundo, borda=borda, raio=6)
            d.text((412, y + 6), f"vaga {v}", font=F_PEQ, fill=CINZA)
            d.text((490, y + 5), bloco_txt(b), font=F_MONO_B if b is not None else F_MONO,
                   fill=TEXTO if b is not None else LINHA)
        msg = f"bloco {p['bloco']} → vaga {p['onde']}: "
        if p["hit"]:
            msg += "já estava lá. HIT!"
        elif p["expulso"] is not None:
            msg += f"MISS, expulsa o bloco {p['expulso']}"
        else:
            msg += "MISS, vaga estava vazia"
        d.text((700, 200), "\n".join(quebrar(msg, 22)), font=F_NEG,
               fill=VERDE if p["hit"] else VERMELHO, spacing=6)
        placar(d, DIRETA, t)
        if p["bloco"] in (64, 72) and t >= 4:
            d.text((700, 330), "Os blocos 64 e 72\ncaem na mesma vaga 0\ne ficam se expulsando.",
                   font=F_TXT, fill=LARANJA, spacing=6)
        guardar(img, 2000)
    guardar(quadros[-1][0], 2500)


def quebrar(texto, n):
    linhas, atual = [], ""
    for palavra in texto.split():
        if len(atual) + len(palavra) + 1 > n and atual:
            linhas.append(atual)
            atual = palavra
        else:
            atual = (atual + " " + palavra).strip()
    linhas.append(atual)
    return linhas


def cena_twoway():
    for t, p in enumerate(TWOWAY):
        img, d = novo("6. Cache two-way (2 vias, LRU)", "rodada 2")
        lista_acessos(d, TWOWAY, t)
        d.text((400, 98), "conjunto = bloco mod 4  (2 lugares por conjunto)", font=F_TXT, fill=TEXTO)
        for c in range(4):
            y = 130 + c * 76
            d.text((400, y + 22), f"conj. {c}", font=F_PEQ, fill=CINZA)
            for via in range(2):
                x = 460 + via * 120
                b = p["estado"][c][via]
                fundo, borda = CAIXA, LINHA
                if c == p["onde"] and via == p["via"]:
                    fundo, borda = (VERDE_CLARO, VERDE) if p["hit"] else (VERMELHO_CLARO, VERMELHO)
                caixa(d, (x, y + 8, x + 110, y + 50), fundo=fundo, borda=borda, raio=6)
                d.text((x + 55, y + 29), bloco_txt(b), font=F_MONO_B if b is not None else F_MONO,
                       fill=TEXTO if b is not None else LINHA, anchor="mm")
            if any(b is not None for b in p["estado"][c]) and None not in p["estado"][c]:
                via_lru = p["lru"][c]
                d.text((460 + via_lru * 120 + 55, y + 54), "menos recente", font=F_PEQ,
                       fill=LARANJA, anchor="ma")
        msg = f"bloco {p['bloco']} → conjunto {p['onde']}: "
        if p["hit"]:
            msg += "já estava lá. HIT!"
        elif p["expulso"] is not None:
            msg += f"MISS, sai o bloco {p['expulso']} (usado há mais tempo)"
        else:
            msg += "MISS, havia lugar livre"
        d.text((720, 200), "\n".join(quebrar(msg, 20)), font=F_NEG,
               fill=VERDE if p["hit"] else VERMELHO, spacing=6)
        placar(d, TWOWAY, t)
        if t >= 6:
            d.text((720, 340), "Agora 64 e 72\ncabem juntos no\nconjunto 0.",
                   font=F_TXT, fill=LARANJA, spacing=6)
        guardar(img, 2000)
    guardar(quadros[-1][0], 2500)


# ---- cena 8: comparacao ----------------------------------------------
def cena_comparacao():
    img, d = novo("7. Resultado: qual cache foi melhor?", "resultados.asm")
    base = 380
    for k, (nome, hits, cor, claro) in enumerate([("Direta", HITS_D, VERMELHO, VERMELHO_CLARO),
                                                   ("Two-way", HITS_T, VERDE, VERDE_CLARO)]):
        x = 260 + k * 280
        pct = hits / 9 * 100
        alt = int(pct / 50 * 230)
        d.rectangle((x, base - alt, x + 160, base), fill=claro, outline=cor, width=3)
        d.text((x + 80, base - alt - 56), f"{pct:.2f}%".replace(".", ","), font=F_GRANDE,
               fill=cor, anchor="ma")
        d.text((x + 80, base + 12), nome, font=F_NEG, fill=TEXTO, anchor="ma")
        d.text((x + 80, base + 36), f"{hits} HITs em 9 acessos", font=F_PEQ, fill=CINZA, anchor="ma")
    d.line((200, base, 760, base), fill=LINHA, width=2)
    legenda(d, "Mesmo programa, mesma memória: com 2 lugares por conjunto,", H - 70)
    legenda(d, "a two-way evita as expulsões e acerta o dobro.", H - 44)
    guardar(img, 7000)


cena_abertura()
cena_leitura()
cena_memoria()
cena_execucao()
cena_cache_intro()
cena_direta()
cena_twoway()
cena_comparacao()

imgs = [q[0].convert("P", palette=Image.ADAPTIVE, colors=64) for q in quadros]
imgs[0].save(SAIDA, save_all=True, append_images=imgs[1:], duration=[q[1] for q in quadros],
             loop=0, optimize=True, disposal=1)
total = sum(q[1] for q in quadros) / 1000
print(f"{SAIDA}: {len(quadros)} quadros, {total:.0f} s, {os.path.getsize(SAIDA) // 1024} KB")
