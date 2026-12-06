# EP2 OAC — Simulador de Processador MIPS com Cache

Simulador de processador MIPS com cache de mapeamento direto e two-way (LRU), escrito inteiramente em Assembly para o simulador MARS.

> 🚧 Em desenvolvimento.

## Integrantes

Manuela Campos Amorim, Mariana Medeiros Santos, Mikelly Dantas Reis e Sabrina Cristan.

## Estrutura do repositório

```
simulador-mips/
├── src/
│   ├── main.asm          # programa principal (Frente 2)
│   ├── dados.asm         # bloco .data compartilhado
│   ├── entrada.asm       # leitura e conversão do arquivo (Frente 1)
│   ├── processador.asm   # fetch, decode, execute (Frente 2)
│   ├── cache.asm         # cache direta e two-way (Frente 3)
│   └── resultados.asm    # estatísticas e relatório (Frente 4)
├── testes/               # arquivos de entrada t01–t14
└── README.md
```

## Requisitos

- Java 8 ou superior
- [MARS 4.5](https://dpetersanderson.github.io/) (arquivo `Mars4_5.jar`)

## Como clonar

```bash
git clone https://github.com/brininha/simulador-mips.git
cd simulador-mips
```

## Como abrir e rodar no MARS

O código está dividido em vários arquivos `.asm`, um por frente. O MARS consegue montar todos juntos, mas é preciso ativar duas opções **uma única vez**:

1. Abra o MARS (dois cliques no `Mars4_5.jar`, ou `java -jar Mars4_5.jar` no terminal).
2. No menu **Settings**, marque:
   - ✅ **Assemble all files in directory**: monta todos os `.asm` da pasta juntos.
   - ✅ **Initialize Program Counter to global 'main' if defined**: faz a execução começar pelo `main`, não importa qual arquivo esteja aberto.
3. Em **File → Open**, abra `src/main.asm`.
4. Clique em **Assemble** (ícone de chave inglesa ou `F3`).
5. Clique em **Run** (ícone de play ou `F5`).
6. Quando o programa pedir, digite o nome do arquivo de entrada, por exemplo:
   ```
   testes/t01_exemplo.txt
   ```

> ⚠️ **Onde fica o arquivo de entrada?** O MARS procura o arquivo a partir da pasta de onde **ele** foi aberto, e não da pasta do `.asm`. Se aparecer "arquivo não encontrado", digite o caminho completo (ex.: `C:\Users\voce\ep2-oac-simulador-mips\testes\t01_exemplo.txt`) ou abra o MARS de dentro da pasta do repositório: `java -jar caminho/para/Mars4_5.jar`.

### Regras para o código funcionar com vários arquivos

- Só o `main.asm` pode ter o rótulo `main`, e ele precisa da linha `.globl main`.
- Rótulos usados por outros arquivos (as rotinas dos contratos) precisam de `.globl`. Exemplo: `.globl ler_palavra`.
- Rótulos internos começam com o nome da rotina (`ler_palavra_hit:`) para não repetir entre arquivos.
- Só o `dados.asm` declara as listas da máquina simulada no `.data`.

## Formato do arquivo de entrada

Um arquivo `.txt` com uma instrução por linha, cada uma com **exatamente 32 caracteres** `0` ou `1` (máximo de 64 instruções):

```
00100000000010000000000000101010
10101100000010000000001000000000
10101100000010000000001001000000
10001100000010010000001000000000
10001100000010100000001001000000
```

Instruções aceitas: `ADD`, `ADDI`, `LW` e `SW`.

## Como contribuir (fluxo do grupo)

```bash
git pull                      # sempre antes de começar
# ... editar o arquivo da sua frente ...
git add src/cache.asm
git commit -m "cache: busca no modo two-way com LRU"
git push
```

Cada pessoa edita principalmente o arquivo da própria frente, o que evita conflitos.