# =====================================================================
# dados.asm  -  Listas compartilhadas da maquina simulada
# Os .globl permitem que os outros arquivos usem estes nomes.
# =====================================================================

        .globl arquivo, buffer_arquivo, programa, n_instr
        .globl memoria, regs, PC_sim, IR_sim, modo_cache
        .globl c_valid, c_tag, c_dado0, c_dado1, c_lru
        .globl stats, seq_acesso
        .globl dec_bloco, dec_tag, dec_idx, dec_off

        .data
        .align 2
programa:       .space 256      # ate 64 instrucoes convertidas
n_instr:        .word 0
memoria:        .space 1024     # memoria simulada
regs:           .space 128      # R0..R31
PC_sim:         .word 0
IR_sim:         .word 0
modo_cache:     .word 0         # 0 = direta, 1 = two-way
c_valid:        .space 32
c_tag:          .space 32
c_dado0:        .space 32
c_dado1:        .space 32
c_lru:          .space 16
stats:          .space 48       # [FETCH, LW, SW] x [acessos, hits, misses, substituicoes]
                                # contador = stats + tipo*16 + campo*4
seq_acesso:     .word 0

# campos do ultimo endereco decomposto (preenchidos por decompor_endereco,
# lidos por registrar_acesso para imprimir a linha do historico)
dec_bloco:      .word 0         # endereco / 8
dec_tag:        .word 0         # direta: bloco / 8   two-way: bloco / 4
dec_idx:        .word 0         # direta: vaga (bloco mod 8)   two-way: conjunto (bloco mod 4)
dec_off:        .word 0         # endereco mod 8 (0 ou 4)

buffer_arquivo: .space 8192
arquivo:        .asciiz "programa.txt"