# Leitura do arquivo (`src/entrada.asm`)

Tudo o que acontece antes da primeira instrução rodar: abrir o arquivo, conferir cada linha e transformar os 32 caracteres `0`/`1` em uma palavra de 32 bits.

## O que a rotina `carregar_arquivo` faz

1. Pergunta o nome do arquivo (Enter vazio = `programa.txt`).
2. Abre (syscall 13), lê tudo para `buffer_arquivo` em laço até o fim do arquivo ou 8191 bytes (syscall 14) e fecha (syscall 16).
3. Percorre o buffer pulando o BOM UTF-8 e as linhas em branco, valida cada linha (exatamente 32 caracteres `0`/`1`), converte com `sll`/`or` e grava em `programa[n]`.
4. Preenche `n_instr` e retorna `$v1` = código de erro e `$v0` = `n_instr`.
5. Se `carga_verbose != 0` (padrão), imprime cada instrução em hexadecimal, para conferência com o enunciado.

## Contrato

| Item | Valor |
|---|---|
| Rotina | `carregar_arquivo` (sem argumentos) |
| Sucesso | `$v1 = 0`, `$v0 = n_instr`, `programa[0..n-1]` preenchido |
| Erro | `$v1` = código abaixo, `n_instr = 0`, mensagem já impressa |
| Registradores | `$s0–$s7`, `$sp`, `$gp`, `$fp` preservados; `$ra` salvo na pilha |
| Repetível | zera `programa` e `n_instr` a cada chamada |

## Códigos de erro (`$v1`)

| Código | Significado | Mensagem |
|---|---|---|
| 0 | sucesso | (listagem em hexa, se `carga_verbose`) |
| 1 | arquivo não encontrado / falha ao abrir | `ERRO: arquivo 'xxx' nao encontrado ou nao pode ser aberto.` |
| 2 | falha na leitura | `ERRO: falha na leitura do arquivo.` |
| 3 | arquivo vazio ou sem instrução | `ERRO: arquivo vazio ou sem nenhuma instrucao.` |
| 4 | tamanho ≠ 32 | `ERRO [linha N] tamanho invalido (K caracteres, esperado 32).` |
| 5 | caractere inválido | `ERRO [linha N, coluna C]: caractere invalido ...` |
| 6 | mais de 64 instruções | `ERRO [linha N]: programa excede o limite de 64 instrucoes.` |
| 7 | arquivo maior que o buffer | `ERRO: arquivo maior que o buffer (8191 bytes).` |

## Decisões de implementação

- **BOM UTF-8** (`EF BB BF`) no início do arquivo é ignorado (arquivos salvos no Windows).
- A numeração de linha é **física** (conta linhas em branco, começa em 1), para o usuário achar o erro no editor.
- **Espaço é caractere inválido**, inclusive no fim da linha.
- **Caractere inválido tem precedência sobre tamanho errado** na mesma linha: o erro 5 é detectado durante a varredura, antes da conferência de tamanho.
- Quebras de linha **LF e CRLF** são aceitas, com ou sem `\n` no final; linhas em branco são ignoradas em qualquer posição.
- Byte `0x00` no meio do arquivo é tratado como fim do texto.
- A conversão usa `sll` + `or`, o que preserva o bit mais significativo (ex.: `0xAC080200`) sem risco de overflow de `add`.
- A impressão em hexadecimal usa rotina própria (`carga_imprimir_hex`), com dígitos maiúsculos e sempre 8 dígitos.
