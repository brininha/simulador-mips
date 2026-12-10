# ============================================================
# Frente 4 - impressao, porcentagem, relatorio e comparativo
# Usa (declarados no dados.asm): stats, modo_cache (0 = direta)
# stats + tipo*16 + campo*4  (tipo 0 FETCH, 1 LW, 2 SW)
#   campo 0 acessos, 1 hits, 2 misses, 3 substituicoes
# ============================================================
.data
        .align 2
stats_direta:   .space 48
res_tit_dir:    .asciiz "\n=== Relatorio: mapeamento direto ===\n"
res_tit_two:    .asciiz "\n=== Relatorio: two-way (LRU) ===\n"
res_cab:        .asciiz "TIPO\tACESSOS\tHITS\tMISSES\tSUBST\tTAXA\n"
res_fetch:      .asciiz "FETCH"
res_lw:         .asciiz "LW"
res_sw:         .asciiz "SW"
res_total:      .asciiz "TOTAL"
res_tit_comp:   .asciiz "\n=== Comparativo ===\nMETRICA\t\tDIRETA\tTWO-WAY\n"
res_m_acessos:  .asciiz "Acessos\t\t"
res_m_hits:     .asciiz "Hits\t\t"
res_m_misses:   .asciiz "Misses\t\t"
res_m_subst:    .asciiz "Substituicoes\t"
res_m_taxa:     .asciiz "Taxa de acerto\t"
        .align 2
res_nomes:      .word res_fetch, res_lw, res_sw
res_metricas:   .word res_m_acessos, res_m_hits, res_m_misses, res_m_subst

.text
# ---------- impressao ----------
# imprime_texto($a0 = endereco da string)
imprime_texto:
        li   $v0, 4
        syscall
        jr   $ra

# imprime_numero($a0 = inteiro)
imprime_numero:
        li   $v0, 1
        syscall
        jr   $ra

# imprime_char($a0 = caractere)
imprime_char:
        li   $v0, 11
        syscall
        jr   $ra

# imprime_hex($a0 = valor) -> 0x0000002a
imprime_hex:
        move $t0, $a0
        li   $v0, 11
        li   $a0, '0'
        syscall
        li   $a0, 'x'
        syscall
        li   $t1, 28                    # deslocamento do nibble
imprime_hex_laco:
        srlv $t2, $t0, $t1
        andi $t2, $t2, 0xF
        blt  $t2, 10, imprime_hex_digito
        addiu $t2, $t2, 39              # 'a' - '0' - 10
imprime_hex_digito:
        addiu $a0, $t2, '0'
        syscall
        addiu $t1, $t1, -4
        bgez $t1, imprime_hex_laco
        jr   $ra

# imprime_porcentagem($a0 = parte, $a1 = total) -> 22,22%
# total = 0 imprime 0,00%
imprime_porcentagem:
        li   $t0, 0
        beqz $a1, imprime_porcentagem_print
        li   $t1, 10000
        mul  $t0, $a0, $t1
        srl  $t1, $a1, 1                # + total/2 para arredondar
        addu $t0, $t0, $t1
        divu $t0, $a1
        mflo $t0                        # centesimos de porcento
imprime_porcentagem_print:
        li   $t1, 100
        divu $t0, $t1
        mflo $a0                        # parte inteira
        mfhi $t2                        # 2 casas decimais
        li   $v0, 1
        syscall
        li   $v0, 11
        li   $a0, ','
        syscall
        li   $t1, 10
        divu $t2, $t1
        li   $v0, 1
        mflo $a0
        syscall
        mfhi $a0
        syscall
        li   $v0, 11
        li   $a0, '%'
        syscall
        jr   $ra

# ---------- relatorio da rodada atual ----------
imprimir_relatorio:
        addiu $sp, $sp, -32
        sw   $ra, 28($sp)
        sw   $s0, 24($sp)               # tipo
        sw   $s1, 20($sp)               # campo
        sw   $s2, 16($sp)               # endereco da linha em stats
        # 0..15($sp): totais dos 4 campos
        sw   $zero, 0($sp)
        sw   $zero, 4($sp)
        sw   $zero, 8($sp)
        sw   $zero, 12($sp)

        la   $a0, res_tit_dir
        lw   $t0, modo_cache
        beqz $t0, imprimir_relatorio_titulo
        la   $a0, res_tit_two
imprimir_relatorio_titulo:
        jal  imprime_texto
        la   $a0, res_cab
        jal  imprime_texto

        li   $s0, 0
imprimir_relatorio_tipo:
        sll  $t0, $s0, 2
        lw   $a0, res_nomes($t0)
        jal  imprime_texto
        sll  $t0, $s0, 4
        la   $s2, stats
        addu $s2, $s2, $t0
        li   $s1, 0
imprimir_relatorio_campo:
        li   $a0, 9         
        jal  imprime_char
        sll  $t0, $s1, 2
        addu $t1, $s2, $t0
        lw   $a0, 0($t1)
        addu $t2, $sp, $t0
        lw   $t3, 0($t2)
        addu $t3, $t3, $a0
        sw   $t3, 0($t2)
        jal  imprime_numero
        addiu $s1, $s1, 1
        blt  $s1, 4, imprimir_relatorio_campo
        li   $a0, 9         
        jal  imprime_char
        lw   $a0, 4($s2)                # hits
        lw   $a1, 0($s2)                # acessos
        jal  imprime_porcentagem
        li   $a0, 10        
        jal  imprime_char
        addiu $s0, $s0, 1
        blt  $s0, 3, imprimir_relatorio_tipo

        la   $a0, res_total
        jal  imprime_texto
        li   $s1, 0
imprimir_relatorio_soma:
        li   $a0, 9         
        jal  imprime_char
        sll  $t0, $s1, 2
        addu $t0, $sp, $t0
        lw   $a0, 0($t0)
        jal  imprime_numero
        addiu $s1, $s1, 1
        blt  $s1, 4, imprimir_relatorio_soma
        li   $a0, 9         
        jal  imprime_char
        lw   $a0, 4($sp)
        lw   $a1, 0($sp)
        jal  imprime_porcentagem
        li   $a0, 10        
        jal  imprime_char

        lw   $s2, 16($sp)
        lw   $s1, 20($sp)
        lw   $s0, 24($sp)
        lw   $ra, 28($sp)
        addiu $sp, $sp, 32
        jr   $ra

# ---------- guarda os numeros da rodada direta ----------
salvar_stats_direta:
        li   $t0, 0
salvar_stats_direta_laco:
        lw   $t1, stats($t0)
        sw   $t1, stats_direta($t0)
        addiu $t0, $t0, 4
        blt  $t0, 48, salvar_stats_direta_laco
        jr   $ra

# soma_campo($a0 = base de stats, $a1 = campo) -> $v0 = soma dos 3 tipos
soma_campo:
        sll  $t0, $a1, 2
        addu $t0, $a0, $t0
        lw   $v0, 0($t0)
        lw   $t1, 16($t0)
        addu $v0, $v0, $t1
        lw   $t1, 32($t0)
        addu $v0, $v0, $t1
        jr   $ra

# ---------- comparativo: stats_direta x stats (two-way) ----------
imprimir_comparativo:
        addiu $sp, $sp, -8
        sw   $ra, 4($sp)
        sw   $s0, 0($sp)
        la   $a0, res_tit_comp
        jal  imprime_texto
        li   $s0, 0
imprimir_comparativo_linha:
        sll  $t0, $s0, 2
        lw   $a0, res_metricas($t0)
        jal  imprime_texto
        la   $a0, stats_direta
        move $a1, $s0
        jal  soma_campo
        move $a0, $v0
        jal  imprime_numero
        li   $a0, 9         
        jal  imprime_char
        la   $a0, stats
        move $a1, $s0
        jal  soma_campo
        move $a0, $v0
        jal  imprime_numero
        li   $a0, 10        
        jal  imprime_char
        addiu $s0, $s0, 1
        blt  $s0, 4, imprimir_comparativo_linha

        la   $a0, res_m_taxa
        jal  imprime_texto
        la   $s0, stats_direta
imprimir_comparativo_taxa:
        move $a0, $s0
        li   $a1, 0
        jal  soma_campo                 # acessos
        addiu $sp, $sp, -4
        sw   $v0, 0($sp)
        move $a0, $s0
        li   $a1, 1
        jal  soma_campo                 # hits
        move $a0, $v0
        lw   $a1, 0($sp)
        addiu $sp, $sp, 4
        jal  imprime_porcentagem
        la   $t0, stats
        beq  $s0, $t0, imprimir_comparativo_fim
        li   $a0, 9         
        jal  imprime_char
        la   $s0, stats
        j    imprimir_comparativo_taxa
imprimir_comparativo_fim:
        li   $a0, 10        
        jal  imprime_char
        lw   $s0, 0($sp)
        lw   $ra, 4($sp)
        addiu $sp, $sp, 8
        jr   $ra
