# Robot Framework
Conteúdo básico do curso (Udemy) + testes adicionais.
* Nome do Curso: Testes Automatizados Usando Robot Framework – Módulo 1

<br/>

### ---- Pré-Requisitos Robot com Selenium Library ----
- Sistema Operacional Windows
- Download da Linguagem Python (https://www.python.org/downloads/)
- Marcar opção de instalar o PIP durante instalação do Python
- python --version
- pip --version
- Download do Robot Framework via linha de comando no terminal: pip install robotframework
- robot --version
- Download do Selenium Library: pip install robotframework-seleniumlibrary
- Download do Geckodriver: https://github.com/mozilla/geckodriver/releases
- Download do chrome driver (https://chromedriver.chromium.org/downloads)
- Salvar ambos os arquivos executáveis (geckodriver e chrome driver), dentro da pasta scripts onde foi instalado o Python na sua máquina.

<br/>

### ---- Pré-Requisitos Robot com Appium Library ----
- Instalação e Configuração: https://www.youtube.com/watch?v=W5hcHbzTjOc
- Java jdk8, Android Studio, Java SDK, Variáveis de ambiente do sistema, webdriver.io (dependência)
- importante: atualizar a variável de ambiente de %ANDROID_HOME%/build-tools para %ANDROID_HOME%\platform-tools
- iniciar o device pelo AVD Manager do Android Studio.
- comandos para iniciar a ligação com o appium: appium, adb kill-server, adb start-server, adb-devices
- videos adicionais de ajuda: https://www.youtube.com/watch?v=QYT0_qgkiCw / https://www.youtube.com/watch?v=0a5NAJjUBbA

<br/>

### ---- Pré-Requisitos Robot com Desktop Library (Zoomba) ----
- Sistema Operacional Windows
- Download da Linguagem Python (https://www.python.org/downloads/)
- Marcar opção de instalar o PIP durante instalação do Python
- python --version
- pip --version
- Download do Robot Framework via linha de comando no terminal: pip install robotframework
- robot --version
- Download do Desktop Library (Zoomba): pip install robotframework-zoomba

<br/>

Na versão 2.1 foi adicionado uma nova Biblioteca chamada **ScreenCapLibrary**. 

Por favor, instale usando o comando via terminal.
> pip install --upgrade robotframework-screencaplibrary

<br/>

#### **Página e APP usados durante os testes**:
- website: https://barrigareact.wcaquino.me
- app: CTAppium_1_0 (disponível na pasta resources)

#### **Bibliotecas do Robot**:
- Selenium Library
- Appium Library
- Desktop Library (Zoomba)

<br/>

### ---- Lista de Testes com Selenium ----
<br/>

- Criar uma conta
- Login inválido **(esquema de cenário)**
- CRUD de movimentações/transações

<br/>

### ---- Lista de Testes com Appium ----
<br/>

- Interação com abas, alertas, accordion, cliques longo e normal, scroll (up, down, left, right), swipe de elementos, formulário.
- Exemplo usando e2e usando uma aplicação nativa (a apk está na pasta resources - ctAppium)
- Exemplo acessando aplicação híbrida (troca de contexto para webview)
- Obs: Talvez precise atualizar a versão do chromedrive de acordo com a versão do seu navegador no device simulado
- ~~Drag and Drop, não funcionou~~ :pensive:
<br/>
<br/>

### ---- Lista de Testes com Desktop ----
<br/>

- Operações na calculadora do Windows
- Escrever no bloco de notas
<br/>
<br/>

### ---- Diferenciais no projeto ----
<br/>

- Page Object
- Robot Framework
- Selenium Library
- Appium Library
- Desktop Library (Zoomba)
- Massa de Dados / Data Driven
- Geração de Report
- Contexto Webview para mobile (aplicação híbrida)

<br/>

### ---- Lista de Comandos: ----

**Instalar dependências via node**
> npm i

**Executar todos os testes de exemplo do robot framework**
> npm run robot:exemplos

<br/>

### ---- Comandos para rodar os testes com Selenium: ----

<br/>

**Executar todos os testes com selenium webdriver**
> npm run robot:selenium

**Executar todos os testes com massa de dados**
> npm run robot:selenium-login_invalido

<br/>

*Acesse o arquivo package.json para ver todos os comandos disponíveis.*

<br/>

### ---- Comandos para rodar testes com Appium: ----

<br/>

*Observação: Para executar os testes com appium é preciso antes <u>inicializar o device pelo AVD Manager</u> no Android Studio.*

<br/>

**Iniciar o appium**
> appium

**Iniciar o ADB**
> adb start-server

**Executar todos testes com appium**
> npm run robot:appium

**Executar teste e2e com aplicação nativa**
> npm run robot:appium-aplicacao-nativa

**Executar teste com aplicação híbrida**
> npm run robot:appium-aplicacao-hibrida

<br/>

*Acesse o arquivo package.json para ver todos os comandos disponíveis.*

<br/>

**Comando para visualizar a tela e inspecionar elementos**
> uiautomatorviewer

### ---- Comandos para rodar testes com Zoomba (desktop): ----

<br/>

*Observação: Para executar os testes com zoomba é preciso antes ter instalado o <u>WinAPPDriver</u> e <u>habilitar modo desenvolver do Windows</u>*

<br/>

**Executar todos testes com appium**
> npm run robot:desktop

**Executar teste na calculadora do Windows**
> npm run robot:desktop-calculadora

**Executar teste no bloco de notas do Windows**
> npm run robot:desktop-notepad

<br/>

**Como inspecionar elementos no Windows?**
> Baixar o programa https://docs.microsoft.com/en-us/windows/win32/winauto/inspect-objects <br/>
> ou https://accessibilityinsights.io/

<br/>

### ---- Demo interativa (E2E funcional + mock e contrato de API) ----
Publicada no GitHub Pages: https://caioandrian.github.io/robot_framework/

- `app/` — demo (Loja, Banco, Fórum) com dados de `app/api/*.json`; todos os elementos usam `data-test`.
- **Mock de API**: cada recurso pode ser trocado por um cenário na URL (ex.: `?products=500`, `?products=lento`, `?accounts=baixo-saldo`). Os cenários ficam em `app/api/mocks/<recurso>/<cenario>.json` no formato `{ status, delay, body }`, e cada chamada é registrada em `window.__apiCalls` para os testes validarem status, URL e tempo.
- `teste_demo/` — suítes Robot Framework (SeleniumLibrary + RequestsLibrary): loja, banco, fórum, API mockada, contrato da API, resiliência e relatório. Keywords em `page_objects/demo/base.resource`.
- `python run_demo.py` — sobe a demo em `localhost:5173`, roda a suíte e gera `app/report/results.json` (via `tools/robot_to_report.py`), exibido na aba **Robot** da página.
- `.github/workflows/pages.yml` — roda a suíte a cada push na `main` e publica a demo, com o `log.html`/`report.html` do Robot em `/report/robot/`.

Pré-requisitos: `pip install -r requirements-demo.txt` e Google Chrome instalado.
