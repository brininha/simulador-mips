# =====================================================================
# entrada.asm  -  Leitura e validacao do arquivo de instrucoes
# ---------------------------------------------------------------------
# Pede o nome do arquivo, le todo o conteudo para buffer_arquivo,
# confere cada linha (exatamente 32 caracteres '0'/'1') e converte
# cada uma numa palavra de 32 bits, gravada em programa[0..n_instr-1].
#
# Rotina publica:
#   carregar_arquivo   sem argumentos (pergunta o nome ao usuario)
#     saida: programa[] preenchido, n_instr = qtd de instrucoes,
#            $v1 = codigo de erro (0 = sucesso), $v0 = copia de n_instr
#     erros: 1 arquivo nao encontrado | 2 falha na leitura
#            3 arquivo vazio/sem instrucao | 4 tamanho != 32
#            5 caractere invalido | 6 mais de 64 instrucoes
#            7 arquivo maior que o buffer (8191 bytes)
#     registradores: $s0-$s7, $sp, $gp, $fp preservados; $ra salvo.
#     pode ser chamada varias vezes (zera programa e n_instr no inicio).
#
# Usa do dados.asm: buffer_arquivo, programa, n_instr, arquivo
# Rotulos internos usam o prefixo carga_.
# =====================================================================

        .data
# ============================================================
# Dados internos da leitura
# ============================================================
                .align 2
carga_nome:        .space 128        # nome digitado pelo usuario
carga_verbose:     .word 1           # 1 = imprime hex de cada instrucao

# tabela de digitos hexadecimais maiusculos para carga_imprimir_hex
carga_hex_tab:     .asciiz "0123456789ABCDEF"

# ---- strings de mensagem (sem acentos, para o console do MARS) ----
carga_msg_prompt:  .asciiz "Nome do arquivo de entrada (Enter = programa.txt): "
carga_msg_e1a:     .asciiz "ERRO: arquivo '"
carga_msg_e1b:     .asciiz "' nao encontrado ou nao pode ser aberto.\n"
carga_msg_e2:      .asciiz "ERRO: falha na leitura do arquivo.\n"
carga_msg_e3:      .asciiz "ERRO: arquivo vazio ou sem nenhuma instrucao.\n"
carga_msg_e4a:     .asciiz "ERRO [linha "
carga_msg_e4b:     .asciiz "] tamanho invalido ("
carga_msg_e4c:     .asciiz " caracteres, esperado 32).\n"
carga_msg_e5a:     .asciiz "ERRO [linha "
carga_msg_e5b:     .asciiz ", coluna "
carga_msg_e5c:     .asciiz "]: caractere invalido "
carga_msg_asp1:    .asciiz "'"
carga_msg_asp2:    .asciiz "' "
carga_msg_ascii:   .asciiz "(ASCII "
carga_msg_ascii_f: .asciiz ")"
carga_msg_e5fim:   .asciiz "; so sao aceitos '0' e '1'.\n"
carga_msg_e6a:     .asciiz "ERRO [linha "
carga_msg_e6b:     .asciiz "]: programa excede o limite de 64 instrucoes.\n"
carga_msg_e7:      .asciiz "ERRO: arquivo maior que o buffer (8191 bytes).\n"

# ---- strings do modo verbose (verificacao em hexadecimal) ----
carga_msg_instr:   .asciiz "Instrucao "
carga_msg_end:     .asciiz " (end. "
carga_msg_hex:     .asciiz "): 0x"
carga_msg_nl:      .asciiz "\n"
carga_msg_total1:  .asciiz "Total: "
carga_msg_total2:  .asciiz " instrucoes carregadas.\n"


# .text - rotina carregar_arquivo
# ============================================================
.text
        .globl carregar_arquivo

# ------------------------------------------------------------
# carregar_arquivo
#   Nao recebe argumentos.
#   Retorna: $v1 = codigo de erro (0 = sucesso), $v0 = n_instr,
#            programa[] e n_instr preenchidos em caso de sucesso.
#   Preserva $s0-$s7 e $sp; salva e restaura $ra na pilha.
# ------------------------------------------------------------
carregar_arquivo:
    # ---- prologo: abre espaco para 7 registradores $s + $ra ----
    # pilha: [0]=$s0 [4]=$s1 [8]=$s2 [12]=$s3 [16]=$s4
    #        [20]=$s5 [24]=$s6 [28]=$ra   (total 32 bytes)
    addiu $sp, $sp, -32
    sw    $s0, 0($sp)
    sw    $s1, 4($sp)
    sw    $s2, 8($sp)
    sw    $s3, 12($sp)
    sw    $s4, 16($sp)
    sw    $s5, 20($sp)
    sw    $s6, 24($sp)
    sw    $ra, 28($sp)

    # ---- zera programa[0..63] e n_instr (idempotencia) ----
    la    $t0, programa
    move  $t1, $zero          # i = 0
carga_zero_prog:
    slti  $t2, $t1, 64
    beqz  $t2, carga_zero_prog_fim
    sw    $zero, 0($t0)
    addiu $t0, $t0, 4
    addiu $t1, $t1, 1
    j     carga_zero_prog
carga_zero_prog_fim:
    la    $t0, n_instr
    sw    $zero, 0($t0)

    # ---- 5.1 pede o nome do arquivo (syscall 8) ----
    la    $a0, carga_msg_prompt
    li    $v0, 4              # print string
    syscall
    la    $a0, carga_nome
    li    $a1, 128            # maximo de caracteres
    li    $v0, 8              # read string
    syscall

    # ---- remove '\n' e '\r' do fim da string digitada ----
    la    $t0, carga_nome
    move  $t1, $t0            # $t1 = cursor (comeca no inicio)
carga_proc_fim_str:
    lbu   $t2, 0($t1)
    beqz  $t2, carga_proc_fim_str_fim
    addiu $t1, $t1, 1
    j     carga_proc_fim_str
carga_proc_fim_str_fim:
    # $t1 aponta para o byte nulo; recua enquanto o anterior for LF/CR
carga_strip_loop:
    beq   $t1, $t0, carga_strip_done   # ja chegou no inicio
    addiu $t2, $t1, -1
    lbu   $t3, 0($t2)
    li    $t4, 10             # '\n'
    beq   $t3, $t4, carga_strip_dec
    li    $t4, 13             # '\r'
    beq   $t3, $t4, carga_strip_dec
    j     carga_strip_done
carga_strip_dec:
    move  $t1, $t2
    j     carga_strip_loop
carga_strip_done:
    sb    $zero, 0($t1)       # fecha a string no ultimo char util

    # ---- se ficou vazio, usa o nome padrao "programa.txt" ----
    lbu   $t2, 0($t0)
    bnez  $t2, carga_nome_ok
    la    $t1, arquivo        # fonte: "programa.txt"
    move  $t2, $t0            # destino: carga_nome
carga_copia_padrao:
    lbu   $t3, 0($t1)
    sb    $t3, 0($t2)
    beqz  $t3, carga_copia_padrao_fim
    addiu $t1, $t1, 1
    addiu $t2, $t2, 1
    j     carga_copia_padrao
carga_copia_padrao_fim:
carga_nome_ok:

    # ---- 5.2 abre o arquivo (syscall 13) ----
    la    $a0, carga_nome
    li    $a1, 0              # somente leitura
    li    $a2, 0
    li    $v0, 13
    syscall
    bltz  $v0, carga_erro_abrir  # $v0 negativo = falha ao abrir
    move  $s3, $v0            # $s3 = descritor do arquivo

    # ---- le o arquivo em laco ate EOF ou encher 8191 bytes ----
    move  $s4, $zero          # $s4 = total de bytes lidos
carga_loop_leitura:
    li    $t0, 8191
    subu  $t0, $t0, $s4       # espaco restante no buffer
    beqz  $t0, carga_fim_leitura # encheu os 8191 bytes uteis
    la    $t1, buffer_arquivo
    addu  $t1, $t1, $s4       # destino = buffer + total
    move  $a0, $s3
    move  $a1, $t1
    move  $a2, $t0
    li    $v0, 14             # read from file
    syscall
    bltz  $v0, carga_leitura_falhou
    beqz  $v0, carga_fim_leitura # EOF
    addu  $s4, $s4, $v0       # acumula bytes lidos
    j     carga_loop_leitura

carga_leitura_falhou:
    # fecha o arquivo antes de reportar o erro (contrato: fechar
    # em todos os caminhos apos abertura bem-sucedida)
    move  $a0, $s3
    li    $v0, 16
    syscall
    j     carga_erro_leitura

carga_fim_leitura:
    # ---- fecha o arquivo (syscall 16) ----
    move  $a0, $s3
    li    $v0, 16
    syscall

    # ---- termina a string do buffer logo apos o ultimo byte ----
    la    $t0, buffer_arquivo
    addu  $t0, $t0, $s4
    sb    $zero, 0($t0)

    # ---- arquivo vazio (0 bytes) => erro 3 ----
    beqz  $s4, carga_erro_vazio
    # ---- buffer lotado => erro 7 ----
    li    $t0, 8191
    beq   $s4, $t0, carga_erro_buffer

    # ============================================================
    # 5.3 percorre o buffer, valida e converte
    #   $s0 = ponteiro de leitura | $s1 = linha fisica
    #   $s2 = numero de instrucoes gravadas
    #   $s5 = coluna (usado na mensagem de erro 5)
    #   $s6 = caractere invalido (usado na mensagem de erro 5)
    # ============================================================
    la    $s0, buffer_arquivo

    # ---- pula BOM UTF-8 (EF BB BF) se existir no inicio ----
    lbu   $t0, 0($s0)
    li    $t1, 239            # 0xEF
    bne   $t0, $t1, carga_sem_bom
    lbu   $t0, 1($s0)
    li    $t1, 187            # 0xBB
    bne   $t0, $t1, carga_sem_bom
    lbu   $t0, 2($s0)
    li    $t1, 191            # 0xBF
    bne   $t0, $t1, carga_sem_bom
    addiu $s0, $s0, 3
carga_sem_bom:

    li    $s1, 1              # linha_fisica = 1 (base 1)
    move  $s2, $zero          # n = 0

# ---- topo do laco: trata fim de texto e linhas em branco ----
carga_loop_linhas:
    lbu   $t3, 0($s0)         # c = byte[ptr]
    beqz  $t3, carga_fim_parse   # byte nulo = fim do texto
    li    $t4, 10             # LF
    beq   $t3, $t4, carga_eol_lf
    li    $t4, 13             # CR
    beq   $t3, $t4, carga_eol_cr
    # chegou aqui: comeco de uma linha nao vazia
    move  $t0, $zero          # valor = 0
    move  $t1, $zero          # cont = 0
    li    $t2, 1              # col = 1

# ---- laco interno: valida e converte os 32 caracteres ----
carga_loop_chars:
    lbu   $t3, 0($s0)         # c = byte[ptr]
    beqz  $t3, carga_fim_linha   # nulo termina a linha
    li    $t4, 10
    beq   $t3, $t4, carga_fim_linha
    li    $t4, 13
    beq   $t3, $t4, carga_fim_linha

    # ---- caractere tem que ser '0' (48) ou '1' (49) ----
    li    $t4, 48
    beq   $t3, $t4, carga_char_ok
    li    $t4, 49
    beq   $t3, $t4, carga_char_ok
    # erro 5: guarda coluna e caractere (carga_imprimir_num cloba $t)
    move  $s5, $t2            # $s5 = coluna do caractere invalido
    move  $s6, $t3            # $s6 = codigo ASCII do caractere
    j     carga_erro_char

carga_char_ok:
    # ---- valor = (valor << 1) | (c - '0'), apenas nos 32 primeiros ----
    slti  $t4, $t1, 32
    beqz  $t4, carga_pula_bit
    sll   $t0, $t0, 1         # desloca valor para a esquerda
    addiu $t4, $t3, -48       # digito = c - '0'
    or    $t0, $t0, $t4
carga_pula_bit:
    addiu $t1, $t1, 1         # cont++
    addiu $t2, $t2, 1         # col++
    addiu $s0, $s0, 1         # ptr++
    j     carga_loop_chars

# ---- fim da linha: confere tamanho, limite e grava a instrucao ----
carga_fim_linha:
    li    $t4, 32
    beq   $t1, $t4, carga_tam_ok
    move  $s5, $t1            # $s5 = quantidade de caracteres lida
    j     carga_erro_tamanho
carga_tam_ok:
    li    $t4, 64
    beq   $s2, $t4, carga_erro_limite
    # programa[n] = valor  (endereco = programa + n*4)
    sll   $t4, $s2, 2
    la    $t1, programa
    addu  $t1, $t1, $t4
    sw    $t0, 0($t1)
    addiu $s2, $s2, 1         # n++
    j     carga_loop_linhas      # terminador e tratado no topo do laco

# ---- fim de linha LF: ptr++, linha_fisica++, volta ao topo ----
carga_eol_lf:
    addiu $s0, $s0, 1
    addiu $s1, $s1, 1
    j     carga_loop_linhas

# ---- fim de linha CR ou CRLF: consome CR e LF opcional ----
carga_eol_cr:
    addiu $s0, $s0, 1
    lbu   $t3, 0($s0)
    li    $t4, 10
    bne   $t3, $t4, carga_cr_sem_lf
    addiu $s0, $s0, 1         # CRLF: consome o LF tambem
carga_cr_sem_lf:
    addiu $s1, $s1, 1
    j     carga_loop_linhas

# ---- fim do texto: valida e finaliza ----
carga_fim_parse:
    beqz  $s2, carga_erro_vazio  # nenhuma instrucao valida => erro 3
    la    $t0, n_instr
    sw    $s2, 0($t0)         # n_instr = n
    # ---- modo verbose: imprime cada instrucao em hexadecimal ----
    lw    $t0, carga_verbose
    beqz  $t0, carga_retorna
    jal   carga_imprimir_programa
    j     carga_retorna

# ============================================================
# carga_retorna - epilogo comum (tambem usado por todos os erros)
#   $v1 ja contem o codigo de erro; $v0 recebe n_instr (0 em erro)
# ============================================================
carga_retorna:
    lw    $v0, n_instr        # $v0 = copia de n_instr (0 se erro)
    lw    $ra, 28($sp)
    lw    $s0, 0($sp)
    lw    $s1, 4($sp)
    lw    $s2, 8($sp)
    lw    $s3, 12($sp)
    lw    $s4, 16($sp)
    lw    $s5, 20($sp)
    lw    $s6, 24($sp)
    addiu $sp, $sp, 32
    jr    $ra

# ============================================================
# Mensagens de erro (cada uma imprime e salta para carga_retorna)
# ============================================================

# ---- erro 1: nao foi possivel abrir o arquivo ----
carga_erro_abrir:
    la    $a0, carga_msg_e1a
    li    $v0, 4
    syscall
    la    $a0, carga_nome        # mostra o nome tentado
    li    $v0, 4
    syscall
    la    $a0, carga_msg_e1b
    li    $v0, 4
    syscall
    li    $v1, 1
    j     carga_retorna

# ---- erro 2: falha na leitura ----
carga_erro_leitura:
    la    $a0, carga_msg_e2
    li    $v0, 4
    syscall
    li    $v1, 2
    j     carga_retorna

# ---- erro 3: arquivo vazio ou sem nenhuma instrucao ----
carga_erro_vazio:
    la    $a0, carga_msg_e3
    li    $v0, 4
    syscall
    li    $v1, 3
    j     carga_retorna

# ---- erro 4: linha com tamanho diferente de 32 ----
#   entrada: $s1 = linha fisica, $s5 = quantidade de caracteres
carga_erro_tamanho:
    la    $a0, carga_msg_e4a
    li    $v0, 4
    syscall
    move  $a0, $s1
    jal   carga_imprimir_num
    la    $a0, carga_msg_e4b
    li    $v0, 4
    syscall
    move  $a0, $s5
    jal   carga_imprimir_num
    la    $a0, carga_msg_e4c
    li    $v0, 4
    syscall
    li    $v1, 4
    j     carga_retorna

# ---- erro 5: caractere invalido ----
#   entrada: $s1 = linha, $s5 = coluna, $s6 = codigo ASCII
carga_erro_char:
    la    $a0, carga_msg_e5a
    li    $v0, 4
    syscall
    move  $a0, $s1
    jal   carga_imprimir_num
    la    $a0, carga_msg_e5b
    li    $v0, 4
    syscall
    move  $a0, $s5
    jal   carga_imprimir_num
    la    $a0, carga_msg_e5c
    li    $v0, 4
    syscall

    # ---- se o caractere for imprimivel (32..126), mostra entre aspas ----
    move  $t0, $s6
    li    $t1, 32
    blt   $t0, $t1, carga_char_ascii
    li    $t1, 126
    bgt   $t0, $t1, carga_char_ascii
    la    $a0, carga_msg_asp1
    li    $v0, 4
    syscall
    move  $a0, $s6            # imprime o caractere em si
    li    $v0, 11
    syscall
    la    $a0, carga_msg_asp2
    li    $v0, 4
    syscall

carga_char_ascii:
    la    $a0, carga_msg_ascii
    li    $v0, 4
    syscall
    move  $a0, $s6
    jal   carga_imprimir_num
    la    $a0, carga_msg_ascii_f
    li    $v0, 4
    syscall
    la    $a0, carga_msg_e5fim
    li    $v0, 4
    syscall
    li    $v1, 5
    j     carga_retorna

# ---- erro 6: mais de 64 instrucoes ----
carga_erro_limite:
    la    $a0, carga_msg_e6a
    li    $v0, 4
    syscall
    move  $a0, $s1            # linha da instrucao que estourou o limite
    jal   carga_imprimir_num
    la    $a0, carga_msg_e6b
    li    $v0, 4
    syscall
    li    $v1, 6
    j     carga_retorna

# ---- erro 7: arquivo maior que o buffer ----
carga_erro_buffer:
    la    $a0, carga_msg_e7
    li    $v0, 4
    syscall
    li    $v1, 7
    j     carga_retorna

# ============================================================
# carga_imprimir_num - imprime inteiro sem sinal em decimal
#   entrada: $a0 = valor (nao negativo)
#   saida  : console, sem quebra de linha
#   cloba  : $v0 (usa syscall 36 do MARS)
# ============================================================
carga_imprimir_num:
    li    $v0, 36             # print integer as unsigned
    syscall
    jr    $ra

# ============================================================
# carga_imprimir_hex - imprime palavra em hexadecimal maiusculo
#   entrada: $a0 = valor de 32 bits
#   saida  : 8 digitos hex (ex.: 0x2008002A sem o "0x")
#   cloba  : $t0-$t3, $a0, $v0
# ============================================================
carga_imprimir_hex:
    move  $t0, $a0            # valor original
    li    $t1, 28             # deslocamento do nibble mais significativo
carga_hex_loop:
    srlv  $t2, $t0, $t1       # $t2 = valor >> deslocamento
    andi  $t2, $t2, 15        # isola o nibble
    la    $t3, carga_hex_tab
    addu  $t3, $t3, $t2       # endereco do caractere na tabela
    lbu   $a0, 0($t3)
    li    $v0, 11             # print character
    syscall
    addiu $t1, $t1, -4
    bgez  $t1, carga_hex_loop
    jr    $ra

# ============================================================
# carga_imprimir_programa - modo verbose: lista todas as instrucoes
#   usa $s2 = n_instr; cloba $t0-$t4, $t8, $t9, $a0, $v0
#   nao altera $s* nem $v1
#   ATENCAO: como esta rotina faz jal para auxiliares (o que
#   sobrescreve $ra), ela mesma salva $ra na pilha.
# ============================================================
carga_imprimir_programa:
    addiu $sp, $sp, -8
    sw    $ra, 0($sp)
    move  $t8, $zero          # i = 0
carga_p_loop:
    slt   $t0, $t8, $s2
    beqz  $t0, carga_p_fim
    # "Instrucao " i
    la    $a0, carga_msg_instr
    li    $v0, 4
    syscall
    move  $a0, $t8
    jal   carga_imprimir_num
    # " (end. " i*4 "): 0x"
    la    $a0, carga_msg_end
    li    $v0, 4
    syscall
    sll   $t0, $t8, 2
    move  $a0, $t0
    jal   carga_imprimir_num
    la    $a0, carga_msg_hex
    li    $v0, 4
    syscall
    # programa[i]
    sll   $t0, $t8, 2
    la    $t1, programa
    addu  $t1, $t1, $t0
    lw    $a0, 0($t1)
    jal   carga_imprimir_hex
    # "\n"
    la    $a0, carga_msg_nl
    li    $v0, 4
    syscall
    addiu $t8, $t8, 1
    j     carga_p_loop
carga_p_fim:
    la    $a0, carga_msg_total1
    li    $v0, 4
    syscall
    move  $a0, $s2
    jal   carga_imprimir_num
    la    $a0, carga_msg_total2
    li    $v0, 4
    syscall
    lw    $ra, 0($sp)         # restaura $ra (foi salvo no prologo)
    addiu $sp, $sp, 8
    jr    $ra

