*** Settings ***
Documentation     Keywords da demo interativa (app/). Todos os elementos são localizados por data-test.
Library           SeleniumLibrary    timeout=8s    implicit_wait=0s    run_on_failure=Capture Page Screenshot
Library           Collections

*** Variables ***
${BROWSER}        headlesschrome
${URL_DEMO}       http://localhost:5173/

*** Keywords ***
Abrir navegador da demo
    ${options}=    Evaluate    selenium.webdriver.ChromeOptions()    modules=selenium.webdriver
    Call Method    ${options}    add_argument    --window-size\=1280,900
    Call Method    ${options}    add_argument    --no-sandbox
    Call Method    ${options}    add_argument    --disable-dev-shm-usage
    IF    '${BROWSER}' == 'headlesschrome'
        Call Method    ${options}    add_argument    --headless\=new
    END
    Open Browser    ${URL_DEMO}    chrome    options=${options}

Fechar navegador da demo
    Close All Browsers

Abrir demo
    [Documentation]    Limpa o localStorage e abre a demo. ${query} troca recursos da API por cenários
    ...                de mock (ex.: ?products=caros). Por padrão espera os dados da API carregarem.
    [Arguments]    ${query}=${EMPTY}    ${aba}=${EMPTY}    ${aguardar_api}=${True}
    Go To    ${URL_DEMO}
    Execute Javascript    localStorage.clear()
    # Sem query, "/#aba" depois de "/" só trocaria o hash, sem recarregar a página: "?" força a navegação.
    ${query}=    Set Variable If    '${query}' == ''    ?    ${query}
    Go To    ${URL_DEMO}${query}${aba}
    IF    ${aguardar_api}    Aguardar API carregar

Aguardar API carregar
    Wait Until Keyword Succeeds    8s    200ms    Chamadas da API devem ser no mínimo    3
    Wait Until Element Is Not Visible    css:[data-test="api-status"]

Elemento
    [Arguments]    ${data_test}
    RETURN    css:[data-test="${data_test}"]

Clicar
    [Arguments]    ${data_test}
    ${loc}=    Elemento    ${data_test}
    Wait Until Element Is Enabled    ${loc}
    Click Element    ${loc}

Clicar sem esperar
    [Documentation]    Clique rápido (sem esperar habilitar). Se o elemento for re-renderizado entre localizar e
    ...                clicar (StaleElementReference), o clique não aconteceu, então repetir é seguro.
    [Arguments]    ${data_test}
    ${loc}=    Elemento    ${data_test}
    Wait Until Keyword Succeeds    5x    50ms    Click Element    ${loc}

Digitar
    [Arguments]    ${data_test}    ${texto}
    ${loc}=    Elemento    ${data_test}
    Wait Until Element Is Visible    ${loc}
    Input Text    ${loc}    ${texto}

Selecionar
    [Arguments]    ${data_test}    ${valor}
    ${loc}=    Elemento    ${data_test}
    Select From List By Label    ${loc}    ${valor}

Abrir aba
    [Arguments]    ${aba}
    Clicar    tab-${aba}
    ${painel}=    Elemento    panel-${aba}
    Wait Until Element Is Visible    ${painel}

Texto deve ser
    [Documentation]    Espera (com retry) até o texto do elemento ser exatamente o esperado.
    [Arguments]    ${data_test}    ${esperado}
    ${loc}=    Elemento    ${data_test}
    Wait Until Keyword Succeeds    8s    200ms    Element Text Should Be    ${loc}    ${esperado}

Deve conter
    [Arguments]    ${data_test}    ${texto}
    ${loc}=    Elemento    ${data_test}
    Wait Until Element Contains    ${loc}    ${texto}

Deve estar visível
    [Arguments]    ${data_test}
    ${loc}=    Elemento    ${data_test}
    Wait Until Element Is Visible    ${loc}

Não deve estar visível
    [Arguments]    ${data_test}
    ${loc}=    Elemento    ${data_test}
    Wait Until Element Is Not Visible    ${loc}

Deve estar desabilitado
    [Arguments]    ${data_test}
    ${loc}=    Elemento    ${data_test}
    Wait Until Keyword Succeeds    8s    200ms    Element Should Be Disabled    ${loc}

Atributo deve ser
    [Arguments]    ${data_test}    ${atributo}    ${esperado}
    ${loc}=    Elemento    ${data_test}
    Wait Until Keyword Succeeds    8s    200ms    Element Attribute Value Should Be    ${loc}    ${atributo}    ${esperado}

Quantidade deve ser
    [Arguments]    ${css}    ${esperado}
    Wait Until Keyword Succeeds    8s    200ms    Page Should Contain Element    css:${css}    limit=${esperado}

Evento deve estar no log
    [Arguments]    ${evento}
    Wait Until Page Contains Element    css:[data-test="log-row"][data-event="${evento}"]

Adicionar ao carrinho
    [Documentation]    Clica em "Adicionar" e espera o evento assíncrono atualizar o contador.
    [Arguments]    ${produto}    ${contador_esperado}
    Clicar    add-${produto}
    Texto deve ser    cart-count    ${contador_esperado}

Transferir
    [Arguments]    ${de}    ${para}    ${valor}
    Selecionar    tx-from    ${de}
    Selecionar    tx-to    ${para}
    Digitar    tx-amount    ${valor}
    Clicar    transfer-btn

# ---------- Tráfego da API (window.__apiCalls) ----------
Chamadas da API
    ${calls}=    Execute Javascript    return window.__apiCalls
    RETURN    ${calls}

Chamadas da API devem ser no mínimo
    [Arguments]    ${n}
    ${calls}=    Chamadas da API
    ${len}=    Get Length    ${calls}
    Should Be True    ${len} >= ${n}    Esperava ${n} chamadas à API, houve ${len}

Chamada da API
    [Arguments]    ${recurso}
    ${calls}=    Chamadas da API
    FOR    ${c}    IN    @{calls}
        IF    '${c}[resource]' == '${recurso}'    RETURN    ${c}
    END
    Fail    Nenhuma chamada ao recurso ${recurso}

# ---------- Eventos (broker mock da demo) ----------
Publicar evento
    [Documentation]    Injeta um evento direto no broker (simula outro serviço/produtor). Retorna o evento.
    [Arguments]    ${tipo}    ${payload}    ${meta}=${{ {} }}
    ${evt}=    Execute Javascript    return window.__bus.publish(arguments[0], arguments[1], arguments[2])
    ...    ARGUMENTS    ${tipo}    ${payload}    ${meta}
    RETURN    ${evt}

Eventos
    [Documentation]    Eventos do log filtrados por tipo, status e (opcional) correlationId.
    [Arguments]    ${tipo}    ${status}=DELIVERED    ${correlation_id}=${EMPTY}
    ${lista}=    Execute Javascript
    ...    return window.__events().filter(e => e.type === arguments[0] && e.status === arguments[1] && (!arguments[2] || e.correlationId === arguments[2]))
    ...    ARGUMENTS    ${tipo}    ${status}    ${correlation_id}
    RETURN    ${lista}

Quantidade de eventos deve ser no mínimo
    [Arguments]    ${tipo}    ${quantidade}    ${status}    ${correlation_id}
    ${lista}=    Eventos    ${tipo}    ${status}    ${correlation_id}
    ${n}=    Get Length    ${lista}
    Should Be True    ${n} >= ${quantidade}    Aguardando ${quantidade}x evento "${tipo}" [${status}], houve ${n}
    RETURN    ${lista}

Aguardar evento
    [Documentation]    Polling (nunca sleep) até o evento aparecer ${quantidade} vezes no log. Retorna o primeiro.
    [Arguments]    ${tipo}    ${status}=DELIVERED    ${correlation_id}=${EMPTY}    ${quantidade}=1
    ${lista}=    Wait Until Keyword Succeeds    5s    100ms
    ...    Quantidade de eventos deve ser no mínimo    ${tipo}    ${quantidade}    ${status}    ${correlation_id}
    RETURN    ${lista}[0]

Quantidade de eventos deve ser
    [Arguments]    ${tipo}    ${esperado}
    ${lista}=    Eventos    ${tipo}
    Length Should Be    ${lista}    ${esperado}
