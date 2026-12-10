# EP2 OAC — Simulador de processador MIPS com cache

Simulador de processador MIPS com cache de mapeamento direto e two-way (LRU), escrito inteiramente em Assembly para o simulador MARS.

O programa lê um arquivo de texto com instruções em binário, carrega-as numa memória simulada e as executa duas vezes: primeiro com cache de mapeamento direto, depois com cache two-way. Ao final, mostra o estado dos registradores e da memória e compara o desempenho das duas caches.

> 🚧 Em desenvolvimento.

## Integrantes

Manuela Campos Amorim, Mariana Medeiros Santos, Mikelly Dantas Reis e Sabrina Cristan.

## Estrutura do repositório

```
simulador-mips/
├── src/
│   ├── main.asm                 # programa principal: carrega e roda as duas caches
│   ├── dados.asm                # .data compartilhado (memória, registradores, cache)
│   ├── entrada.asm              # leitura e validação do arquivo de instruções
│   ├── processador.asm          # ciclo de busca, decodificação e execução
│   ├── cache.asm                # cache de mapeamento direto e two-way
│   ├── resultados.asm           # estatísticas, relatório e comparação
│   └── rotinas_provisorias.asm  # versões simplificadas da cache e do relatório (temporário)
├── testes/
│   ├── t01_exemplo.txt … t19_grande.txt   # arquivos de entrada
│   └── gerar_testes.py          # script de apoio que gera t01–t16
├── docs/
│   ├── arquitetura.md           # visão geral, mapa de memória, contratos e premissas
│   ├── leitura-do-arquivo.md    # entrada.asm em detalhe
│   ├── processador.md           # processador.asm e main.asm em detalhe
│   └── testes.md                # o que cada teste verifica e o resultado esperado
└── README.md
```

## Requisitos

- Java 8 ou superior
- [MARS 4.5](https://github.com/dpetersanderson/MARS/releases) (arquivo `Mars4_5.jar`, não versionado no repositório)

## Como clonar

```bash
git clone https://github.com/brininha/simulador-mips.git
cd simulador-mips
```

## Como abrir e rodar no MARS

O código está dividido em vários arquivos `.asm` dentro de `src/`. O MARS consegue montar todos juntos, mas é preciso ativar duas opções **uma única vez**:

1. Abra o MARS **a partir da raiz do repositório** (`java -jar caminho/para/Mars4_5.jar`), para que os caminhos `testes/...` funcionem.
2. No menu **Settings**, marque:
   - ✅ **Assemble all files in directory**: monta todos os `.asm` da pasta juntos.
   - ✅ **Initialize Program Counter to global 'main' if defined**: a execução começa pelo `main`, não importa qual arquivo esteja aberto.
3. Em **File → Open**, abra `src/main.asm`.
4. Clique em **Assemble** (ícone de chave inglesa ou `F3`).
5. Clique em **Run** (ícone de play ou `F5`).
6. Quando o programa pedir, digite o nome do arquivo de entrada, por exemplo `testes/t01_exemplo.txt`. Enter vazio usa `programa.txt`.

Também dá para rodar pelo terminal, sem abrir a interface:

```bash
java -jar Mars4_5.jar nc sm src/*.asm
```

> ⚠️ **Arquivo não encontrado?** O MARS procura o arquivo a partir da pasta de onde **ele** foi aberto, e não da pasta do `.asm`. Abra o MARS da raiz do repositório ou digite o caminho completo do arquivo.

### Regras para o código funcionar com vários arquivos

- Só o `main.asm` pode ter o rótulo `main`, com a linha `.globl main`.
- Rotinas usadas por outros arquivos precisam de `.globl` (ex.: `.globl ler_palavra`).
- Rótulos internos começam com um prefixo da rotina (`carga_`, `exec_`, `reini_`…) para não repetir entre arquivos.
- Só o `dados.asm` declara as estruturas da máquina simulada.
- Quando `cache.asm` e `resultados.asm` estiverem completos, apague `rotinas_provisorias.asm`, senão o MARS acusa rótulos duplicados.

## Formato do arquivo de entrada

Um arquivo `.txt` com uma instrução por linha, cada uma com **exatamente 32 caracteres** `0` ou `1` (máximo de 64 instruções):

```
00100000000010000000000000101010
10101100000010000000001000000000
10101100000010000000001001000000
10001100000010010000001000000000
10001100000010100000001001000000
```

Instruções aceitas: `ADD`, `ADDI`, `LW` e `SW`. Linhas em branco, quebras CRLF e BOM UTF-8 são aceitos. Detalhes em [docs/leitura-do-arquivo.md](docs/leitura-do-arquivo.md).

## Documentação

- [Arquitetura e premissas](docs/arquitetura.md)
- [Leitura do arquivo](docs/leitura-do-arquivo.md)
- [Processador e programa principal](docs/processador.md)
- [Testes](docs/testes.md)

## Como contribuir (fluxo do grupo)

```bash
git pull                      # sempre antes de começar
# ... editar o arquivo da sua parte ...
git add src/cache.asm
git commit -m "feat: busca na cache two-way com LRU"
git push
```

Mensagens de commit seguem o padrão `tipo: descrição` (`feat`, `fix`, `docs`, `test`, `refactor`, `chore`).
