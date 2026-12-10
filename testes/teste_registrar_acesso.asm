# =====================================================================
# teste_registrar_acesso.asm  -  Teste isolado de registrar_acesso
# ---------------------------------------------------------------------
# Alimenta registrar_acesso com os 9 acessos do exemplo do enunciado
# (5 buscas, 2 SW e 2 LW), com os resultados de HIT/MISS esperados na
# cache direta e na two-way, e imprime o historico e os contadores.
# Tambem confere se a rotina preserva $a1-$a3 e $s0.
#
# Nao faz parte do simulador (tem main proprio). Rode da raiz com:
#   java -jar Mars4_5.jar nc testes/teste_registrar_acesso.asm src/dados.asm src/resultados.asm
#
# Esperado: direta = 2 hits, 7 misses, 4 substituicoes;
#           two-way = 4 hits, 5 misses, 1 substituicao.
# =====================================================================

        .globl main
        .data
# tipo, end, bloco, tag, idx, off, hit, subst
direta: .word 0,0,0,0,0,0,0,0,   0,4,0,0,0,4,1,0,   2,512,64,8,0,0,0,1
        .word 0,8,1,0,1,0,0,0,   2,576,72,9,0,0,0,1, 0,12,1,0,1,4,1,0
        .word 1,512,64,8,0,0,0,1, 0,16,2,0,2,0,0,0,  1,576,72,9,0,0,0,1
twoway: .word 0,0,0,0,0,0,0,0,   0,4,0,0,0,4,1,0,   2,512,64,16,0,0,0,0
        .word 0,8,1,0,1,0,0,0,   2,576,72,18,0,0,0,1, 0,12,1,0,1,4,1,0
        .word 1,512,64,16,0,0,1,0, 0,16,2,0,2,0,0,0, 1,576,72,18,0,0,1,0
titulo1: .asciiz "--- direta ---\n"
titulo2: .asciiz "--- two-way ---\n"
stats_t: .asciiz "stats [acessos hits misses subst] FETCH | LW | SW: "
erro_a:  .asciiz "ERRO: registrar_acesso alterou $a1-$a3 ou $s0\n"
        .text
main:
        la $a0, titulo1
        li $v0, 4
        syscall
        la $s1, direta
        jal rodar
        la $a0, titulo2
        li $v0, 4
        syscall
        la $s1, twoway
        jal rodar
        li $v0, 10
        syscall

rodar:  move $s7, $ra
        jal stats_reinicializar
        li $s2, 9
laco:   lw $t0, 8($s1)
        sw $t0, dec_bloco
        lw $t0, 12($s1)
        sw $t0, dec_tag
        lw $t0, 16($s1)
        sw $t0, dec_idx
        lw $t0, 20($s1)
        sw $t0, dec_off
        lw $a0, 0($s1)
        lw $a1, 4($s1)
        lw $a2, 24($s1)
        lw $a3, 28($s1)
        li $s0, 12345
        jal registrar_acesso
        lw $t0, 4($s1)
        bne $a1, $t0, falha
        lw $t0, 24($s1)
        bne $a2, $t0, falha
        lw $t0, 28($s1)
        bne $a3, $t0, falha
        li $t0, 12345
        bne $s0, $t0, falha
        addiu $s1, $s1, 32
        addiu $s2, $s2, -1
        bnez $s2, laco
        la $a0, stats_t
        li $v0, 4
        syscall
        la $s3, stats
        li $s2, 12
imp:    lw $a0, 0($s3)
        li $v0, 1
        syscall
        li $a0, ' '
        li $v0, 11
        syscall
        addiu $s3, $s3, 4
        addiu $s2, $s2, -1
        bnez $s2, imp
        li $a0, '\n'
        li $v0, 11
        syscall
        lw $a0, seq_acesso
        li $v0, 1
        syscall
        li $a0, '\n'
        li $v0, 11
        syscall
        jr $s7
falha:  la $a0, erro_a
        li $v0, 4
        syscall
        li $v0, 10
        syscall
