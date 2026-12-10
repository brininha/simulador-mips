# =====================================================================
# rotinas_provisorias.asm  -  Versoes simplificadas da cache e do relatorio
# ---------------------------------------------------------------------
# Permitem rodar o processador antes de cache.asm e resultados.asm
# ficarem prontos: ler_palavra/escrever_palavra acessam a memoria
# direto (sem cache) e as rotinas de relatorio nao fazem nada.
#
# APAGUE ESTE ARQUIVO quando as rotinas verdadeiras forem adicionadas;
# senao o MARS acusa rotulos duplicados.
# =====================================================================

        .globl ler_palavra, escrever_palavra
        .globl cache_reinicializar, stats_reinicializar
        .globl imprimir_relatorio, salvar_stats_direta, imprimir_comparativo

        .text

# ler_palavra provisorio: le direto da memoria, sem cache
ler_palavra:
        la   $t0, memoria
        addu $t0, $t0, $a0
        lw   $v0, 0($t0)
        li   $v1, 0
        jr   $ra

# escrever_palavra provisorio: grava direto na memoria, sem cache
escrever_palavra:
        la   $t0, memoria
        addu $t0, $t0, $a0
        sw   $a1, 0($t0)
        li   $v1, 0
        jr   $ra

# rotinas de cache.asm e resultados.asm ainda nao implementadas
cache_reinicializar:
stats_reinicializar:
imprimir_relatorio:
salvar_stats_direta:
imprimir_comparativo:
        jr   $ra
