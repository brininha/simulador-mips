# =====================================================================
# rotinas_provisorias.asm  -  Versao simplificada da cache
# ---------------------------------------------------------------------
# Permite rodar o processador antes de cache.asm ficar pronto:
# ler_palavra/escrever_palavra acessam a memoria direto (sem cache) e
# nao registram acessos; cache_reinicializar nao faz nada.
#
# APAGUE ESTE ARQUIVO quando cache.asm tiver as rotinas verdadeiras;
# senao o MARS acusa rotulos duplicados.
# =====================================================================

        .globl ler_palavra, escrever_palavra, cache_reinicializar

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

# cache_reinicializar provisorio: nao ha cache para esvaziar
cache_reinicializar:
        jr   $ra
