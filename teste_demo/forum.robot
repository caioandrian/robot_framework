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
