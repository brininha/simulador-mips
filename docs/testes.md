# Testes

Os arquivos ficam em `testes/`. Cada `.txt` contém uma instrução MIPS por linha, em binário ASCII de exatamente 32 caracteres. `testes/gerar_testes.py` gera de novo os arquivos t01–t16 (os t17–t19 foram montados à mão); o script é só ferramenta de apoio e não faz parte do simulador.

> O `.gitattributes` marca `testes/*.txt` como `-text`, para o git não converter as quebras de linha. Sem isso, os testes de CRLF (t05b, t06, t06b) perdem os `\r` ao serem commitados no Windows e deixam de testar o que deveriam.

Para rodar um teste pelo terminal, a partir da raiz do repositório:

```bash
echo testes/t01_exemplo.txt | java -jar Mars4_5.jar nc sm src/*.asm
```

## Codificação usada

- Tipo R (`ADD`): `opcode(6)=000000 | rs(5) | rt(5) | rd(5) | shamt(5)=00000 | funct(6)=100000`
- Tipo I (`ADDI`, `LW`, `SW`): `opcode(6) | rs(5) | rt(5) | imm(16, complemento de 2)`
- `ADDI` = 8, `LW` = 35 (0x23), `SW` = 43 (0x2B)

## Leitura e validação do arquivo

| Arquivo | Conteúdo | Resultado esperado |
|---|---|---|
| `t01_exemplo.txt` | exemplo do enunciado: ADDI R8,R0,42 / SW R8,512(R0) / SW R8,576(R0) / LW R9,512(R0) / LW R10,576(R0) | hexas `2008002A AC080200 AC080240 8C090200 8C0A0240` (slide 27) |
| `t02_curta.txt` | linha 3 com 31 caracteres | erro 4 na linha 3 |
| `t03_longa.txt` | linha 2 com 33 caracteres | erro 4 na linha 2 |
| `t04_char.txt` | `2` na coluna 7 da linha 2 | erro 5, linha 2, coluna 7 |
| `t04b_espaco.txt` | espaço na coluna 11 da linha 3 | erro 5, ASCII 32 |
| `t04c_espaco_fim.txt` | espaço depois dos 32 bits da linha 3 | erro 5 na coluna 33 (precedência sobre o erro 4) |
| `t05_vazio.txt` | arquivo de 0 bytes | erro 3 |
| `t05b_brancos.txt` | só linhas em branco | erro 3 |
| `t06_crlf.txt` | exemplo com CRLF, sem quebra final | mesmos hexas do t01 |
| `t06b_misto.txt` | LF e CRLF misturados | mesmos hexas do t01 |
| `t07_65.txt` | 65 instruções | erro 6 na linha 65 |
| `t07b_64.txt` | exatamente 64 instruções | carrega 64 |
| `t15_brancos.txt` | linhas em branco no início, meio e fim | mesmos hexas do t01 |
| `t16_bom.txt` | BOM UTF-8 + exemplo | mesmos hexas do t01 |
| `t17_precedencia.txt` | linha de 31 caracteres contendo `x` | erro 5 (precedência sobre o erro 4) |
| `t18_naoprint.txt` | TAB na coluna 16 da linha 2 | erro 5 mostrando só `(ASCII 9)` |
| `t19_grande.txt` | 9000 bytes | erro 7 |

Arquivo inexistente gera erro 1; Enter vazio tenta abrir `programa.txt`.

## Execução das instruções

| Arquivo | Instruções | Estado final esperado (nas duas rodadas) |
|---|---|---|
| `t01_exemplo.txt` | exemplo do enunciado | R8 = R9 = R10 = 42; Mem[512] = Mem[576] = 42 |
| `t07b_64.txt` | 64× ADDI R8,R0,1 | R8 = 1 |
| `t08_imm.txt` | ADDI R8,R0,-1 / ADDI R9,R0,-32768 / ADDI R10,R0,32767 / ADDI R11,R8,-1 | R8 = -1, R9 = -32768, R10 = 32767, R11 = -2 |
| `t09_r0.txt` | ADDI R0,R0,5 / ADDI R8,R0,7 / ADD R0,R8,R8 | R0 = 0, R8 = 7 |
| `t12_end.txt` | ADDI R8,R0,42 / SW R8,514(R0) / LW R9,2048(R0) / ADDI R10,R0,1 | avisos de endereço desalinhado (514) e fora da memória (2048); R8 = 42, R10 = 1 |
| `t13_coerencia.txt` | ADDI R8,R0,42 / SW R8,512 / LW R9,576 / LW R11,640 / LW R12,704 / LW R10,512 | R8 = R10 = 42; Mem[512] = 42 |
| `t14_add.txt` | ADDI R8,R0,32767; 16× ADD R8,R8,R8; ADD R9,R8,R8 | R8 = 2147418112, R9 = -131072 (overflow sem exceção) |

Uma instrução com opcode inexistente (ex.: `0xFC000000`) ou ADD com funct errado gera `Aviso: instrucao desconhecida no PC = X` e a execução continua.

## Registro de acessos

`testes/teste_registrar_acesso.asm` testa `registrar_acesso` e `stats_reinicializar` sem depender da cache: alimenta a rotina com os 9 acessos do exemplo do enunciado e os resultados esperados nos dois modos. Tem `main` próprio, por isso fica fora de `src/`:

```bash
java -jar Mars4_5.jar nc testes/teste_registrar_acesso.asm src/dados.asm src/resultados.asm
```

Esperado: 9 linhas de histórico por modo, com os contadores `FETCH 5 2 3 0 | LW 2 0 2 2 | SW 2 0 2 2` na direta (2 hits, 7 misses, 4 substituições) e `FETCH 5 2 3 0 | LW 2 2 0 0 | SW 2 0 2 1` na two-way (4 hits, 5 misses, 1 substituição).

## Comportamento esperado da cache (só acessos de dados)

Bloco = endereço ÷ 8. Vaga na direta = bloco mod 8; conjunto na two-way = bloco mod 4. Os blocos de instrução também ocupam a cache (conjunto 0 para PC baixo), o que pode alterar HIT/MISS na prática.

| Teste | Acesso | Bloco | Direta (mod 8) | Two-way (mod 4) | Comentário |
|---|---|---|---|---|---|
| t10 | LW 256 | 32 | 0 | 0 | MISS |
| t10 | LW 260 | 32 | 0 | 0 | HIT (mesmo bloco) |
| t11 | LW 512 | 64 | 0 | 0 | MISS |
| t11 | LW 576 | 72 | 0 | 0 | MISS |
| t11 | LW 640 | 80 | 0 | 0 | MISS |
| t11 | LW 576 | 72 | 0 | 0 | direta: MISS; two-way: HIT |
| t11 | LW 512 | 64 | 0 | 0 | MISS nas duas (na two-way, 64 saiu pelo LRU) |
| t13 | SW 512 | 64 | 0 | 0 | MISS, grava 42 |
| t13 | LW 576, 640, 704 | 72, 80, 88 | 0 | 0 | MISS |
| t13 | LW 512 | 64 | 0 | 0 | MISS; deve ler 42 da memória (write-through) |

Resumo:

- **t10:** direta e two-way = M, H.
- **t11:** direta = 5 misses; two-way = M, M, M, H, M.
- **t12:** os dois acessos inválidos são pulados e não contam.
- **t13:** 5 misses nas duas; o último LW precisa retornar 42.

Para o exemplo do enunciado (contando as buscas de instrução): direta com 2 HITs, 7 MISSes e 4 substituições (22,22% de acerto); two-way com 4 HITs, 5 MISSes e 1 substituição (44,44%).
