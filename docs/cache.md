# Cache

`src/cache.asm` implementa a cache unificada (instruções e dados) nos dois modos. Toda busca de instrução e todo LW/SW passam por ela.

## Rotinas

| Rotina | Entrada | Saída |
|---|---|---|
| `ler_palavra` | `$a0` endereço, `$a1` tipo (0 FETCH / 1 LW) | `$v0` valor, `$v1` erro |
| `escrever_palavra` | `$a0` endereço, `$a1` valor | `$v1` erro |
| `decompor_endereco` | `$a0` endereço | grava `dec_bloco`, `dec_tag`, `dec_idx`, `dec_off`; preserva `$a0–$a3` |
| `cache_reinicializar` | — | marca as 8 vagas como livres e zera o LRU |

`$v1 = 1` quando o endereço é desalinhado ou está fora de 0–1020; nesse caso nada é acessado nem registrado. O processador já confere o endereço antes, então essa checagem é só uma proteção.

Rotinas internas: `cache_acessar` (procura, traz o bloco na falta, atualiza o LRU; devolve a vaga, HIT/MISS e se houve substituição), `cache_acessar_lru` e `cache_validar`.

## Divisão do endereço

| Campo | Direta | Two-way |
|---|---|---|
| bloco | endereço ÷ 8 | endereço ÷ 8 |
| índice | vaga = bloco mod 8 | conjunto = bloco mod 4 |
| etiqueta | bloco ÷ 8 | bloco ÷ 4 |
| offset | endereço mod 8 (0 ou 4) | endereço mod 8 (0 ou 4) |

Na two-way, as vagas do conjunto `c` são `c×2` (via 0) e `c×2 + 1` (via 1).

## O que acontece em cada acesso

1. `decompor_endereco` calcula bloco, índice, etiqueta e offset.
2. **Procura.** Direta: olha a única vaga. Two-way: olha as duas vias do conjunto. É HIT se a vaga está ocupada e a etiqueta bate.
3. **MISS: escolhe a vaga.** Direta: a única possível. Two-way: a via 0 se estiver livre, senão a via 1 se estiver livre, senão a via indicada por `c_lru` (a usada há mais tempo).
4. Se a vaga escolhida tinha um bloco válido, conta como **substituição**.
5. Copia o bloco inteiro (2 palavras) de `memoria` para `c_dado0`/`c_dado1` e grava etiqueta e bit de válido.
6. **LRU:** em todo acesso da two-way, HIT ou MISS, `c_lru[conjunto]` passa a apontar para a outra via.
7. Leitura: devolve `c_dado0` ou `c_dado1` conforme o offset. Escrita: grava na cache e em `memoria` (write-through); na falta, o bloco é trazido antes (write-allocate).
8. Chama `registrar_acesso(tipo, endereço, hit, substituiu)`. O SW conta como 1 acesso.

## Critério de pronto

`testes/t01_exemplo.txt` reproduz a tabela do slide 32: direta com 2 HITs, 7 MISSes e 4 substituições; two-way com 4 HITs, 5 MISSes e 1 substituição. Os demais resultados estão em [testes.md](testes.md).
