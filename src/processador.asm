# =====================================================================
# processador.asm  -  Ciclo de busca, decodificacao e execucao
# ---------------------------------------------------------------------
# Rotinas publicas:
#   reinicializar       zera a maquina simulada e recopia o programa
#   executar_programa   laco Fetch -> PC+4 -> Decode -> Execute
#   mostrar_estado      imprime registradores e dados nao nulos
#
# Usa:
#   ler_palavra($a0 = endereco, $a1 = tipo 0 FETCH / 1 LW) -> $v0 valor, $v1 erro
#   escrever_palavra($a0 = endereco, $a1 = valor)          -> $v1 erro           
#   cache_reinicializar, stats_reinicializar                                     
#
# Usa do dados.asm: regs, memoria, programa, n_instr, PC_sim, IR_sim
# =====================================================================

        .globl reinicializar
        .globl executar_programa
        .globl mostrar_estado

        .data
# campos da instrucao atual (preenchidos por decodificar)
d_opcode:   .word 0
d_rs:       .word 0
d_rt:       .word 0
d_rd:       .word 0
d_funct:    .word 0
d_imm:      .word 0        # ja com extensao de sinal

msg_desconhecida: .asciiz "Aviso: instrucao desconhecida no PC = "
msg_desalinhado:  .asciiz "Aviso: endereco desalinhado, instrucao pulada. Endereco = "
msg_fora:         .asciiz "Aviso: endereco fora da memoria, instrucao pulada. Endereco = "
msg_area_codigo:  .asciiz "Aviso: acesso a dados na area do codigo. Endereco = "
msg_estado:       .asciiz "\n--- Estado final ---\n"
msg_r:            .asciiz "R"
msg_mem:          .asciiz "Mem["
msg_fecha:        .asciiz "] = "
msg_igual:        .asciiz " = "
msg_nl:           .asciiz "\n"

        .text

# ---------------------------------------------------------------------
# reinicializar
# Zera R0..R31, os 1024 bytes de memoria, PC e IR; copia o programa
# para os enderecos 0, 4, 8...; esvazia a cache e zera os contadores.
# ---------------------------------------------------------------------
reinicializar:
        addi $sp, $sp, -4
        sw   $ra, 0($sp)

        # zera os 32 registradores simulados
        la   $t0, regs
        li   $t1, 32
reini_regs:
        sw   $zero, 0($t0)
        addi $t0, $t0, 4
        addi $t1, $t1, -1
        bnez $t1, reini_regs

        # zera a memoria simulada (256 palavras = 1024 bytes)
        la   $t0, memoria
        li   $t1, 256
reini_mem:
        sw   $zero, 0($t0)
        addi $t0, $t0, 4
        addi $t1, $t1, -1
        bnez $t1, reini_mem

        sw   $zero, PC_sim
        sw   $zero, IR_sim

        # copia programa[0..n_instr-1] para memoria[0, 4, 8, ...]
        la   $t0, programa
        la   $t1, memoria
        lw   $t2, n_instr
reini_copia:
        beqz $t2, reini_copia_fim
        lw   $t3, 0($t0)
        sw   $t3, 0($t1)
        addi $t0, $t0, 4
        addi $t1, $t1, 4
        addi $t2, $t2, -1
        j    reini_copia
reini_copia_fim:

        jal  cache_reinicializar     # cache.asm
        jal  stats_reinicializar     # resultados.asm

        lw   $ra, 0($sp)
        addi $sp, $sp, 4
        jr   $ra

# ---------------------------------------------------------------------
# executar_programa
# Repete enquanto PC_sim < n_instr * 4:
#   Fetch (via cache) -> PC += 4 -> Decode -> Execute -> R0 = 0
# ---------------------------------------------------------------------
executar_programa:
        addi $sp, $sp, -4
        sw   $ra, 0($sp)

exec_laco:
        lw   $t0, PC_sim
        lw   $t1, n_instr
        sll  $t1, $t1, 2             # n_instr * 4
        bge  $t0, $t1, exec_fim

        # FETCH: a busca da instrucao passa pela cache
        move $a0, $t0
        li   $a1, 0                  # tipo 0 = FETCH
        jal  ler_palavra
        bnez $v1, exec_fim           # erro grave na leitura: para
        sw   $v0, IR_sim

        # PC = PC + 4
        lw   $t0, PC_sim
        addi $t0, $t0, 4
        sw   $t0, PC_sim

        jal  decodificar
        jal  executar

        # R0 sempre vale zero (desfaz qualquer escrita em R0)
        la   $t0, regs
        sw   $zero, 0($t0)

        j    exec_laco

exec_fim:
        lw   $ra, 0($sp)
        addi $sp, $sp, 4
        jr   $ra

# ---------------------------------------------------------------------
# decodificar
# Recorta os campos do IR_sim e guarda em d_opcode, d_rs, d_rt, d_rd,
# d_funct e d_imm (este com extensao de sinal de 16 para 32 bits).
# ---------------------------------------------------------------------
decodificar:
        lw   $t0, IR_sim

        srl  $t1, $t0, 26            # bits 31-26
        sw   $t1, d_opcode

        srl  $t1, $t0, 21            # bits 25-21
        andi $t1, $t1, 0x1F
        sw   $t1, d_rs

        srl  $t1, $t0, 16            # bits 20-16
        andi $t1, $t1, 0x1F
        sw   $t1, d_rt

        srl  $t1, $t0, 11            # bits 15-11
        andi $t1, $t1, 0x1F
        sw   $t1, d_rd

        andi $t1, $t0, 0x3F          # bits 5-0
        sw   $t1, d_funct

        sll  $t1, $t0, 16            # imediato com sinal:
        sra  $t1, $t1, 16            # o sra copia o bit 15 para cima
        sw   $t1, d_imm

        jr   $ra

# ---------------------------------------------------------------------
# executar
# ADD  (op 0, funct 32): R[rd] = R[rs] + R[rt]
# ADDI (op 8)          : R[rt] = R[rs] + imm
# LW   (op 35)         : R[rt] = Mem[R[rs] + imm]
# SW   (op 43)         : Mem[R[rs] + imm] = R[rt]
# Somas com addu: nao gera excecao de overflow no MARS.
# ---------------------------------------------------------------------
executar:
        addi $sp, $sp, -8
        sw   $ra, 0($sp)
        sw   $s0, 4($sp)

        lw   $t0, d_opcode
        beq  $t0, $zero, exec_tipo_r
        li   $t1, 8
        beq  $t0, $t1, exec_addi
        li   $t1, 35
        beq  $t0, $t1, exec_lw
        li   $t1, 43
        beq  $t0, $t1, exec_sw
        j    exec_desconhecida

exec_tipo_r:
        lw   $t1, d_funct
        li   $t2, 32                 # funct do ADD
        bne  $t1, $t2, exec_desconhecida
        lw   $a0, d_rs
        jal  ler_reg
        move $s0, $v0                # $s0 = R[rs]
        lw   $a0, d_rt
        jal  ler_reg                 # $v0 = R[rt]
        addu $a1, $s0, $v0
        lw   $a0, d_rd
        jal  escrever_reg
        j    exec_sai

exec_addi:
        lw   $a0, d_rs
        jal  ler_reg
        lw   $t0, d_imm
        addu $a1, $v0, $t0
        lw   $a0, d_rt
        jal  escrever_reg
        j    exec_sai

exec_lw:
        jal  calcular_endereco       # $v0 = endereco, $v1 = erro
        bnez $v1, exec_sai           # endereco invalido: pula
        move $a0, $v0
        li   $a1, 1                  # tipo 1 = LW
        jal  ler_palavra
        bnez $v1, exec_sai
        move $a1, $v0
        lw   $a0, d_rt
        jal  escrever_reg
        j    exec_sai

exec_sw:
        jal  calcular_endereco
        bnez $v1, exec_sai
        move $s0, $v0                # $s0 = endereco
        lw   $a0, d_rt
        jal  ler_reg                 # $v0 = valor a gravar
        move $a0, $s0
        move $a1, $v0
        jal  escrever_palavra
        j    exec_sai

exec_desconhecida:
        la   $a0, msg_desconhecida
        li   $v0, 4
        syscall
        lw   $a0, PC_sim
        addi $a0, $a0, -4            # PC da instrucao (ja foi somado 4)
        li   $v0, 1
        syscall
        la   $a0, msg_nl
        li   $v0, 4
        syscall

exec_sai:
        lw   $ra, 0($sp)
        lw   $s0, 4($sp)
        addi $sp, $sp, 8
        jr   $ra

# ---------------------------------------------------------------------
# calcular_endereco
# Endereco efetivo = R[rs] + imm. Retorna $v0 = endereco, $v1 = 0 (ok)
# ou 1 (invalido: desalinhado ou fora de 0..1020).
# Abaixo de 256 e permitido, mas avisa (area do codigo).
# ---------------------------------------------------------------------
calcular_endereco:
        addi $sp, $sp, -8
        sw   $ra, 0($sp)
        sw   $s0, 4($sp)

        lw   $a0, d_rs
        jal  ler_reg
        lw   $t0, d_imm
        addu $s0, $v0, $t0           # $s0 = endereco efetivo

        andi $t1, $s0, 3
        bnez $t1, calc_desalinhado
        bltz $s0, calc_fora
        li   $t1, 1020
        bgt  $s0, $t1, calc_fora

        li   $t1, 256
        bge  $s0, $t1, calc_ok
        la   $a0, msg_area_codigo    # permitido, so avisa
        li   $v0, 4
        syscall
        move $a0, $s0
        li   $v0, 1
        syscall
        la   $a0, msg_nl
        li   $v0, 4
        syscall

calc_ok:
        move $v0, $s0
        li   $v1, 0
        j    calc_sai

calc_desalinhado:
        la   $a0, msg_desalinhado
        j    calc_erro
calc_fora:
        la   $a0, msg_fora
calc_erro:
        li   $v0, 4
        syscall
        move $a0, $s0
        li   $v0, 1
        syscall
        la   $a0, msg_nl
        li   $v0, 4
        syscall
        li   $v1, 1

calc_sai:
        lw   $ra, 0($sp)
        lw   $s0, 4($sp)
        addi $sp, $sp, 8
        jr   $ra

# ---------------------------------------------------------------------
# ler_reg($a0 = indice) -> $v0 = R[indice]
# escrever_reg($a0 = indice, $a1 = valor)   (ignora escrita em R0)
# ---------------------------------------------------------------------
ler_reg:
        la   $t0, regs
        sll  $t1, $a0, 2
        addu $t0, $t0, $t1
        lw   $v0, 0($t0)
        jr   $ra

escrever_reg:
        beqz $a0, escr_reg_fim       # R0 nunca muda
        la   $t0, regs
        sll  $t1, $a0, 2
        addu $t0, $t0, $t1
        sw   $a1, 0($t0)
escr_reg_fim:
        jr   $ra

# ---------------------------------------------------------------------
# mostrar_estado
# Imprime R0 e os registradores R1..R31 e as palavras de dados
# (256..1020) que sao diferentes de zero.
# ---------------------------------------------------------------------
mostrar_estado:
        la   $a0, msg_estado
        li   $v0, 4
        syscall

        # registradores (R0 sempre aparece, para provar que ficou 0)
        li   $t0, 0                  # indice
        la   $t1, regs
most_regs:
        li   $t2, 32
        bge  $t0, $t2, most_mem_ini
        lw   $t3, 0($t1)
        beqz $t0, most_regs_mostra   # R0: mostra mesmo sendo 0
        beqz $t3, most_regs_prox
most_regs_mostra:
        la   $a0, msg_r
        li   $v0, 4
        syscall
        move $a0, $t0
        li   $v0, 1
        syscall
        la   $a0, msg_igual
        li   $v0, 4
        syscall
        move $a0, $t3
        li   $v0, 1
        syscall
        la   $a0, msg_nl
        li   $v0, 4
        syscall
most_regs_prox:
        addi $t0, $t0, 1
        addi $t1, $t1, 4
        j    most_regs

        # memoria de dados
most_mem_ini:
        li   $t0, 256                # endereco simulado
most_mem:
        li   $t2, 1024
        bge  $t0, $t2, most_fim
        la   $t1, memoria
        addu $t1, $t1, $t0
        lw   $t3, 0($t1)
        beqz $t3, most_mem_prox
        la   $a0, msg_mem
        li   $v0, 4
        syscall
        move $a0, $t0
        li   $v0, 1
        syscall
        la   $a0, msg_fecha
        li   $v0, 4
        syscall
        move $a0, $t3
        li   $v0, 1
        syscall
        la   $a0, msg_nl
        li   $v0, 4
        syscall
most_mem_prox:
        addi $t0, $t0, 4
        j    most_mem

most_fim:
        jr   $ra