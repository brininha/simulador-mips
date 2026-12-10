# Frente 1 — Entrada: ler e conferir o arquivo

Implementação completa da rotina `carregar_arquivo` em Assembly MIPS puro
(MARS 4.5+), sem `.include` e sem dependências de outros arquivos.

**Arquivo:** `frente1_carregar_arquivo.asm`

## O que a rotina faz

1. Pergunta o nome do arquivo (Enter vazio = `programa.txt`).
2. Abre (syscall 13), lê tudo para `buffer_arquivo` em laço até EOF ou
   8191 bytes (syscall 14), fecha (syscall 16).
3. Percorre o buffer pulando BOM UTF-8 e linhas em branco, valida cada
   linha (exatamente 32 caracteres `0`/`1`), converte para palavra de
   32 bits com `sll`/`or` e grava em `programa[n]`.
4. Preenche `n_instr`, retorna `$v1` = código de erro e `$v0` = `n_instr`.
5. Se `f1_verbose != 0`, imprime cada instrução em hexadecimal maiúsculo
   de 8 dígitos (rotina própria `f1_imprimir_hex`, **sem** syscall 34).

## Como rodar no MARS

1. Baixe o `Mars4_5.jar` (https://github.com/dpetersanderson/MARS/releases).
2. Abra o MARS e o arquivo `frente1_carregar_arquivo.asm`.
3. **Importante para o teste isolado:** este arquivo contém um `main`
   temporário (bloco marcado `INICIO/FIM DO MAIN DE TESTE DA FRENTE 1`).
   Rode com **Run → Assemble and Run**; o PC começa no `main`.
4. Digite o nome do arquivo quando pedido, por exemplo
   `testes/t01_exemplo.txt`, e depois `0` em "Testar outro arquivo?".

**Onde ficam os `.txt`:** o MARS resolve caminhos relativos a partir da
pasta de onde **ele** foi aberto, não da pasta do `.asm`. Se der
"arquivo não encontrado", rode o MARS de dentro da raiz do repositório
(`java -jar Mars4_5.jar`) ou digite o caminho completo
(ex.: `C:\caminho\simulador-mips\testes\t01_exemplo.txt`).

> O bloco `.data` compartilhado e o `main` de teste serão **removidos na
> integração** — as marcações `INICIO/FIM DO MAIN DE TESTE` e os dados
> `f1_*` estão isolados para facilitar o corte. Na integração, a rotina é
> chamada pela Frente 2 via `jal carregar_arquivo`.

## Contrato

| Item | Valor |
|---|---|
| Rotina | `carregar_arquivo` (sem argumentos) |
| Sucesso | `$v1 = 0`, `$v0 = n_instr`, `programa[0..n-1]` preenchido |
| Erro | `$v1` = código abaixo, `n_instr = 0`, mensagem já impressa |
| Registradores | `$s0–$s7`, `$sp`, `$gp`, `$fp` preservados; `$ra` salvo na pilha |
| Idempotente | zera `programa` e `n_instr` a cada chamada |

## Códigos de erro (`$v1`)

| Código | Significado | Mensagem |
|---|---|---|
| 0 | sucesso | (verbose opcional) |
| 1 | arquivo não encontrado / falha ao abrir | `ERRO: arquivo 'xxx' nao encontrado ou nao pode ser aberto.` |
| 2 | falha na leitura | `ERRO: falha na leitura do arquivo.` |
| 3 | arquivo vazio ou sem instrução | `ERRO: arquivo vazio ou sem nenhuma instrucao.` |
| 4 | tamanho ≠ 32 | `ERRO [linha N] tamanho invalido (K caracteres, esperado 32).` |
| 5 | caractere inválido | `ERRO [linha N, coluna C]: caractere invalido ...` |
| 6 | mais de 64 instruções | `ERRO [linha N]: programa excede o limite de 64 instrucoes.` |
| 7 | arquivo > buffer | `ERRO: arquivo maior que o buffer (8191 bytes).` |

## Premissas adotadas

- **BOM UTF-8** (`EF BB BF`) no início do arquivo é ignorado (arquivos
  salvos no Windows).
- Numeração de linha é **física** (conta linhas em branco, base 1) para o
  usuário achar o erro no editor.
- **Espaço é caractere inválido** (erro 5), inclusive no fim da linha —
  uma linha "32 bits + espaço" tem 33 caracteres, mas o erro reportado é
  o 5 (caractere inválido é detectado durante a varredura, antes da
  conferência de tamanho).
- **Erro 5 tem precedência sobre erro 4** na mesma linha: qualquer
  caractere inválido é reportado assim que encontrado.
- Quebras de linha **LF e CRLF** aceitas; arquivo **com ou sem** `\n` no
  final; **linhas em branco ignoradas** em qualquer posição.
- Byte `0x00` no meio do arquivo é tratado como fim do texto.
- Limite de leitura: **8191 bytes úteis** (o byte seguinte recebe `0` como
  terminador); arquivo que enche o buffer retorna erro 7.
- Conversão usa `sll` + `or` — preserva o bit mais significativo (ex.:
  `0xAC080200`, `0x8C090200`), sem risco de overflow de `add`/`mul`.
- `f1_verbose = 1` por padrão; a Frente 2/4 pode gravar `0` em
  `f1_verbose` para silenciar a listagem hexadecimal.

## Resultados dos testes (executados no MARS 4.5.1)

Todos os arquivos de `testes/` foram executados de verdade
(`java -jar Mars4_5.jar nc sm frente1_carregar_arquivo.asm`). Resumo:

| Teste | Esperado | Obtido |
|---|---|---|
| t01 exemplo | 5 hexas do slide 27, `v1=0`, `n=5` | **idêntico** |
| t02/t03 tamanho | erro 4 linha 3 (31) / linha 2 (33) | OK |
| t04/t04b/t04c char inválido | erro 5 com linha/coluna/ASCII | OK |
| t05/t05b vazio/brancos | erro 3 | OK |
| t06/t06b CRLF/misto | mesmos hexas do t01 | OK |
| t07 65 linhas | erro 6 linha 65 | OK |
| t07b 64 linhas | OK, `n=64` | OK |
| t08–t15 | hexas conforme tabela | OK |
| t16 BOM | mesmos hexas do t01 | OK |
| t17 precedência erro5>erro4 | erro 5 | OK |
| t18 caractere não imprimível | `(ASCII 9)` sem aspas | OK |
| t19 arquivo grande | erro 7 | OK |
| idempotência / 404 / Enter padrão | conforme contrato | OK |

Tabela completa com hexas e análise de cache: `testes/README_testes.md`.

## Observações para a integração

- Rótulos internos usam prefixo `f1_`; a rotina é `carregar_arquivo`.
- Nenhum nome reservado das outras frentes (`ler_palavra`, `executar`,
  `main` definitivo etc.) é definido aqui — o `main` existente está
  dentro do bloco de teste marcado para remoção.
- O `.data` compartilhado foi copiado exatamente como especificado;
  na integração ele deve ser substituído pelo `dados.asm` do grupo.
- As mensagens de erro são impressas pela própria rotina (o enunciado
  pede "dizer qual linha"); se o grupo preferir imprimir tudo no `main`,
  basta combinar — o contrato de `$v1` não muda.
