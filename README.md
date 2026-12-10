# EP2 OAC — Simulador de processador MIPS com cache

Simulador de processador MIPS com cache de mapeamento direto e two-way (LRU), escrito inteiramente em Assembly para o simulador MARS.

O programa lê um arquivo de texto com instruções em binário, carrega-as numa memória simulada e as executa duas vezes: primeiro com cache de mapeamento direto, depois com cache two-way. Ao final, mostra o estado dos registradores e da memória e compara o desempenho das duas caches.

![Animação: o arquivo é lido, as instruções são executadas e os acessos passam pela cache direta e pela two-way, que acerta o dobro](docs/img/como-funciona.gif)

*A animação segue o exemplo do enunciado (`testes/t01_exemplo.txt`) do começo ao fim. Para gerar de novo: `python3 docs/gerar_animacao.py`.*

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
│   ├── resultados.asm           # registro de acessos, estatísticas e relatório
│   └── rotinas_provisorias.asm  # versão simplificada da cache (temporário)
├── testes/
│   ├── t01_exemplo.txt … t19_grande.txt   # arquivos de entrada
│   ├── teste_registrar_acesso.asm  # teste isolado do registro de acessos
│   └── gerar_testes.py          # script de apoio que gera t01–t16
├── docs/
│   ├── instalacao.md            # instalar e configurar o MARS (Ubuntu e Windows)
│   ├── arquitetura.md           # visão geral, mapa de memória, contratos e premissas
│   ├── leitura-do-arquivo.md    # entrada.asm em detalhe
│   ├── processador.md           # processador.asm e main.asm em detalhe
│   ├── testes.md                # o que cada teste verifica e o resultado esperado
│   ├── gerar_animacao.py        # gera a animação do README
│   └── img/                     # prints e animação usados na documentação
└── README.md
```

## Instalação e execução

Requisitos: Java 8 ou superior e o [MARS 4.5](https://github.com/dpetersanderson/MARS/releases/download/v.4.5.1/Mars4_5.jar) (`Mars4_5.jar`, não versionado no repositório).

**O passo a passo completo, com os comandos para Ubuntu e Windows e prints da configuração, está em [docs/instalacao.md](docs/instalacao.md).**

Resumo no Ubuntu:

```bash
sudo apt install -y default-jre
mkdir -p ~/mars
wget -O ~/mars/Mars4_5.jar https://github.com/dpetersanderson/MARS/releases/download/v.4.5.1/Mars4_5.jar
git clone https://github.com/brininha/simulador-mips.git
cd simulador-mips
java -jar ~/mars/Mars4_5.jar
```

No MARS, uma única vez: em **Settings**, marque **Assemble all files in directory** e **Initialize Program Counter to global 'main' if defined**. Depois abra `src/main.asm`, clique em **Assemble** (`F3`) e **Run** (`F5`), e digite o arquivo de entrada no painel Run I/O, por exemplo `testes/t01_exemplo.txt`.

Pelo terminal, sem a interface:

```bash
java -jar ~/mars/Mars4_5.jar nc sm src/*.asm
```

> ⚠️ **Arquivo não encontrado?** O MARS procura o arquivo a partir da pasta de onde **ele** foi aberto, e não da pasta do `.asm`. Abra o MARS da raiz do repositório ou digite o caminho completo do arquivo.

### Regras para o código funcionar com vários arquivos

- Só o `main.asm` pode ter o rótulo `main`, com a linha `.globl main`.
- Rotinas usadas por outros arquivos precisam de `.globl` (ex.: `.globl ler_palavra`).
- Rótulos internos começam com um prefixo da rotina (`carga_`, `exec_`, `reini_`…) para não repetir entre arquivos.
- Só o `dados.asm` declara as estruturas da máquina simulada.
- Quando `cache.asm` estiver completo, apague `rotinas_provisorias.asm`, senão o MARS acusa rótulos duplicados.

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

- [Instalação e configuração do MARS](docs/instalacao.md)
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
