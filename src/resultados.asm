# =====================================================================
# resultados.asm  -  Registro de acessos, estatisticas e relatorio
# ---------------------------------------------------------------------
# Rotinas publicas:
#   registrar_acesso($a0 = tipo, $a1 = endereco, $a2 = hit, $a3 = substituiu)
#       tipo: 0 FETCH, 1 LW, 2 SW   hit: 1 HIT / 0 MISS   substituiu: 0/1
#       Soma 1 em seq_acesso, atualiza os contadores do tipo em stats e
#       imprime uma linha do historico, por exemplo:
#       #3  SW     end=512  bloco=64  tag=8  idx=0  off=0  MISS  substitui
#       Bloco, etiqueta, indice e offset sao lidos de dec_bloco, dec_tag,
#       dec_idx e dec_off (preenchidos por decompor_endereco).
#       Altera apenas $t0-$t3, $a0 e $v0; preserva $a1-$a3 e $s*.
#   stats_reinicializar
#       Zera os contadores de stats e seq_acesso.
#
# Ainda a implementar (por enquanto so retornam):
#   imprimir_relatorio, salvar_stats_direta, imprimir_comparativo
#
# Organizacao de stats (48 bytes): contador = stats + tipo*16 + campo*4
#   campo 0 acessos | 1 hits | 2 misses | 3 substituicoes
# =====================================================================

        .globl registrar_acesso, stats_reinicializar
        .globl imprimir_relatorio, salvar_stats_direta, imprimir_comparativo

        .data
reg_fetch:      .asciiz "FETCH  "
reg_lw:         .asciiz "LW     "
reg_sw:         .asciiz "SW     "
reg_end:        .asciiz "end="
reg_bloco:      .asciiz "  bloco="
reg_tag:        .asciiz "  tag="
reg_idx:        .asciiz "  idx="
reg_off:        .asciiz "  off="
reg_hit:        .asciiz "  HIT"
reg_miss:       .asciiz "  MISS"
reg_subst:      .asciiz "  substitui"

        .text

# ---------------------------------------------------------------------
# registrar_acesso
# ---------------------------------------------------------------------
registrar_acesso:
        # numero sequencial do acesso
        lw   $t0, seq_acesso
        addiu $t0, $t0, 1
        sw   $t0, seq_acesso

        # $t1 = inicio da linha do tipo em stats
        la   $t1, stats
        sll  $t2, $a0, 4             # tipo * 16
        addu $t1, $t1, $t2

        lw   $t3, 0($t1)             # acessos++
        addiu $t3, $t3, 1
        sw   $t3, 0($t1)

        beqz $a2, reg_conta_miss
        lw   $t3, 4($t1)             # hits++
        addiu $t3, $t3, 1
        sw   $t3, 4($t1)
        j    reg_conta_subst
reg_conta_miss:
        lw   $t3, 8($t1)             # misses++
        addiu $t3, $t3, 1
        sw   $t3, 8($t1)
reg_conta_subst:
        beqz $a3, reg_imprime
        lw   $t3, 12($t1)            # substituicoes++
        addiu $t3, $t3, 1
        sw   $t3, 12($t1)

reg_imprime:
        move $t2, $a0                # $t2 = tipo (o $a0 e usado nas syscalls)

        li   $a0, '#'
        li   $v0, 11
        syscall
        move $a0, $t0                # numero do acesso
        li   $v0, 1
        syscall
        li   $a0, ' '
        li   $v0, 11
        syscall
        syscall

        la   $a0, reg_fetch
        beqz $t2, reg_imprime_tipo
        la   $a0, reg_lw
        li   $t3, 1
        beq  $t2, $t3, reg_imprime_tipo
        la   $a0, reg_sw
reg_imprime_tipo:
        li   $v0, 4
        syscall

        la   $a0, reg_end
        li   $v0, 4
        syscall
        move $a0, $a1
        li   $v0, 1
        syscall

        la   $a0, reg_bloco
        li   $v0, 4
        syscall
        lw   $a0, dec_bloco
        li   $v0, 1
        syscall

        la   $a0, reg_tag
        li   $v0, 4
        syscall
        lw   $a0, dec_tag
        li   $v0, 1
        syscall

        la   $a0, reg_idx
        li   $v0, 4
        syscall
        lw   $a0, dec_idx
        li   $v0, 1
        syscall

        la   $a0, reg_off
        li   $v0, 4
        syscall
        lw   $a0, dec_off
        li   $v0, 1
        syscall

        la   $a0, reg_miss
        beqz $a2, reg_imprime_hit
        la   $a0, reg_hit
reg_imprime_hit:
        li   $v0, 4
        syscall

        beqz $a3, reg_fim_linha
        la   $a0, reg_subst
        li   $v0, 4
        syscall
reg_fim_linha:
        li   $a0, '\n'
        li   $v0, 11
        syscall
        jr   $ra

# ---------------------------------------------------------------------
# stats_reinicializar: zera os 12 contadores e o numero de acessos
# ---------------------------------------------------------------------
stats_reinicializar:
        la   $t0, stats
        li   $t1, 12
stats_reini_laco:
        sw   $zero, 0($t0)
        addiu $t0, $t0, 4
        addiu $t1, $t1, -1
        bnez $t1, stats_reini_laco
        sw   $zero, seq_acesso
        jr   $ra

# ---------------------------------------------------------------------
# Relatorio e comparacao: a implementar. Por enquanto so retornam, para
# o programa principal rodar de ponta a ponta.
# ---------------------------------------------------------------------
imprimir_relatorio:
salvar_stats_direta:
imprimir_comparativo:
        jr   $ra
