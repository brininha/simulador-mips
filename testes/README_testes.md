# Testes da Frente 1 — arquivos de entrada

Cada `.txt` contém uma instrução MIPS por linha, em binário ASCII de **exatamente 32
caracteres** (`0`/`1`), no formato do enunciado. Os arquivos foram gerados por
`gerar_testes.py` (script auxiliar na raiz do repositório — **não** faz parte da
solução) e conferidos de duas formas: calculados a partir dos campos da
codificação MIPS e reconvertidos do binário impresso.

Codificação usada nos cálculos:

- R-type (`ADD`): `opcode(6)=000000 | rs(5) | rt(5) | rd(5) | shamt(5)=00000 | funct(6)=100000`
- I-type (`ADDI`, `LW`, `SW`): `opcode(6) | rs(5) | rt(5) | imm(16 em complemento de 2)`
- `ADDI` opcode = `001000` (8), `LW` = `100011` (0x23), `SW` = `101011` (0x2B)

Resultado "obtido" = saída real do MARS 4.5.1 executando
`frente1_carregar_arquivo.asm` (modo verbose ligado, `f1_verbose = 1`).

## Tabela de testes

| Arquivo | Instrução(ões) | Hexa(s) esperado(s) | Resultado esperado | Obtido no MARS |
|---|---|---|---|---|
| `t01_exemplo.txt` | ADDI R8,R0,42 / SW R8,512(R0) / SW R8,576(R0) / LW R9,512(R0) / LW R10,576(R0) | `2008002A AC080200 AC080240 8C090200 8C0A0240` | OK, `n_instr=5`, `$v1=0` | OK — idêntico ao slide 27 |
| `t02_curta.txt` | linhas 1,2 ok; linha 3 com 31 chars; linha 4 ok | — | erro 4, "linha 3 ... 31 caracteres" | `ERRO [linha 3] tamanho invalido (31 caracteres, esperado 32).` `$v1=4` |
| `t03_longa.txt` | linha 2 com 33 chars (só 0/1) | — | erro 4, "linha 2 ... 33 caracteres" | `ERRO [linha 2] tamanho invalido (33 caracteres, esperado 32).` `$v1=4` |
| `t04_char.txt` | `2` na coluna 7 da linha 2 | — | erro 5, linha 2 coluna 7 | `ERRO [linha 2, coluna 7]: caractere invalido '2' (ASCII 50)...` `$v1=5` |
| `t04b_espaco.txt` | espaço na coluna 11 da linha 3 | — | erro 5, ASCII 32 | `ERRO [linha 3, coluna 11]: caractere invalido ' ' (ASCII 32)...` `$v1=5` |
| `t04c_espaco_fim.txt` | espaço no fim da linha 3 (32 bits + espaço = 33 chars) | — | erro 5 na coluna 33 (erro 5 tem precedência sobre erro 4) | `ERRO [linha 3, coluna 33]: caractere invalido ' ' (ASCII 32)...` `$v1=5` |
| `t05_vazio.txt` | arquivo de 0 bytes | — | erro 3 | `ERRO: arquivo vazio ou sem nenhuma instrucao.` `$v1=3` |
| `t05b_brancos.txt` | só `\n\n\r\n\n` | — | erro 3 | idem, `$v1=3` |
| `t06_crlf.txt` | exemplo com CRLF, sem `\n` final | mesmos do t01 | OK | OK, mesmos hexas |
| `t06b_misto.txt` | exemplo com LF/CRLF mistos + `\n` final | mesmos do t01 | OK | OK, mesmos hexas |
| `t07_65.txt` | 65× `ADDI R8,R0,1` = `20080001` | — | erro 6 na linha 65 | `ERRO [linha 65]: programa excede o limite de 64 instrucoes.` `$v1=6` |
| `t07b_64.txt` | exatamente 64× `ADDI R8,R0,1` | `20080001` ×64 | OK, `n_instr=64` | OK, `n_instr=64` |
| `t08_imm.txt` | ADDI R8,R0,-1 / ADDI R9,R0,-32768 / ADDI R10,R0,32767 / ADDI R11,R8,-1 | `2008FFFF 20098000 200A7FFF 210BFFFF` | OK | OK, hexas conferem |
| `t09_r0.txt` | ADDI R0,R0,5 / ADDI R8,R0,7 / ADD R0,R8,R8 | `20000005 20080007 01080020` | OK | OK, hexas conferem |
| `t10_bloco.txt` | LW R9,256(R0) / LW R10,260(R0) | `8C090100 8C0A0104` | OK | OK |
| `t11_conflito.txt` | LW R9,512 / LW R10,576 / LW R11,640 / LW R9,576 / LW R10,512 | `8C090200 8C0A0240 8C0B0280 8C090240 8C0A0200` | OK | OK |
| `t12_end.txt` | ADDI R8,R0,42 / SW R8,514(R0) / LW R9,2048(R0) / ADDI R10,R0,1 | `2008002A AC080202 8C090800 200A0001` | OK | OK |
| `t13_coerencia.txt` | ADDI R8,R0,42 / SW R8,512 / LW R9,576 / LW R11,640 / LW R12,704 / LW R10,512 | `2008002A AC080200 8C090240 8C0B0280 8C0C02C0 8C0A0200` | OK | OK |
| `t14_add.txt` | ADDI R8,R0,32767; 16× ADD R8,R8,R8; ADD R9,R8,R8 (18 linhas) | `20087FFF` + `01084020`×16 + `01084820` | OK | OK |
| `t15_brancos.txt` | exemplo com linhas em branco no início, meio e fim | mesmos do t01 | OK, `n_instr=5` | OK |
| `t16_bom.txt` | BOM UTF-8 (`EF BB BF`) + exemplo | mesmos do t01 | OK (premissa: BOM ignorado) | OK |
| `t17_precedencia.txt` | linha de 31 chars contendo `x` | — | erro 5 (precedência sobre erro 4) | `ERRO [linha 2, coluna 30]: caractere invalido 'x' (ASCII 120)...` `$v1=5` |
| `t18_naoprint.txt` | TAB (ASCII 9) na coluna 16 da linha 2 | — | erro 5 imprimindo só `(ASCII 9)` | `ERRO [linha 2, coluna 16]: caractere invalido (ASCII 9)...` `$v1=5` |
| `t19_grande.txt` | 9000 bytes de `0` | — | erro 7 | `ERRO: arquivo maior que o buffer (8191 bytes).` `$v1=7` |

## Testes de fluxo (main de teste da Frente 1)

- **Idempotência**: `t01` → responder "1" → `t05_vazio` → responder "1" → `t01`.
  Obtido: 1ª chamada `v1=0, n_instr=5`; 2ª `v1=3` (sem lixo da 1ª); 3ª `v1=0,
  n_instr=5` novamente. OK.
- **Erro após sucesso**: após um arquivo válido, um arquivo com erro deixa
  `n_instr=0` (o main de teste não imprime `n_instr` quando `v1 != 0`, e o
  contrato garante `n_instr` zerado no início de cada chamada).
- **Arquivo inexistente**: `nao_existe_xyz.txt` →
  `ERRO: arquivo 'nao_existe_xyz.txt' nao encontrado ou nao pode ser aberto.` `$v1=1`. OK.
- **Enter vazio**: usa `programa.txt` (foi colocado na raiz um `programa.txt`
  com o conteúdo do t01 durante o teste) → carregou 5 instruções. OK.

## Análise de cache para as Frentes 3 e 4 (só acessos de dado)

Bloco = endereço ÷ 8 (endereço já alinhado a palavra; SW/LW não alinhados são
tratados na execução). Índice mapeamento direto = bloco mod 8; conjunto
two-way = bloco mod 4. **Atenção**: os blocos de instrução também ocupam a
cache (conjunto 0 para PC baixo), o que pode alterar HIT/MISS na prática.

| Teste | Acesso (endereço) | Bloco | Índice direta (mod 8) | Conjunto two-way (mod 4) | Comentário |
|---|---|---|---|---|---|
| t10 | LW 256(R0) | 32 | 0 | 0 | MISS (1ª vez) |
| t10 | LW 260(R0) | 32 | 0 | 0 | **HIT** — mesmo bloco 32 |
| t11 | LW 512(R0) | 64 | 0 | 0 | MISS |
| t11 | LW 576(R0) | 72 | 0 | 0 | MISS |
| t11 | LW 640(R0) | 80 | 0 | 0 | MISS |
| t11 | LW 576(R0) | 72 | 0 | 0 | direta: MISS (expulsa 80? não — expulsa o morador do índice 0); two-way: **HIT** |
| t11 | LW 512(R0) | 64 | 0 | 0 | direta: MISS; two-way: MISS (64 foi o 1º a sair pelo LRU) |
| t12 | SW 514(R0) | 64* | 0 | 0 | *514 não é múltiplo de 8 — o enunciado manda avisar e pular o acesso na execução |
| t12 | LW 2048(R0) | 256 | 0 | 0 | bloco 256 também cai no índice/conjunto 0 |
| t13 | SW 512(R0) | 64 | 0 | 0 | MISS — grava 42 |
| t13 | LW 576(R0) | 72 | 0 | 0 | MISS |
| t13 | LW 640(R0) | 80 | 0 | 0 | MISS |
| t13 | LW 704(R0) | 88 | 0 | 0 | MISS |
| t13 | LW 512(R0) | 64 | 0 | 0 | MISS — bloco 64 já foi expulso; deve ler 42 da memória principal (coerência) |

Resumo esperado de dados (sem contar fetch de instrução):

- **t10**: direta = M,H; two-way = M,H.
- **t11**: direta = M,M,M,M,M (5 misses); two-way = M,M,M,H,M (1 hit).
- **t12**: SW 514 e LW 2048 = no máximo 1 acesso válido cada (514 é pulado).
- **t13**: direta = 5 misses; two-way = 5 misses, mas o último LW deve retornar
  42 por coerência com a memória principal.
