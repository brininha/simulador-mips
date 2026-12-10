# Processador e programa principal

`src/processador.asm` é o "cérebro" da máquina simulada: prepara tudo do zero, coloca o programa na memória e repete o ciclo *buscar → decodificar → executar* até acabarem as instruções. `src/main.asm` chama tudo na ordem certa e roda as duas caches em sequência.

## Rotinas públicas

### `reinicializar`

Deixa a máquina como nova antes de cada rodada, para a segunda não herdar nada da primeira:

1. Zera R0–R31.
2. Zera os 1024 bytes da memória simulada.
3. Zera `PC_sim` e `IR_sim`.
4. Copia `programa[0..n_instr-1]` para os endereços 0, 4, 8…
5. Chama `cache_reinicializar` e `stats_reinicializar`.

### `executar_programa`

Enquanto `PC_sim < n_instr × 4`:

1. **Busca:** `ler_palavra(PC_sim, FETCH)` → `IR_sim`. A busca passa pela cache, como qualquer outro acesso.
2. `PC_sim += 4`.
3. **Decodificação** (`decodificar`): recorta os campos com shifts e máscaras.
4. **Execução** (`executar`).
5. Grava 0 em R0, desfazendo qualquer escrita nele.

### `mostrar_estado`

Imprime R0 (sempre, para mostrar que continua 0), os registradores R1–R31 diferentes de zero e as palavras não nulas da área de dados (256–1020).

## Decodificação

| Campo | Bits | Como é extraído |
|---|---|---|
| opcode | 31–26 | `srl 26` |
| rs | 25–21 | `srl 21` + `andi 0x1F` |
| rt | 20–16 | `srl 16` + `andi 0x1F` |
| rd | 15–11 | `srl 11` + `andi 0x1F` |
| funct | 5–0 | `andi 0x3F` |
| imediato | 15–0 | `sll 16` + `sra 16` (extensão de sinal) |

## Instruções suportadas

| Instrução | Formato | opcode / funct | Operação |
|---|---|---|---|
| ADD | R | 0 / 32 | `R[rd] = R[rs] + R[rt]` |
| ADDI | I | 8 | `R[rt] = R[rs] + imm` |
| LW | I | 35 | `R[rt] = Mem[R[rs] + imm]` (via `ler_palavra`, tipo LW) |
| SW | I | 43 | `Mem[R[rs] + imm] = R[rt]` (via `escrever_palavra`) |

As somas usam `addu`, para que o overflow "dê a volta" sem gerar exceção no MARS. Qualquer outro opcode, ou opcode 0 com funct diferente de 32, gera `Aviso: instrucao desconhecida no PC = X` e a execução segue.

## Cálculo de endereço (LW/SW)

`calcular_endereco` soma `R[rs] + imm` e confere:

- **Desalinhado** (não múltiplo de 4): aviso, instrução pulada, sem acesso à cache.
- **Fora da memória** (negativo ou > 1020): aviso, instrução pulada, sem acesso à cache.
- **Abaixo de 256** (área de código): permitido, com aviso.

## Rotinas provisórias

Enquanto `cache.asm` não está pronto, `src/rotinas_provisorias.asm` fornece `ler_palavra`/`escrever_palavra` que acessam a memória direto (sem cache) e um `cache_reinicializar` vazio. Isso permite testar o processador de ponta a ponta. O arquivo deve ser apagado quando as rotinas verdadeiras forem adicionadas a `cache.asm` (veja [arquitetura.md](arquitetura.md#rotinas-provisórias)).

## Critério de pronto

Ao fim do exemplo do enunciado (`testes/t01_exemplo.txt`), R8 = R9 = R10 = 42 e a memória em 512 e 576 vale 42, nas duas rodadas.
