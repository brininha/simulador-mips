# =====================================================================
# main.asm  (programa principal)
# Carrega o arquivo uma vez e roda o programa duas vezes:
# primeiro com cache direta, depois com cache two-way.
# =====================================================================

        .globl main

        .data
msg_direta:  .asciiz "\n========== CACHE DE MAPEAMENTO DIRETO ==========\n"
msg_twoway:  .asciiz "\n========== CACHE TWO-WAY (LRU) ==========\n"

        .text
main:
        jal  carregar_arquivo
        bnez $v1, main_fim           # erro no arquivo: encerra

        # ---------- 1a execucao: cache direta ----------
        sw   $zero, modo_cache       # 0 = direta
        la   $a0, msg_direta
        li   $v0, 4
        syscall
        jal  reinicializar
        jal  executar_programa
        jal  mostrar_estado
        jal  imprimir_relatorio
        jal  salvar_stats_direta

        # ---------- 2a execucao: cache two-way ----------
        li   $t0, 1                  # 1 = two-way
        sw   $t0, modo_cache
        la   $a0, msg_twoway
        li   $v0, 4
        syscall
        jal  reinicializar
        jal  executar_programa
        jal  mostrar_estado
        jal  imprimir_relatorio

        jal  imprimir_comparativo

main_fim:
        li   $v0, 10                 # encerra
        syscall
