# =====================================================================
# cache.asm  -  Cache unificada (instrucoes e dados) da maquina simulada
# ---------------------------------------------------------------------
# 8 vagas de 8 bytes (2 palavras). O modo vem de modo_cache:
#   0 = mapeamento direto : vaga = bloco mod 8, etiqueta = bloco / 8
#   1 = two-way com LRU   : conjunto = bloco mod 4, etiqueta = bloco / 4
#                           vagas do conjunto: conjunto*2 e conjunto*2 + 1
# Escrita: write-allocate (na falta, traz o bloco antes) e write-through
# (grava na cache e na memoria).
#
# Rotinas publicas:
#   ler_palavra($a0 = endereco, $a1 = tipo 0 FETCH / 1 LW)
#       -> $v0 = valor lido, $v1 = erro (0 = ok)
#   escrever_palavra($a0 = endereco, $a1 = valor)
#       -> $v1 = erro (0 = ok)
#   decompor_endereco($a0 = endereco)
#       grava dec_bloco, dec_tag, dec_idx e dec_off; preserva $a0-$a3
#   cache_reinicializar
#       marca todas as vagas como livres e zera o LRU
#
# Erro ($v1 = 1): endereco desalinhado ou fora de 0..1020. Nesse caso
# nada e acessado nem registrado.
#
# Vetores usados (dados.asm), todos indexados pela vaga (0..7):
#   c_valid  1 = vaga ocupada
#   c_tag    etiqueta do bloco guardado
#   c_dado0  palavra do offset 0     c_dado1  palavra do offset 4
#   c_lru    por conjunto (0..3): via (0 ou 1) usada ha mais tempo, que
#            e a proxima a sair. So e usado no modo two-way.
# =====================================================================

        .globl ler_palavra, escrever_palavra
        .globl decompor_endereco, cache_reinicializar

        .text

# ---------------------------------------------------------------------
# cache_reinicializar: esvazia a cache
# ---------------------------------------------------------------------
cache_reinicializar:
        li   $t0, 0                  # deslocamento da vaga (0, 4, ..., 28)
        li   $t1, 32
cache_reinicializar_laco:
        sw   $zero, c_valid($t0)
        sw   $zero, c_tag($t0)
        sw   $zero, c_dado0($t0)
        sw   $zero, c_dado1($t0)
        addiu $t0, $t0, 4
        bne  $t0, $t1, cache_reinicializar_laco

        sw   $zero, c_lru            # 4 conjuntos
        sw   $zero, c_lru+4
        sw   $zero, c_lru+8
        sw   $zero, c_lru+12
        jr   $ra

# ---------------------------------------------------------------------
# decompor_endereco($a0 = endereco)
# Uma unica rotina para os dois modos; so muda quantos bits sao indice.
# Altera apenas $t0-$t2.
# ---------------------------------------------------------------------
decompor_endereco:
        andi $t0, $a0, 7             # posicao no bloco (0 ou 4)
        sw   $t0, dec_off
        srl  $t0, $a0, 3             # bloco = endereco / 8
        sw   $t0, dec_bloco

        lw   $t1, modo_cache
        bnez $t1, decompor_endereco_twoway

        andi $t1, $t0, 7             # direta: vaga = bloco mod 8
        srl  $t2, $t0, 3             #         etiqueta = bloco / 8
        j    decompor_endereco_fim
decompor_endereco_twoway:
        andi $t1, $t0, 3             # two-way: conjunto = bloco mod 4
        srl  $t2, $t0, 2             #          etiqueta = bloco / 4
decompor_endereco_fim:
        sw   $t1, dec_idx
        sw   $t2, dec_tag
        jr   $ra

# ---------------------------------------------------------------------
# cache_acessar($a0 = endereco)      (rotina interna)
# Procura o bloco do endereco; na falta, traz o bloco da memoria para a
# vaga escolhida. Atualiza o LRU em todo acesso (HIT ou MISS).
# Devolve: $v0 = deslocamento da vaga onde o bloco esta (vaga * 4)
#          $a2 = 1 HIT / 0 MISS
#          $a3 = 1 se um bloco valido foi jogado fora, senao 0
# Preserva $a0 e $a1. Altera $t0-$t5.
# ---------------------------------------------------------------------
cache_acessar:
        addiu $sp, $sp, -4
        sw   $ra, 0($sp)

        jal  decompor_endereco
        lw   $t0, dec_idx
        lw   $t1, dec_tag
        li   $a3, 0

        lw   $t2, modo_cache
        bnez $t2, cache_acessar_twoway

        # ---------- mapeamento direto: uma unica vaga possivel ----------
        sll  $v0, $t0, 2             # deslocamento da vaga
        lw   $t3, c_valid($v0)
        beqz $t3, cache_acessar_miss # vaga livre: falta sem substituicao
        lw   $t4, c_tag($v0)
        beq  $t4, $t1, cache_acessar_hit
        li   $a3, 1                  # ocupada por outro bloco: substitui
        j    cache_acessar_miss

        # ---------- two-way: duas vagas no conjunto ----------
cache_acessar_twoway:
        sll  $t5, $t0, 3             # deslocamento da via 0 = conjunto*2*4

        lw   $t3, c_valid($t5)       # via 0 tem o bloco?
        beqz $t3, cache_acessar_via1
        lw   $t4, c_tag($t5)
        bne  $t4, $t1, cache_acessar_via1
        li   $t2, 0
        j    cache_acessar_hit_twoway
cache_acessar_via1:
        addiu $t5, $t5, 4
        lw   $t3, c_valid($t5)       # via 1 tem o bloco?
        beqz $t3, cache_acessar_escolhe
        lw   $t4, c_tag($t5)
        bne  $t4, $t1, cache_acessar_escolhe
        li   $t2, 1
cache_acessar_hit_twoway:
        move $v0, $t5
        jal  cache_acessar_lru
        j    cache_acessar_hit

        # falta: via livre (a 0 primeiro) ou, se nao houver, a do LRU
cache_acessar_escolhe:
        sll  $t5, $t0, 3             # volta para a via 0
        li   $t2, 0
        lw   $t3, c_valid($t5)
        beqz $t3, cache_acessar_escolhida
        li   $t2, 1
        lw   $t3, c_valid+4($t5)
        beqz $t3, cache_acessar_escolhida
        sll  $t3, $t0, 2
        lw   $t2, c_lru($t3)         # as duas ocupadas: sai a mais antiga
        li   $a3, 1
cache_acessar_escolhida:
        sll  $t3, $t2, 2
        addu $v0, $t5, $t3           # deslocamento da vaga escolhida
        jal  cache_acessar_lru

        # ---------- falta: copia o bloco inteiro (2 palavras) ----------
cache_acessar_miss:
        lw   $t3, dec_bloco
        sll  $t3, $t3, 3             # endereco do inicio do bloco
        lw   $t4, memoria($t3)
        sw   $t4, c_dado0($v0)
        lw   $t4, memoria+4($t3)
        sw   $t4, c_dado1($v0)
        sw   $t1, c_tag($v0)
        li   $t3, 1
        sw   $t3, c_valid($v0)
        li   $a2, 0
        j    cache_acessar_fim

cache_acessar_hit:
        li   $a2, 1
cache_acessar_fim:
        lw   $ra, 0($sp)
        addiu $sp, $sp, 4
        jr   $ra

# Anota o uso da via $t2 do conjunto $t0: a outra via passa a ser a
# usada ha mais tempo. Altera $t3 e $t4.
cache_acessar_lru:
        xori $t3, $t2, 1
        sll  $t4, $t0, 2
        sw   $t3, c_lru($t4)
        jr   $ra

# ---------------------------------------------------------------------
# cache_validar($a0 = endereco)      (rotina interna)
# $v1 = 0 se o endereco e multiplo de 4 e esta em 0..1020, senao 1.
# ---------------------------------------------------------------------
cache_validar:
        li   $v1, 1
        andi $t0, $a0, 3
        bnez $t0, cache_validar_fim
        sltiu $t0, $a0, 1024         # sem sinal: negativo tambem falha
        beqz $t0, cache_validar_fim
        li   $v1, 0
cache_validar_fim:
        jr   $ra

# ---------------------------------------------------------------------
# ler_palavra($a0 = endereco, $a1 = tipo 0 FETCH / 1 LW)
# -> $v0 = valor, $v1 = erro
# ---------------------------------------------------------------------
ler_palavra:
        addiu $sp, $sp, -12
        sw   $ra, 0($sp)
        sw   $s0, 4($sp)
        sw   $s1, 8($sp)

        li   $v0, 0
        jal  cache_validar
        bnez $v1, ler_palavra_fim

        move $s0, $a1                # $s0 = tipo
        jal  cache_acessar           # $v0 = vaga*4, $a2 = hit, $a3 = substituiu

        lw   $t0, dec_off            # escolhe a palavra dentro do bloco
        bnez $t0, ler_palavra_dado1
        lw   $s1, c_dado0($v0)
        j    ler_palavra_registra
ler_palavra_dado1:
        lw   $s1, c_dado1($v0)

ler_palavra_registra:
        move $a1, $a0                # endereco
        move $a0, $s0                # tipo
        jal  registrar_acesso

        move $v0, $s1
        li   $v1, 0
ler_palavra_fim:
        lw   $ra, 0($sp)
        lw   $s0, 4($sp)
        lw   $s1, 8($sp)
        addiu $sp, $sp, 12
        jr   $ra

# ---------------------------------------------------------------------
# escrever_palavra($a0 = endereco, $a1 = valor) -> $v1 = erro
# Conta como 1 acesso do tipo SW.
# ---------------------------------------------------------------------
escrever_palavra:
        addiu $sp, $sp, -4
        sw   $ra, 0($sp)

        jal  cache_validar
        bnez $v1, escrever_palavra_fim

        jal  cache_acessar           # write-allocate: na falta, traz o bloco

        lw   $t0, dec_off            # grava na cache...
        bnez $t0, escrever_palavra_dado1
        sw   $a1, c_dado0($v0)
        j    escrever_palavra_memoria
escrever_palavra_dado1:
        sw   $a1, c_dado1($v0)
escrever_palavra_memoria:
        sw   $a1, memoria($a0)       # ...e na memoria (write-through)

        move $a1, $a0                # endereco
        li   $a0, 2                  # tipo 2 = SW
        jal  registrar_acesso

        li   $v1, 0
escrever_palavra_fim:
        lw   $ra, 0($sp)
        addiu $sp, $sp, 4
        jr   $ra
