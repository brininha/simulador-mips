# Instalação e configuração do MARS

O simulador roda no **MARS 4.5**, um programa Java. É preciso ter o Java instalado (versão 8 ou superior; testado com o Java 21) e baixar o arquivo `Mars4_5.jar`. O `.jar` não fica no repositório.

- Download oficial: <https://github.com/dpetersanderson/MARS/releases/download/v.4.5.1/Mars4_5.jar>
- SHA-256 esperado: `ac340b676ba2b62246b9df77e62f81ad4447bcfd329ab539716bcd09950b7096`

## Ubuntu

1. Instale o Java:

   ```bash
   sudo apt update
   sudo apt install -y default-jre
   ```

2. Confira a instalação (deve mostrar a versão do Java):

   ```bash
   java -version
   ```

3. Baixe o MARS para uma pasta fixa, por exemplo `~/mars`:

   ```bash
   mkdir -p ~/mars
   wget -O ~/mars/Mars4_5.jar https://github.com/dpetersanderson/MARS/releases/download/v.4.5.1/Mars4_5.jar
   ```

4. (Opcional) Confira se o arquivo veio inteiro. O resultado deve ser igual ao SHA-256 acima:

   ```bash
   sha256sum ~/mars/Mars4_5.jar
   ```

5. Abra o MARS **de dentro da pasta do repositório**, para que os caminhos `testes/...` funcionem:

   ```bash
   cd ~/caminho/para/simulador-mips
   java -jar ~/mars/Mars4_5.jar
   ```

6. (Opcional) Crie um atalho `mars` no terminal:

   ```bash
   echo "alias mars='java -jar ~/mars/Mars4_5.jar'" >> ~/.bashrc
   source ~/.bashrc
   ```

   Depois disso, basta rodar `mars` dentro da pasta do repositório.

> **Letras muito pequenas** em telas de alta resolução? Abra com escala maior:
> `java -Dsun.java2d.uiScale=2 -jar ~/mars/Mars4_5.jar`

## Windows

1. Instale o Java. Pelo PowerShell:

   ```powershell
   winget install EclipseAdoptium.Temurin.21.JRE
   ```

   Ou baixe o instalador em <https://adoptium.net> e marque a opção **Set JAVA_HOME / Add to PATH** durante a instalação.

2. Feche e abra o PowerShell de novo e confira:

   ```powershell
   java -version
   ```

3. Baixe o `Mars4_5.jar` pelo link oficial acima e salve numa pasta fixa, por exemplo `C:\mars\Mars4_5.jar`.

4. (Opcional) Confira o arquivo. O `Hash` deve ser igual ao SHA-256 acima:

   ```powershell
   Get-FileHash C:\mars\Mars4_5.jar
   ```

5. Abra o MARS **de dentro da pasta do repositório**:

   ```powershell
   cd C:\caminho\para\simulador-mips
   java -jar C:\mars\Mars4_5.jar
   ```

> Dá para abrir o MARS com dois cliques no `.jar`, mas aí ele procura os arquivos de entrada a partir da pasta do `.jar`, e `testes/t01_exemplo.txt` não é encontrado. Nesse caso, digite o caminho completo do arquivo de teste.

## Configuração do MARS (uma única vez)

A interface do MARS é a mesma no Ubuntu e no Windows; só a borda da janela muda. Os prints abaixo foram feitos no Ubuntu. As opções ficam salvas, então só é preciso fazer isso uma vez em cada computador.

### 1. Ativar as duas opções no menu Settings

No menu **Settings**, marque:

- ✅ **Assemble all files in directory**: monta todos os `.asm` da pasta `src/` juntos.
- ✅ **Initialize Program Counter to global 'main' if defined**: a execução começa pelo `main` do `main.asm`, qualquer que seja o arquivo aberto.

![Menu Settings com as duas opções marcadas](img/mars-01-settings.png)

### 2. Abrir o `main.asm`

Em **File → Open** (ou `Ctrl+O`), abra `src/main.asm`.

![Menu File com a opção Open](img/mars-02-abrir-arquivo.png)

![main.asm aberto no editor](img/mars-03-main-aberto.png)

### 3. Montar o programa

Clique em **Run → Assemble** (ícone de chave inglesa ou `F3`). O MARS passa para a aba **Execute**. Na coluna *Source*, a primeira linha deve ser `jal carregar_arquivo`, o que confirma que todos os arquivos foram montados e que a execução começa pelo `main`.

![Programa montado, aba Execute](img/mars-04-montado.png)

> Se aparecer `Symbol "carregar_arquivo" not found in symbol table`, a opção **Assemble all files in directory** não está marcada.

### 4. Executar

Clique em **Run → Go** (ícone de play ou `F5`). O programa pede o nome do arquivo no painel **Run I/O**, na parte de baixo da janela. Digite, por exemplo, `testes/t01_exemplo.txt` e aperte Enter.

## Rodar pelo terminal, sem a interface

Também funciona no Ubuntu e no Windows, a partir da pasta do repositório. Aqui as opções do menu Settings não são necessárias, porque todos os arquivos são passados na linha de comando:

```bash
java -jar ~/mars/Mars4_5.jar nc sm src/*.asm
```

No PowerShell, que não expande `src/*.asm`, liste os arquivos:

```powershell
java -jar C:\mars\Mars4_5.jar nc sm (Get-ChildItem src\*.asm).FullName
```

`nc` esconde o aviso de copyright e `sm` começa a execução pelo `main`. O programa pede o nome do arquivo no próprio terminal.

```assembly
.globl imprimir_relatorio, salvar_stats_direta, imprimir_comparativo
```
