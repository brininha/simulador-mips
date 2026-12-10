# Arquitetura do simulador

## Visão geral

O MARS é o "computador real". Dentro dele, o simulador monta uma máquina MIPS simplificada, com memória, registradores e cache próprios, que são apenas estruturas no `.data` (`src/dados.asm`).

```
arquivo .txt ──► entrada.asm ──► programa[] ──► processador.asm ──► cache.asm ──► memoria[]
                 (carregar_arquivo)              (busca/decodifica/executa)  │
                                                                             ▼
                                                                      resultados.asm
                                                                    (estatísticas e relatório)
```

Fluxo do `main` (`src/main.asm`):

1. `carregar_arquivo` lê e valida o arquivo uma única vez. Se houver erro, a mensagem já foi impressa e o programa encerra.
2. **Rodada 1, cache direta:** `modo_cache = 0` → `reinicializar` → `executar_programa` → `mostrar_estado` → `imprimir_relatorio` → `salvar_stats_direta`.
3. **Rodada 2, cache two-way:** `modo_cache = 1` → `reinicializar` → `executar_programa` → `mostrar_estado` → `imprimir_relatorio`.
4. `imprimir_comparativo` mostra a comparação entre as duas rodadas.

## Medidas da máquina

| Item | Valor |
|---|---|
| Memória | 1024 bytes (256 palavras) |
| Área de código | endereços 0–252 (até 64 instruções) |
| Área de dados | endereços 256–1020 |
| Registradores | R0–R31 (R0 sempre 0) |
| Cache | 64 bytes, 8 blocos de 8 bytes (2 palavras) |
| Direta | vaga = bloco mod 8, etiqueta = bloco ÷ 8 |
| Two-way | 4 conjuntos de 2 vagas, conjunto = bloco mod 4, substituição LRU |
| Escrita | write-through + write-allocate |
| Instruções | ADD, ADDI, LW, SW |

## Estruturas compartilhadas (`dados.asm`)

| Nome | Tamanho | Uso |
|---|---|---|
| `programa` | 256 bytes | instruções convertidas pela leitura |
| `n_instr` | word | quantidade de instruções |
| `memoria` | 1024 bytes | memória principal simulada |
| `regs` | 128 bytes | R0–R31 |
| `PC_sim`, `IR_sim` | word | contador de programa e registrador de instrução |
| `modo_cache` | word | 0 = direta, 1 = two-way |
| `c_valid`, `c_tag`, `c_dado0`, `c_dado1` | 32 bytes cada | 8 vagas da cache |
| `c_lru` | 16 bytes | bit LRU de cada conjunto |
| `stats` | 48 bytes | [FETCH, LW, SW] × [acessos, hits, misses, substituições]; contador em `stats + tipo×16 + campo×4` |
| `seq_acesso` | word | número sequencial do acesso, para o histórico |
| `dec_bloco`, `dec_tag`, `dec_idx`, `dec_off` | word cada | campos do último endereço decomposto (ver abaixo) |
| `buffer_arquivo` | 8192 bytes | conteúdo bruto do arquivo lido |
| `arquivo` | string | nome padrão do arquivo (`programa.txt`) |

## Contratos entre os módulos

| Rotina | Arquivo | Entrada | Saída |
|---|---|---|---|
| `carregar_arquivo` | entrada.asm | — | `programa`, `n_instr`; `$v1` = erro |
| `reinicializar` | processador.asm | — | zera registradores, memória, PC, IR; recopia o programa; esvazia cache e contadores |
| `executar_programa` | processador.asm | — | executa até `PC_sim = n_instr × 4` |
| `mostrar_estado` | processador.asm | — | imprime R0, registradores e dados não nulos |
| `ler_palavra` | cache.asm | `$a0` endereço, `$a1` tipo (0 FETCH / 1 LW) | `$v0` valor, `$v1` erro |
| `escrever_palavra` | cache.asm | `$a0` endereço, `$a1` valor | `$v1` erro |
| `decompor_endereco` | cache.asm | `$a0` endereço | grava `dec_bloco`, `dec_tag`, `dec_idx`, `dec_off` conforme `modo_cache` |
| `cache_reinicializar` | cache.asm | — | esvazia a cache |
| `registrar_acesso` | resultados.asm | `$a0` tipo (0 FETCH / 1 LW / 2 SW), `$a1` endereço, `$a2` hit (1/0), `$a3` substituiu (1/0) | atualiza `seq_acesso` e `stats` e imprime a linha do histórico |
| `stats_reinicializar` | resultados.asm | — | zera `stats` e `seq_acesso` |
| `imprimir_relatorio` | resultados.asm | — | relatório da rodada atual |
| `salvar_stats_direta` | resultados.asm | — | guarda os totais da rodada direta |
| `imprimir_comparativo` | resultados.asm | — | tabela direta × two-way |

**Convenções:** argumentos em `$a0–$a3`, resultados em `$v0–$v1`, erro em `$v1` (0 = ok). `$t*` são temporários; `$s*` e `$ra` são salvos na pilha por quem os usa. Toda busca de instrução e todo LW/SW passam por `ler_palavra`/`escrever_palavra`; o processador nunca lê `memoria` direto durante a execução.

## Registro de acessos

A cada acesso, `ler_palavra` e `escrever_palavra` chamam `decompor_endereco` e depois `registrar_acesso`, já sabendo se foi HIT e se um bloco válido foi substituído. `ler_palavra` repassa o tipo recebido (0 ou 1); `escrever_palavra` usa o tipo 2 (SW).

Campos que `decompor_endereco` grava em `dados.asm`:

| Variável | Direta | Two-way |
|---|---|---|
| `dec_bloco` | endereço ÷ 8 | endereço ÷ 8 |
| `dec_tag` | bloco ÷ 8 | bloco ÷ 4 |
| `dec_idx` | vaga = bloco mod 8 | conjunto = bloco mod 4 |
| `dec_off` | endereço mod 8 (0 ou 4) | endereço mod 8 (0 ou 4) |

`registrar_acesso` imprime uma linha por acesso, na ordem em que acontecem:

```
#3  SW     end=512  bloco=64  tag=8  idx=0  off=0  MISS  substitui
```

A rotina altera apenas `$t0–$t3`, `$a0` e `$v0`; `$a1–$a3` e os `$s*` são preservados. Organização de `stats`: campo 0 acessos, 1 hits, 2 misses, 3 substituições, numa linha de 16 bytes por tipo.

## Rotinas provisórias

`src/rotinas_provisorias.asm` contém versões simplificadas de `ler_palavra`, `escrever_palavra` (acesso direto à memória, sem cache e sem registro) e `cache_reinicializar`, para o programa rodar antes de `cache.asm` ficar pronto. Ao adicionar as rotinas verdadeiras em `cache.asm`, **apague `rotinas_provisorias.asm`**; nenhum outro arquivo precisa mudar. Em `resultados.asm`, `imprimir_relatorio`, `salvar_stats_direta` e `imprimir_comparativo` ainda só retornam.

## Premissas (o enunciado não define)

1. Linha inválida ou arquivo vazio: erro com o número da linha, o programa não executa.
2. Endereço inválido em LW/SW (desalinhado ou fora de 0–1020): aviso, a instrução é pulada e não conta como acesso à cache.
3. Acesso a dados abaixo de 256 (área de código): permitido, com aviso.
4. Instrução desconhecida: aviso com o PC e segue para a próxima.
5. R0 é forçado a 0 depois de cada instrução.
6. Mais de 64 instruções: erro.
7. SW conta como 1 acesso.
8. O histórico de acessos segue a ordem real em que acontecem.
9. Somas usam `addu`: overflow "dá a volta" em vez de gerar exceção no MARS.
