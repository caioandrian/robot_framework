*** Settings ***
Resource          ../page_objects/demo/base.resource
Suite Setup       Abrir navegador da demo
Suite Teardown    Fechar navegador da demo
Metadata          Área    Fórum

*** Test Cases ***
Publica um novo tópico
    [Documentation]    Testado: publicar o tópico "Dúvida sobre Robot" como Carla | Esperado: tópico aparece na lista com autor Carla e o campo é limpo
    Abrir demo    aba=#forum
    Selecionar    forum-author    Carla
    Digitar    post-title    Dúvida sobre Robot
    Clicar    new-post-btn
    Wait Until Page Contains Element    xpath://*[starts-with(@data-test,"post-title-")][text()="Dúvida sobre Robot"]/following-sibling::*[text()="por Carla"]
    Element Attribute Value Should Be    css:[data-test="post-title"]    value    ${EMPTY}

Notifica a Ana quando outra pessoa responde o post dela
    [Documentation]    Testado: API mockada (?posts=do-bruno); Bruno responde o post da Ana | Esperado: resposta listada e badge de notificações = 1, zerado ao abrir o sino
    Abrir demo    ?posts=do-bruno    \#forum
    Selecionar    forum-author    Bruno
    Digitar    reply-input-t1    Boa!
    Clicar    reply-btn-t1
    Deve conter    replies-t1    Bruno: Boa!
    Texto deve ser    notif-badge    1
    Clicar    read-notifications
    Texto deve ser    notif-badge    0

Não notifica quando a Ana responde o próprio post
    [Documentation]    Testado: Ana responde o próprio post | Esperado: resposta listada, evento NotificationSkipped e nenhuma notificação
    Abrir demo    ?posts=do-bruno    \#forum
    Selecionar    forum-author    Ana
    Digitar    reply-input-t1    Atualizando
    Clicar    reply-btn-t1
    Deve conter    replies-t1    Ana: Atualizando
    Evento deve estar no log    NotificationSkipped
    Texto deve ser    notif-badge    0

Curte e descurte um post
    [Documentation]    Testado: clicar duas vezes no like do post do Bruno (2 likes) | Esperado: 3 likes após o 1º clique e 2 após o 2º
    Abrir demo    ?posts=do-bruno    \#forum
    Clicar    like-t2
    Atributo deve ser    like-t2    aria-pressed    true
    Deve conter    like-t2    3
    Clicar    like-t2
    Atributo deve ser    like-t2    aria-pressed    false
    Deve conter    like-t2    2

Cliques rápidos em "curtir" terminam com a contagem correta
    [Documentation]    Testado: o usuário clica 3 vezes seguidas no botão de curtir (curtir, descurtir, curtir) | Esperado: o tópico termina curtido, com exatamente 1 curtida
    Abrir demo    aba=#forum
    Clicar sem esperar    like-t1
    Clicar sem esperar    like-t1
    Clicar sem esperar    like-t1
    Aguardar evento    LikeToggled    quantidade=3
    Texto deve ser    like-t1    ❤ 1
    Atributo deve ser    like-t1    aria-pressed    true

Aviso "está digitando..." aparece e desaparece sozinho
    [Documentation]    Testado: Carla começa a digitar uma resposta em outro computador | Esperado: aparece "Carla está digitando..." e o aviso some sozinho poucos segundos depois que ela para
    Abrir demo    aba=#forum
    # O aviso dura ~1,5s: um MutationObserver registra tudo que o elemento exibiu, sem depender do polling do Selenium.
    Execute Javascript
    ...    window.__typingSeen = [];
    ...    const el = document.querySelector('[data-test="typing"]');
    ...    new MutationObserver(() => { if (!el.hidden && el.textContent) window.__typingSeen.push(el.textContent); }).observe(el, { childList: true, characterData: true, subtree: true, attributes: true });
    ${payload}=    Create Dictionary    user=Carla
    Publicar evento    UserTyping    ${payload}
    Wait Until Keyword Succeeds    5s    100ms    Aviso de digitação deve ter aparecido    Carla está digitando...
    ${loc}=    Elemento    typing
    Wait Until Element Is Not Visible    ${loc}    5s

*** Keywords ***
Aviso de digitação deve ter aparecido
    [Arguments]    ${texto}
    ${vistos}=    Execute Javascript    return window.__typingSeen
    List Should Contain Value    ${vistos}    ${texto}
